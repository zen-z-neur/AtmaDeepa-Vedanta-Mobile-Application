import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../content_catalog.dart';
import '../sangha/sangha_models.dart';
import '../sangha/sangha_repository.dart';
import '../sangha/sangha_service.dart';
import '../sangha/sangha_widgets.dart';
import '../ui_components.dart';
import 'login_screen.dart';

int _newestPost(SanghaPost a, SanghaPost b) {
  final order = b.createdAt.compareTo(a.createdAt);
  return order == 0 ? b.id.compareTo(a.id) : order;
}

int _oldestReply(SanghaReply a, SanghaReply b) {
  final order = a.createdAt.compareTo(b.createdAt);
  return order == 0 ? a.id.compareTo(b.id) : order;
}

IconData _circleIcon(String id) => switch (id) {
  'welcome' => Icons.waving_hand_outlined,
  'gita' => Icons.menu_book_outlined,
  'upanishads' => Icons.auto_stories_outlined,
  'questions' => Icons.question_answer_outlined,
  'sadhana' => Icons.spa_outlined,
  _ => Icons.light_mode_outlined,
};

Future<bool> _action(
  BuildContext context,
  Future<void> Function() operation, {
  String? success,
}) async {
  try {
    await operation();
    if (success != null && context.mounted) showMessage(context, success);
    return true;
  } catch (e) {
    if (context.mounted) showMessage(context, SanghaService.message(e));
    return false;
  }
}

class SanghaScreen extends StatefulWidget {
  const SanghaScreen({super.key, required this.app});
  final AppController app;
  @override
  State<SanghaScreen> createState() => _SanghaScreenState();
}

class _SanghaScreenState extends State<SanghaScreen> {
  String query = '';
  bool searching = false;
  AppController get app => widget.app;
  @override
  void initState() {
    super.initState();
    app.sangha.start();
    if (app.sangha.repository is FirestoreSanghaRepository) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(app.connectivity.checkConnection());
      });
    }
  }

  Future<void> _retryConnection() async {
    final online = await app.connectivity.checkConnection();
    if (online) app.sangha.retry();
  }

  Future<void> _signIn() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            LoginScreen(app: app, isPushed: true, preserveRoute: true),
      ),
    );
  }

  Future<void> _open(SanghaCircle circle) async {
    if (await ensureSanghaMember(context, app)) {
      app.go(Destination.sanghaCircle, id: circle.id);
    }
  }

  Future<void> _invitation() async {
    final controller = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const AtmaText('Join with invitation'),
        content: TextField(
          key: const ValueKey('sangha-invitation-input'),
          controller: controller,
          textCapitalization: TextCapitalization.characters,
          maxLength: 40,
          decoration: InputDecoration(
            labelText: context.tr('Invitation code'),
            hintText: 'SANGHA-GITA',
          ),
          onSubmitted: (value) => Navigator.pop(dialog, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const AtmaText('Cancel'),
          ),
          AtmaFilledButton(
            onPressed: () => Navigator.pop(dialog, controller.text),
            child: const AtmaText('Open circle'),
          ),
        ],
      ),
    );
    // Dialog closing animations can still hold its TextField for a frame.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    controller.dispose();
    if (!mounted || code == null) return;
    final circle = SanghaCircle.fromInvitation(code);
    if (circle == null) {
      showMessage(
        context,
        'That invitation code is not recognised. Check it and try again.',
      );
      return;
    }
    await _open(circle);
  }

  void _menu(String action) {
    switch (action) {
      case 'search':
        setState(() {
          searching = !searching;
          query = '';
        });
      case 'invite':
        _invitation();
      case 'nickname':
        if (app.sangha.ready) {
          showSanghaNicknameEditor(context, app);
        } else {
          ensureSanghaMember(context, app);
        }
      case 'saved':
        ensureSanghaMember(context, app).then((ok) {
          if (ok && mounted) app.go(Destination.sanghaSaved);
        });
      case 'blocked':
        _blockedSeekers(context, app);
      case 'guidelines':
        showSanghaGuidelines(context);
      case 'moderation':
        app.go(Destination.sanghaModeration);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([app, app.sangha]),
    builder: (context, _) {
      if (app.connectivity.isChecking) {
        return const _SanghaAccessScaffold(
          icon: Icons.wifi_find_rounded,
          title: 'Checking connection…',
          loading: true,
        );
      }
      if (app.connectivity.isOffline) {
        return _SanghaAccessScaffold(
          key: const ValueKey('sangha-offline-state'),
          icon: Icons.cloud_off_rounded,
          title: 'Not connected to internet',
          actionLabel: 'Retry',
          onAction: _retryConnection,
        );
      }
      if (!app.auth.isAuthenticated) {
        return _SanghaAccessScaffold(
          key: const ValueKey('sangha-sign-in-state'),
          icon: Icons.groups_2_outlined,
          title: 'Join Sangha',
          message: 'Sign in to read and take part in community discussions. Your email stays private.',
          actionLabel: 'Sign in',
          onAction: _signIn,
        );
      }
      final member = app.sangha.member;
      final circles = SanghaCircle.all
          .where(
            (c) =>
                '${context.tr(c.title)} ${context.tr(c.description)} ${c.title}'
                    .toLowerCase()
                    .contains(query.toLowerCase()),
          )
          .toList();
      final joined = circles
          .where((c) => member?.joined.contains(c.id) == true)
          .toList();
      final other = circles
          .where((c) => member?.joined.contains(c.id) != true)
          .toList();
      final prompt = SanghaPrompt.at(DateTime.now());
      return Scaffold(
        appBar: PageHeader(
          title: 'Sangha',
          actions: [
            IconButton(
              tooltip: context.tr(
                searching ? 'All discussions' : 'Study circles',
              ),
              icon: Icon(
                searching ? Icons.forum_outlined : Icons.diversity_1_outlined,
              ),
              onPressed: () => setState(() {
                searching = !searching;
                query = '';
              }),
            ),
            IconButton(
              tooltip: context.tr('Replies for you'),
              icon: Badge(
                isLabelVisible: app.sangha.activity.any(
                  (a) => !a.seen && app.sangha.visible(a.actorId),
                ),
                child: const Icon(Icons.notifications_none_rounded),
              ),
              onPressed: () async {
                if (await ensureSanghaMember(context, app)) {
                  app.go(Destination.sanghaActivity);
                }
              },
            ),
            PopupMenuButton<String>(
              tooltip: context.tr('Sangha options'),
              onSelected: _menu,
              itemBuilder: (_) => [
                for (final entry in const [
                  ('search', 'Find a circle'),
                  ('invite', 'Join with invitation'),
                  ('nickname', 'Your Sangha nickname'),
                  ('saved', 'Saved discussions'),
                  ('blocked', 'Blocked seekers'),
                  ('guidelines', 'Community guidelines'),
                ])
                  PopupMenuItem(value: entry.$1, child: AtmaText(entry.$2)),
                if (app.sangha.moderator)
                  const PopupMenuItem(
                    value: 'moderation',
                    child: AtmaText('Moderation'),
                  ),
              ],
            ),
          ],
        ),
        body: ContentList(
          pageStorageKey: const PageStorageKey('sangha-hub'),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 130),
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 10,
              children: [
                AtmaText(
                  sanghaName,
                  translate: false,
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                ActionChip(
                  key: const ValueKey('sangha-my-profile'),
                  avatar: SeekerAvatar(
                    avatarUrl: app.auth.currentUser?.avatarUrl,
                    displayName:
                        app.auth.currentUser?.displayName ?? 'Sangha member',
                    size: 24,
                    fallbackToEmblem: false,
                  ),
                  label: const AtmaText(
                    'My profile',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  onPressed: () => app.go(Destination.profile),
                ),
              ],
            ),
            const SizedBox(height: 8),
            AtmaText(
              'Study together. Leave room for stillness.',
              style: TextStyle(color: AtmaColors.muted(context), height: 1.5),
            ),
            const SizedBox(height: 24),
            if (app.sangha.error != null) ...[
              _Notice(message: app.sangha.error!, onRetry: app.sangha.retry),
              const SizedBox(height: 20),
            ],
            if (app.sangha.loading) const LinearProgressIndicator(minHeight: 2),
            if (!searching) ...[
              SanghaDiscussionFeed(app: app),
              const SizedBox(height: 28),
            ],
            if (searching) ...[
              TextField(
                autofocus: true,
                onChanged: (value) => setState(() => query = value),
                decoration: InputDecoration(
                  labelText: context.tr('Find a circle'),
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 20),
            ] else ...[
              GlassCard(
                child: InkWell(
                  key: const ValueKey('sangha-weekly-prompt'),
                  onTap: () => _open(SanghaCircle.all.last),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.light_mode_outlined,
                              size: 18,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: AtmaText(
                                'This week’s contemplation',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        AtmaText(
                          prompt.text(app.uiLanguage),
                          translate: false,
                          style: const TextStyle(height: 1.6, fontSize: 16),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: AtmaText(
                                'Sit with this together',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward_rounded, size: 17),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),
            ],
            if (joined.isNotEmpty) ...[
              _SectionLabel('Your circles'),
              const SizedBox(height: 8),
              for (final c in joined)
                _CircleRow(circle: c, joined: true, onTap: () => _open(c)),
              const SizedBox(height: 22),
            ],
            _SectionLabel(joined.isEmpty ? 'Study circles' : 'Explore circles'),
            const SizedBox(height: 8),
            for (final c in other)
              _CircleRow(circle: c, joined: false, onTap: () => _open(c)),
            if (circles.isEmpty)
              const _Empty('No circles found', 'Try a different word.'),
          ],
        ),
      );
    },
  );
}

/// The verse footer and Sangha hub use the same repository and thread route.
class VerseSanghaButton extends StatelessWidget {
  const VerseSanghaButton({super.key, required this.app, required this.verse});
  final AppController app;
  final Passage verse;
  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    key: const ValueKey('verse-discussion-button'),
    icon: const Icon(Icons.forum_outlined, size: 19),
    label: const Padding(
      padding: EdgeInsets.symmetric(vertical: 14),
      child: AtmaText('Discuss this verse'),
    ),
    onPressed: () async {
      if (!await ensureSanghaMember(context, app) || !context.mounted) return;
      await showGlassBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (sheet) => SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(sheet).height * 0.86,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 8, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: AtmaText(
                          verse.reference,
                          translate: false,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      IconButton(
                        tooltip: sheet.tr('Close'),
                        onPressed: () => Navigator.pop(sheet),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ContentList(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    children: [
                      SanghaDiscussionFeed(
                        app: app,
                        verse: verse,
                        onOpenDiscussion: (id) {
                          Navigator.pop(sheet);
                          app.go(Destination.sanghaThread, id: id);
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class SanghaDiscussionFeed extends StatefulWidget {
  const SanghaDiscussionFeed({
    super.key,
    required this.app,
    this.verse,
    this.onOpenDiscussion,
  });
  final AppController app;
  final Passage? verse;
  final ValueChanged<String>? onOpenDiscussion;
  @override
  State<SanghaDiscussionFeed> createState() => _SanghaDiscussionFeedState();
}

class _SanghaDiscussionFeedState extends State<SanghaDiscussionFeed>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  final search = TextEditingController();
  final seen = <String, SanghaPost>{};
  Stream<List<SanghaPost>>? stream;
  Timer? debounce;
  String query = '', filter = 'all';
  String? owner, error;
  SanghaPost? cursor;
  bool more = false, busy = false, expanded = false;
  int generation = 0;
  AppController get app => widget.app;
  @override
  void initState() {
    super.initState();
    owner = app.sangha.uid;
    app.sangha.addListener(_sessionChanged);
    _connect();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) app.sangha.start();
    });
  }

  void _sessionChanged() {
    if (!mounted) return;
    if (owner != app.sangha.uid) {
      owner = app.sangha.uid;
      search.clear();
      query = '';
      _connect();
    }
    setState(() {});
  }

  void _connect() {
    ++generation;
    seen.clear();
    cursor = null;
    more = false;
    busy = false;
    error = null;
    try {
      stream = owner == null
          ? null
          : app.sangha.repository.watchDiscussions(
              verseId: widget.verse?.id ?? '',
              search: query,
            );
    } catch (e) {
      error = SanghaService.message(e);
    }
  }

  Future<void> _more() async {
    if (cursor == null || busy) return;
    final version = generation;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final page = await app.sangha.repository.moreDiscussions(
        cursor!,
        verseId: widget.verse?.id ?? '',
        search: query,
      );
      if (!mounted || version != generation) return;
      setState(() {
        for (final post in page) {
          seen[post.id] = post;
        }
        if (page.isNotEmpty) cursor = page.last;
        more = page.length == 20;
        expanded = true;
      });
    } catch (e) {
      if (mounted && version == generation) {
        setState(() => error = SanghaService.message(e));
      }
    } finally {
      if (mounted && version == generation) setState(() => busy = false);
    }
  }

  Future<void> _start() async {
    if (!await ensureSanghaMember(context, app) || !mounted) return;
    final verse = widget.verse;
    final circle = verse == null
        ? await showGlassBottomSheet<SanghaCircle>(
            context: context,
            isScrollControlled: true,
            builder: (sheet) => SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AtmaText(
                      'Choose a circle',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (final c in SanghaCircle.all)
                      _CircleRow(
                        circle: c,
                        joined:
                            app.sangha.member?.joined.contains(c.id) == true,
                        onTap: () => Navigator.pop(sheet, c),
                      ),
                  ],
                ),
              ),
            ),
          )
        : SanghaCircle.find(verse.scriptureId == 'gita' ? 'gita' : 'questions');
    if (!mounted || circle == null) return;
    if (!app.sangha.member!.joined.contains(circle.id)) {
      if (!await _action(
            context,
            () => app.sangha.changeList('joined', circle.id, true),
          ) ||
          !mounted) {
        return;
      }
    }
    await _composePost(
      context,
      app,
      circle,
      initialVerse: verse,
      onPublished: widget.onOpenDiscussion,
    );
  }

  @override
  void dispose() {
    ++generation;
    debounce?.cancel();
    app.sangha.removeListener(_sessionChanged);
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              Icons.forum_outlined,
              color: AtmaColors.accent(context),
              size: 21,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AtmaText(
                widget.verse == null
                    ? 'Across the Sangha'
                    : 'Discuss this verse',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        AtmaText(
          widget.verse == null
              ? 'Questions, reflections and verse conversations. One shared space.'
              : 'Bring a question. Share an insight. Listen to another perspective.',
          style: TextStyle(color: AtmaColors.muted(context), height: 1.5),
        ),
        const SizedBox(height: 14),
        AtmaFilledButton.icon(
          key: ValueKey(
            widget.verse == null
                ? 'sangha-start-discussion'
                : 'verse-start-discussion',
          ),
          onPressed: _start,
          icon: const Icon(Icons.add_comment_outlined, size: 18),
          label: const AtmaText('Start a discussion'),
        ),
        if (widget.verse == null && owner != null) ...[
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey('sangha-global-search'),
            controller: search,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: context.tr('Search all discussions'),
              hintText: context.tr('Words, seeker or verse reference'),
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: context.tr('Clear search'),
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        debounce?.cancel();
                        search.clear();
                        setState(() {
                          query = '';
                          _connect();
                        });
                      },
                    ),
            ),
            onChanged: (value) {
              debounce?.cancel();
              debounce = Timer(const Duration(milliseconds: 350), () {
                if (mounted) {
                  setState(() {
                    query = value.trim();
                    expanded = true;
                    _connect();
                  });
                }
              });
            },
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 7,
            runSpacing: 4,
            children: [
              for (final option in const [
                ('all', 'All discussions'),
                ('verse', 'Verse discussions'),
                ('general', 'Open conversations'),
                ('joined', 'Your circles'),
              ])
                ChoiceChip(
                  label: AtmaText(option.$2),
                  selected: filter == option.$1,
                  onSelected: (_) => setState(() {
                    filter = option.$1;
                    expanded = true;
                  }),
                ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        if (owner == null)
          const AtmaText('Sign in to read and join the discussions.')
        else
          StreamBuilder<List<SanghaPost>>(
            key: ValueKey('sangha-discovery-$generation'),
            stream: stream,
            builder: (context, snapshot) {
              final page = snapshot.data;
              if (page != null && !busy) {
                for (final p in page) {
                  seen[p.id] = p;
                }
                if (cursor == null && page.isNotEmpty) {
                  cursor = page.last;
                  more = page.length == 20;
                }
              }
              final terms = sanghaSearchTokens(query);
              final candidates = seen.values.where((p) {
                if (p.removed || !app.sangha.visible(p.authorId)) return false;
                if (filter == 'verse' && p.verseId.isEmpty) return false;
                if (filter == 'general' && p.verseId.isNotEmpty) return false;
                if (filter == 'joined' &&
                    app.sangha.member?.joined.contains(p.circleId) != true) {
                  return false;
                }
                final words = sanghaSearchTokens(
                  '${p.title} ${p.body} ${p.nickname} ${p.verseReference} ${p.verseId}',
                );
                return terms.every(words.contains);
              }).toList()..sort(_newestPost);
              final issue =
                  error ??
                  (snapshot.hasError
                      ? SanghaService.message(snapshot.error!)
                      : null);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (issue != null)
                    _Notice(message: issue, onRetry: () => setState(_connect)),
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      seen.isEmpty)
                    const LinearProgressIndicator(minHeight: 2),
                  if (snapshot.hasData && candidates.isEmpty && issue == null)
                    _Empty(
                      query.isEmpty
                          ? 'Room for your perspective'
                          : 'No matching discussions',
                      more ? 'Try another word or explore older discussions.' : 'Start a thoughtful conversation or try another search.',
                    ),
                  for (final post in candidates.take(
                    expanded ? candidates.length : 3,
                  ))
                    _PostRow(
                      app: app,
                      post: post,
                      onOpen: widget.onOpenDiscussion,
                    ),
                  if (!expanded && candidates.length > 3)
                    TextButton(
                      onPressed: () => setState(() => expanded = true),
                      child: const AtmaText('Show more discussions'),
                    ),
                  if (more && (expanded || candidates.length <= 3))
                    TextButton(
                      onPressed: busy ? null : _more,
                      child: AtmaText(
                        busy ? 'Loading…' : 'Explore older discussions',
                      ),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => AtmaText(
    text,
    style: TextStyle(
      fontWeight: FontWeight.w700,
      fontSize: 13,
      color: AtmaColors.muted(context),
    ),
  );
}

class _CircleRow extends StatelessWidget {
  const _CircleRow({
    required this.circle,
    required this.joined,
    required this.onTap,
  });
  final SanghaCircle circle;
  final bool joined;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      ListTile(
        key: ValueKey('sangha-circle-${circle.id}'),
        contentPadding: const EdgeInsets.symmetric(vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(
            _circleIcon(circle.id),
            size: 22,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        title: AtmaText(
          circle.title,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: AtmaText(
            circle.description,
            style: const TextStyle(fontSize: 12, height: 1.5),
          ),
        ),
        trailing: Icon(
          joined ? Icons.check_rounded : Icons.chevron_right_rounded,
          size: 20,
        ),
        onTap: onTap,
      ),
      Divider(
        height: 1,
        color: Theme.of(context).dividerColor.withValues(alpha: .25),
      ),
    ],
  );
}

class SanghaCircleScreen extends StatefulWidget {
  const SanghaCircleScreen({
    super.key,
    required this.app,
    required this.circleId,
  });
  final AppController app;
  final String circleId;
  @override
  State<SanghaCircleScreen> createState() => _SanghaCircleScreenState();
}

class _SanghaCircleScreenState extends State<SanghaCircleScreen> {
  final older = <SanghaPost>[];
  final seen = <String, SanghaPost>{};
  List<SanghaPost> pinned = [];
  StreamSubscription<List<SanghaPost>>? pinnedSubscription;
  Stream<List<SanghaPost>>? stream;
  String? error;
  String query = '', filter = 'all';
  bool searching = false, loadingMore = false, hasMore = true, joining = false;
  AppController get app => widget.app;
  SanghaCircle? get circle => SanghaCircle.find(widget.circleId);
  @override
  void initState() {
    super.initState();
    app.sangha.start();
    _connect();
  }

  void _connect() {
    try {
      stream = app.auth.isAuthenticated
          ? app.sangha.repository.watchPosts(widget.circleId)
          : null;
      error = null;
      pinnedSubscription?.cancel();
      if (app.auth.isAuthenticated) {
        pinnedSubscription = app.sangha.repository
            .watchPinnedPosts(widget.circleId)
            .listen(
              (value) {
                if (mounted) setState(() => pinned = value);
              },
              onError: (Object e) {
                if (mounted) setState(() => error = SanghaService.message(e));
              },
            );
      }
    } catch (e) {
      error = SanghaService.message(e);
    }
  }

  @override
  void dispose() {
    pinnedSubscription?.cancel();
    super.dispose();
  }

  Future<void> _more(SanghaPost last) async {
    if (loadingMore) return;
    setState(() => loadingMore = true);
    try {
      final page = await app.sangha.repository.morePosts(widget.circleId, last);
      if (mounted) {
        setState(() {
          older.addAll(page);
          hasMore = page.length == 20;
        });
      }
    } catch (e) {
      if (mounted) showMessage(context, SanghaService.message(e));
    } finally {
      if (mounted) setState(() => loadingMore = false);
    }
  }

  Future<void> _join(bool value) async {
    if (joining || !await ensureSanghaMember(context, app) || !mounted) return;
    setState(() => joining = true);
    await _action(
      context,
      () => app.sangha.changeList('joined', widget.circleId, value),
    );
    if (mounted) setState(() => joining = false);
  }

  Future<void> _compose() async {
    if (!await ensureSanghaMember(context, app) || !mounted) return;
    if (!app.sangha.member!.joined.contains(widget.circleId)) {
      await _join(true);
      if (!mounted || !app.sangha.member!.joined.contains(widget.circleId)) {
        return;
      }
    }
    await _composePost(context, app, circle!);
  }

  @override
  Widget build(BuildContext context) {
    if (circle == null) return _Missing(app: app);
    return ListenableBuilder(
      listenable: app.sangha,
      builder: (context, _) {
        final joined =
            app.sangha.member?.joined.contains(widget.circleId) == true;
        return Scaffold(
          appBar: PageHeader(
            title: circle!.title,
            onBack: app.back,
            logo: false,
            actions: [
              IconButton(
                tooltip: context.tr('Search discussions'),
                onPressed: () => setState(() {
                  searching = !searching;
                  query = '';
                }),
                icon: Icon(
                  searching ? Icons.close_rounded : Icons.search_rounded,
                ),
              ),
              PopupMenuButton<String>(
                tooltip: context.tr('Circle options'),
                onSelected: (value) {
                  if (value == 'invite') {
                    _showInvite(context, circle!);
                  }
                  if (value == 'leave') {
                    _join(false);
                  }
                  if (value == 'guidelines') {
                    showSanghaGuidelines(context);
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'invite',
                    child: AtmaText('Invite a seeker'),
                  ),
                  const PopupMenuItem(
                    value: 'guidelines',
                    child: AtmaText('Community guidelines'),
                  ),
                  if (joined)
                    const PopupMenuItem(
                      value: 'leave',
                      child: AtmaText('Leave circle'),
                    ),
                ],
              ),
            ],
          ),
          floatingActionButton: AtmaFloatingActionButton.extended(
            key: const ValueKey('sangha-compose'),
            onPressed: _compose,
            icon: const Icon(Icons.edit_outlined),
            label: AtmaText(
              widget.circleId == 'contemplation'
                  ? 'Share a reflection'
                  : 'Start a discussion',
            ),
          ),
          body: StreamBuilder<List<SanghaPost>>(
            stream: stream,
            builder: (context, snapshot) {
              seen.addAll({
                for (final p in snapshot.data ?? <SanghaPost>[]) p.id: p,
              });
              final merged = {
                for (final p in older) p.id: p,
                ...seen,
              }.values.toList()..sort(_newestPost);
              final visible =
                  {
                        for (final p in merged) p.id: p,
                        for (final p in pinned) p.id: p,
                      }.values
                      .where(
                        (p) =>
                            !p.removed &&
                            app.sangha.visible(p.authorId) &&
                            (filter == 'all' || p.kind == filter) &&
                            '${p.title} ${p.body} ${p.nickname}'
                                .toLowerCase()
                                .contains(query.toLowerCase()),
                      )
                      .toList()
                    ..sort(
                      (a, b) => a.pinned == b.pinned
                          ? _newestPost(a, b)
                          : (a.pinned ? -1 : 1),
                    );
              final issue =
                  error ??
                  (snapshot.hasError
                      ? SanghaService.message(snapshot.error!)
                      : null);
              return RefreshIndicator(
                onRefresh: () async {
                  setState(() {
                    older.clear();
                    seen.clear();
                    pinned.clear();
                    hasMore = true;
                    _connect();
                  });
                },
                child: ContentList(
                  pageStorageKey: PageStorageKey(
                    'sangha-circle-${widget.circleId}',
                  ),
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
                  children: [
                    AtmaText(
                      circle!.description,
                      style: TextStyle(
                        color: AtmaColors.muted(context),
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (!joined)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          onPressed: joining ? null : () => _join(true),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: AtmaText(joining ? 'Joining…' : 'Join circle'),
                        ),
                      ),
                    if (widget.circleId == 'contemplation') ...[
                      const SizedBox(height: 10),
                      GlassCard(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _SectionLabel('This week’s contemplation'),
                              const SizedBox(height: 10),
                              AtmaText(
                                SanghaPrompt.at(DateTime.now())
                                    .text(app.uiLanguage),
                                translate: false,
                                style: const TextStyle(height: 1.6),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    if (searching) ...[
                      TextField(
                        onChanged: (value) => setState(() => query = value),
                        decoration: InputDecoration(
                          labelText: context.tr('Search loaded discussions'),
                          prefixIcon: const Icon(Icons.search_rounded),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final item in const [
                          ('all', 'All'),
                          ('question', 'Questions'),
                          ('reflection', 'Reflections'),
                        ])
                          ChoiceChip(
                            label: AtmaText(item.$2),
                            selected: filter == item.$1,
                            onSelected: (_) => setState(() => filter = item.$1),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (issue != null)
                      _Notice(
                        message: issue,
                        onRetry: () => setState(_connect),
                      ),
                    if (stream != null &&
                        snapshot.connectionState == ConnectionState.waiting)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    if (!app.auth.isAuthenticated)
                      const _Empty(
                        'Sign in to join Sangha',
                        'Your nickname, name and photo help fellow seekers recognise you.',
                      ),
                    if (snapshot.hasData && visible.isEmpty)
                      _Empty(
                        query.isEmpty && filter == 'all'
                            ? 'A quiet beginning'
                            : 'No matching discussions',
                        query.isEmpty && filter == 'all'
                            ? 'Bring a question, a verse or a reflection. A thoughtful beginning is enough.'
                            : 'Try another filter, or load earlier discussions.',
                      ),
                    for (final post in visible) _PostRow(app: app, post: post),
                    if (hasMore && merged.length >= 20)
                      TextButton(
                        onPressed: loadingMore
                            ? null
                            : () => _more(merged.last),
                        child: AtmaText(
                          loadingMore ? 'Loading…' : 'Earlier discussions',
                        ),
                      ),
                    if (searching)
                      const Padding(
                        padding: EdgeInsets.only(top: 10),
                        child: AtmaText(
                          'Search covers the discussions loaded here. Load earlier discussions to look further.',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _PostRow extends StatelessWidget {
  const _PostRow({required this.app, required this.post, this.onOpen});
  final AppController app;
  final SanghaPost post;
  final ValueChanged<String>? onOpen;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: GlassCard(
      child: InkWell(
        onTap: () => onOpen != null
            ? onOpen!(post.id)
            : app.go(Destination.sanghaThread, id: post.id),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (post.pinned) ...[
                    Icon(
                      Icons.push_pin_outlined,
                      size: 14,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Expanded(
                    child: AtmaText(
                      post.kind == 'question' ? 'Question' : 'Reflection',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (post.locked) ...[
                    const SizedBox(width: 8),
                    const Icon(Icons.lock_outline_rounded, size: 13),
                  ],
                  const SizedBox(width: 8),
                  Flexible(
                    child: AtmaText(
                      _date(context, post.createdAt),
                      translate: false,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: AtmaColors.muted(context),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (SanghaCircle.find(post.circleId)
                      case final SanghaCircle c)
                    AtmaText(
                      c.title,
                      style: TextStyle(
                        fontSize: 11,
                        color: AtmaColors.muted(context),
                      ),
                    ),
                  if (post.verseId.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AtmaColors.accent(context)
                            .withValues(alpha: 0.09),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: AtmaText(
                        post.verseReference.isEmpty
                            ? post.verseId
                            : post.verseReference,
                        translate: false,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AtmaColors.accent(context),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              AtmaText(
                post.title,
                translate: false,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  height: 1.32,
                ),
              ),
              const SizedBox(height: 8),
              AtmaText(
                post.body,
                translate: false,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AtmaColors.muted(context), height: 1.5),
              ),
              const SizedBox(height: 14),
              SanghaAuthor(
                app: app,
                uid: post.authorId,
                fallback: post.nickname,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

String _date(BuildContext context, DateTime date) =>
    MaterialLocalizations.of(context).formatShortDate(date.toLocal());

class SanghaThreadScreen extends StatefulWidget {
  const SanghaThreadScreen({
    super.key,
    required this.app,
    required this.postId,
  });
  final AppController app;
  final String postId;
  @override
  State<SanghaThreadScreen> createState() => _SanghaThreadScreenState();
}

class _SanghaThreadScreenState extends State<SanghaThreadScreen> {
  List<SanghaMention> _participants(SanghaPost post) => {
    post.authorId: SanghaMention(post.authorId, post.nickname),
    for (final r in [...older, ...seenReplies.values])
      if (!r.removed && app.sangha.visible(r.authorId))
        r.authorId: SanghaMention(r.authorId, r.nickname, replyId: r.id),
  }.values.where((m) => m.uid != app.sangha.uid).toList();

  Future<void> _respond(SanghaPost post, SanghaReply target) async {
    if (!await ensureSanghaMember(context, app) || !mounted) return;
    if (!app.sangha.member!.joined.contains(post.circleId)) {
      if (!await _action(
            context,
            () => app.sangha.changeList('joined', post.circleId, true),
          ) ||
          !mounted) {
        return;
      }
    }
    await _writeReply(post, replyTo: target);
  }

  Future<void> _writeReply(SanghaPost post, {SanghaReply? replyTo}) async {
    final id = await _replyEditor(
      context,
      app,
      post,
      replyTo: replyTo,
      participants: _participants(post),
    );
    if (!mounted || id == null) return;
    try {
      final confirmed = await app.sangha.repository.getReply(post.id, id);
      if (mounted && confirmed != null) {
        setState(() {
          seenReplies[id] = confirmed;
          collapsed.remove(confirmed.parentReplyId);
        });
        if (mounted) showMessage(context, 'Reply shared');
      }
    } catch (e) {
      if (mounted) showMessage(context, SanghaService.message(e));
    }
  }

  Stream<SanghaPost?>? postStream;
  Stream<List<SanghaReply>>? replyStream;
  final older = <SanghaReply>[];
  final seenReplies = <String, SanghaReply>{};
  SanghaReply? replyCursor;
  final collapsed = <String>{};
  bool hasMore = true, loadingMore = false, thanking = false;
  String? error;
  AppController get app => widget.app;
  @override
  void initState() {
    super.initState();
    app.sangha.start();
    _connect();
  }

  void _connect() {
    try {
      postStream = app.auth.isAuthenticated
          ? app.sangha.repository.watchPost(widget.postId)
          : null;
      replyStream = app.auth.isAuthenticated
          ? app.sangha.repository.watchReplies(widget.postId)
          : null;
      error = null;
    } catch (e) {
      error = SanghaService.message(e);
    }
  }

  Future<void> _more(SanghaReply last) async {
    setState(() => loadingMore = true);
    try {
      final page = await app.sangha.repository.moreReplies(widget.postId, last);
      if (mounted) {
        setState(() {
          older.addAll(page);
          if (page.isNotEmpty) replyCursor = page.last;
          hasMore = page.length == 30;
        });
      }
    } catch (e) {
      if (mounted) showMessage(context, SanghaService.message(e));
    } finally {
      if (mounted) setState(() => loadingMore = false);
    }
  }

  Future<void> _menu(
    String value,
    SanghaPost post, {
    SanghaReply? reply,
  }) async {
    final authorId = reply?.authorId ?? post.authorId;
    if (value == 'edit') {
      if (reply != null) {
        await _replyEditor(context, app, post, existing: reply);
        await _refreshReply(reply);
      } else {
        await _composePost(
          context,
          app,
          SanghaCircle.find(post.circleId)!,
          existing: post,
        );
      }
    } else if (value == 'delete' || value == 'hide') {
      final confirmed = await _confirm(
        context,
        value == 'hide'
            ? 'Remove this contribution?'
            : 'Delete this contribution?',
        'Its text will be removed. Replies to a discussion remain in the circle’s history.',
      );
      if (confirmed && mounted) {
        await _action(
          context,
          () => value == 'hide'
              ? app.sangha.repository.moderate(
                  post.id,
                  'hide',
                  replyId: reply?.id ?? '',
                )
              : reply == null
              ? app.sangha.repository.removePost(post.id)
              : app.sangha.repository.removeReply(post.id, reply.id),
        );
      }
    } else if (value == 'report' || value == 'reportUser') {
      await _report(
        context,
        app,
        post.id,
        reply?.id ?? '',
        authorId,
        user: value == 'reportUser',
      );
    } else if (value == 'block') {
      if (await _confirm(
            context,
            'Block this seeker?',
            'Their discussions and replies will be hidden for you. You can unblock them from Sangha options.',
          ) &&
          mounted) {
        await _action(
          context,
          () => app.sangha.changeList('blocked', authorId, true),
        );
      }
    } else if (value == 'locked' || value == 'pinned') {
      await _action(
        context,
        () => app.sangha.repository.moderate(post.id, value),
      );
    }
    if (reply != null && (value == 'delete' || value == 'hide')) {
      await _refreshReply(reply);
    }
  }

  Future<void> _refreshReply(SanghaReply reply) async {
    try {
      final confirmed = await app.sangha.repository.getReply(
        widget.postId,
        reply.id,
      );
      if (mounted && confirmed != null) {
        setState(() {
          older.removeWhere((r) => r.id == reply.id);
          seenReplies[reply.id] = confirmed;
        });
      }
    } catch (e) {
      if (mounted) showMessage(context, SanghaService.message(e));
    }
  }

  List<PopupMenuEntry<String>> _items(SanghaPost post, [SanghaReply? reply]) {
    final mine = (reply?.authorId ?? post.authorId) == app.sangha.uid;
    final removed = reply?.removed ?? post.removed;
    return [
      if (mine && !removed && !post.locked && !post.removed) ...[
        const PopupMenuItem(value: 'edit', child: AtmaText('Edit')),
        const PopupMenuItem(value: 'delete', child: AtmaText('Delete')),
      ],
      if (!mine) ...[
        if (!removed)
          const PopupMenuItem(
            value: 'report',
            child: AtmaText('Report contribution'),
          ),
        const PopupMenuItem(
          value: 'reportUser',
          child: AtmaText('Report seeker'),
        ),
        const PopupMenuItem(value: 'block', child: AtmaText('Block seeker')),
      ],
      if (app.sangha.moderator && !removed) ...[
        if (reply == null) ...[
          PopupMenuItem(
            value: 'pinned',
            child: AtmaText(
              post.pinned ? 'Unpin discussion' : 'Pin discussion',
            ),
          ),
          PopupMenuItem(
            value: 'locked',
            child: AtmaText(
              post.locked ? 'Reopen discussion' : 'Close discussion',
            ),
          ),
        ],
        const PopupMenuItem(
          value: 'hide',
          child: AtmaText('Remove contribution'),
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app.sangha,
    builder: (context, _) => StreamBuilder<SanghaPost?>(
      stream: postStream,
      builder: (context, snapshot) {
        final post = snapshot.data;
        final issue =
            error ??
            (snapshot.hasError ? SanghaService.message(snapshot.error!) : null);
        final saved = app.sangha.member?.saved.contains(widget.postId) == true;
        final hidden = post != null && !app.sangha.visible(post.authorId);
        return Scaffold(
          appBar: PageHeader(
            title: 'Discussion',
            onBack: app.back,
            logo: false,
            actions: [
              if (post != null && !post.removed && !hidden)
                IconButton(
                  tooltip: context.tr(
                    saved ? 'Unsave discussion' : 'Save discussion',
                  ),
                  icon: Icon(
                    saved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                  ),
                  onPressed: () => _action(
                    context,
                    () => app.sangha.changeList('saved', post.id, !saved),
                  ),
                ),
              if (post != null && _items(post).isNotEmpty && !hidden)
                PopupMenuButton<String>(
                  tooltip: context.tr('Discussion options'),
                  onSelected: (value) => _menu(value, post),
                  itemBuilder: (_) => _items(post),
                ),
            ],
          ),
          bottomNavigationBar: post != null && !post.removed && !hidden
              ? SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: post.locked
                        ? const AtmaText(
                            'This discussion is closed. You can still read and reflect.',
                            textAlign: TextAlign.center,
                          )
                        : AtmaFilledButton.icon(
                            key: const ValueKey('sangha-reply'),
                            onPressed: () async {
                              if (!await ensureSanghaMember(context, app) ||
                                  !context.mounted) {
                                return;
                              }
                              if (!app.sangha.member!.joined.contains(
                                post.circleId,
                              )) {
                                if (!await _action(
                                      context,
                                      () => app.sangha.changeList(
                                        'joined',
                                        post.circleId,
                                        true,
                                      ),
                                    ) ||
                                    !context.mounted) {
                                  return;
                                }
                              }
                              await _writeReply(post);
                            },
                            icon: const Icon(Icons.reply_rounded, size: 19),
                            label: const AtmaText('Add a thoughtful reply'),
                          ),
                  ),
                )
              : null,
          body: issue != null
              ? Center(
                  child: _Notice(
                    message: issue,
                    onRetry: () => setState(_connect),
                  ),
                )
              : snapshot.connectionState == ConnectionState.waiting
              ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
              : post == null
              ? const _Empty(
                  'Discussion unavailable',
                  'It may no longer be available. Return to your circle to continue.',
                )
              : hidden
              ? const _Empty(
                  'This seeker is blocked',
                  'You can manage blocked seekers from Sangha options.',
                )
              : StreamBuilder<List<SanghaReply>>(
                  stream: replyStream,
                  builder: (context, repliesSnapshot) {
                    final firstPage = repliesSnapshot.data;
                    if (replyCursor == null &&
                        firstPage != null &&
                        firstPage.isNotEmpty) {
                      replyCursor = firstPage.last;
                    }
                    seenReplies.addAll({
                      for (final r in repliesSnapshot.data ?? <SanghaReply>[])
                        r.id: r,
                    });
                    final replies = {
                      for (final r in older) r.id: r,
                      ...seenReplies,
                    }.values.toList()..sort(_oldestReply);
                    return ContentList(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                      children: [
                        if (post.removed)
                          const _Empty(
                            'This discussion was removed',
                            'Replies remain here for context.',
                          )
                        else
                          GlassCard(
                            key: const ValueKey('sangha-original-post'),
                            dense: true,
                            color: Theme.of(context)
                                .colorScheme
                                .primaryContainer
                                .withValues(
                                  alpha:
                                      Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? 0.20
                                      : 0.32,
                                ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: BorderSide(
                                color: Theme.of(context).colorScheme.primary
                                    .withValues(
                                      alpha:
                                          Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? 0.42
                                          : 0.30,
                                    ),
                                width: 1.25,
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .primary
                                                .withValues(
                                                  alpha:
                                                      Theme.of(context)
                                                              .brightness ==
                                                          Brightness.dark
                                                      ? 0.18
                                                      : 0.10,
                                                ),
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                post.kind == 'question'
                                                    ? Icons.help_outline_rounded
                                                    : Icons
                                                          .self_improvement_rounded,
                                                size: 13,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .primary,
                                              ),
                                              const SizedBox(width: 5),
                                              const Flexible(
                                                child: AtmaText(
                                                  'Original discussion',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    letterSpacing: 0.25,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      if (post.pinned) ...[
                                        const SizedBox(width: 8),
                                        Icon(
                                          Icons.push_pin_outlined,
                                          size: 14,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primary,
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  SelectableText(
                                    post.title,
                                    scrollPhysics:
                                        const NeverScrollableScrollPhysics(),
                                    style: AtmaType.forText(
                                      post.title,
                                      Theme.of(context).textTheme.headlineSmall
                                          ?.copyWith(
                                            height: 1.30,
                                            fontSize: 22,
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  AtmaText(
                                    post.kind == 'question'
                                        ? 'Question'
                                        : 'Personal reflection',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  SanghaAuthor(
                                    app: app,
                                    uid: post.authorId,
                                    fallback: post.nickname,
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 8,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      AtmaText(
                                        _date(context, post.createdAt),
                                        translate: false,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AtmaColors.muted(context),
                                        ),
                                      ),
                                      if (post.edited)
                                        const AtmaText(
                                          'Edited',
                                          style: TextStyle(fontSize: 11),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 18),
                                  SelectableText(
                                    post.body,
                                    scrollPhysics:
                                        const NeverScrollableScrollPhysics(),
                                    style: AtmaType.forText(
                                      post.body,
                                      const TextStyle(
                                        height: 1.65,
                                        fontSize: 16.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  if (post.verseId.isNotEmpty) ...[
                                    const SizedBox(height: 18),
                                    _VerseLink(app: app, post: post),
                                  ],
                                  if (post.promptKey.isNotEmpty) ...[
                                    const SizedBox(height: 16),
                                    Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .surfaceContainerHighest
                                            .withValues(
                                              alpha:
                                                  Theme.of(context)
                                                          .brightness ==
                                                      Brightness.dark
                                                  ? 0.25
                                                  : 0.40,
                                            ),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const _SectionLabel(
                                            'Shared weekly reflection',
                                          ),
                                          const SizedBox(height: 6),
                                          AtmaText(
                                            SanghaPrompt.at(
                                              DateTime.tryParse(
                                                    '${post.promptKey}T12:00:00Z',
                                                  ) ??
                                                  post.createdAt,
                                            ).text(app.uiLanguage),
                                            translate: false,
                                            style: TextStyle(
                                              color: AtmaColors.muted(context),
                                              height: 1.5,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  if (app.sangha.uid != null) ...[
                                    const SizedBox(height: 16),
                                    const Divider(height: 1, thickness: 0.6),
                                    const SizedBox(height: 6),
                                    _Gratitude(app: app, postId: post.id),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        const SizedBox(height: 28),
                        Container(
                          key: const ValueKey('sangha-conversation-header'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest
                                .withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.forum_outlined,
                                size: 20,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AtmaText(
                                      'Conversation',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    AtmaText(
                                      'Replies to the original discussion',
                                      style: TextStyle(fontSize: 11.5),
                                    ),
                                  ],
                                ),
                              ),
                              if (replies.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: AtmaText(
                                    '${replies.where((r) => app.sangha.visible(r.authorId)).length}',
                                    translate: false,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onPrimary,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (repliesSnapshot.hasError)
                          _Notice(
                            message: SanghaService.message(
                              repliesSnapshot.error!,
                            ),
                            onRetry: () => setState(_connect),
                          ),
                        if (repliesSnapshot.hasData &&
                            replies
                                .where((r) => app.sangha.visible(r.authorId))
                                .isEmpty)
                          const _Empty(
                            'Room for your perspective',
                            'Listen closely. Reply with care.',
                          ),
                        for (final reply in sanghaThreadOrder(replies).where(
                          (r) =>
                              app.sangha.visible(r.authorId) &&
                              !collapsed.contains(r.parentReplyId),
                        ))
                          Padding(
                            padding: EdgeInsets.only(
                              bottom: 14,
                              left: reply.parentReplyId.isEmpty ? 0 : 16,
                            ),
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(14, 8, 10, 12),
                              decoration: BoxDecoration(
                                color: reply.parentReplyId.isEmpty
                                    ? Theme.of(context)
                                          .colorScheme
                                          .surfaceContainerLow
                                          .withValues(alpha: 0.82)
                                    : Theme.of(context)
                                          .colorScheme
                                          .surfaceContainerHighest
                                          .withValues(alpha: 0.62),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: reply.parentReplyId.isEmpty
                                      ? Theme.of(context)
                                            .colorScheme
                                            .outlineVariant
                                            .withValues(alpha: 0.48)
                                      : Theme.of(context).colorScheme.primary
                                            .withValues(alpha: 0.22),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: SanghaAuthor(
                                          app: app,
                                          uid: reply.authorId,
                                          fallback: reply.nickname,
                                        ),
                                      ),
                                      if (reply.edited)
                                        const AtmaText(
                                          'Edited',
                                          style: TextStyle(fontSize: 11),
                                        ),
                                      if (_items(post, reply).isNotEmpty)
                                        PopupMenuButton<String>(
                                          tooltip: context.tr('Reply options'),
                                          onSelected: (value) =>
                                              _menu(value, post, reply: reply),
                                          itemBuilder: (_) =>
                                              _items(post, reply),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  if (reply.replyToNickname.isNotEmpty) ...[
                                    Row(
                                      children: [
                                        Icon(
                                          Icons
                                              .subdirectory_arrow_right_rounded,
                                          size: 15,
                                          color: AtmaColors.accent(context),
                                        ),
                                        const SizedBox(width: 5),
                                        Flexible(
                                          child: AtmaText(
                                            '@${reply.replyToNickname}',
                                            translate: false,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: AtmaColors.accent(context),
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                  ],
                                  reply.removed
                                      ? AtmaText(
                                          'Reply removed',
                                          style: TextStyle(
                                            color: AtmaColors.muted(context),
                                            fontStyle: FontStyle.italic,
                                          ),
                                        )
                                      : _MentionBody(reply: reply),
                                  const SizedBox(height: 10),
                                  AtmaText(
                                    _date(context, reply.createdAt),
                                    translate: false,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AtmaColors.muted(context),
                                    ),
                                  ),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 2,
                                    children: [
                                      if (!reply.removed &&
                                          !post.removed &&
                                          !post.locked)
                                        TextButton.icon(
                                          key: ValueKey('reply-to-${reply.id}'),
                                          onPressed: () =>
                                              _respond(post, reply),
                                          icon: const Icon(
                                            Icons.reply_rounded,
                                            size: 16,
                                          ),
                                          label: const AtmaText('Reply'),
                                        ),
                                      if (reply.parentReplyId.isEmpty &&
                                          replies.any(
                                            (r) =>
                                                r.parentReplyId == reply.id &&
                                                app.sangha.visible(r.authorId),
                                          ))
                                        TextButton(
                                          onPressed: () => setState(() {
                                            collapsed.contains(reply.id)
                                                ? collapsed.remove(reply.id)
                                                : collapsed.add(reply.id);
                                          }),
                                          child: AtmaText(
                                            collapsed.contains(reply.id)
                                                ? 'Show replies'
                                                : 'Hide replies',
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        if (hasMore && replies.length >= 30)
                          TextButton(
                            onPressed: loadingMore
                                ? null
                                : () => _more(replyCursor ?? replies.last),
                            child: AtmaText(
                              loadingMore ? 'Loading…' : 'More replies',
                            ),
                          ),
                      ],
                    );
                  },
                ),
        );
      },
    ),
  );
}

class _MentionBody extends StatelessWidget {
  const _MentionBody({required this.reply});
  final SanghaReply reply;
  @override
  Widget build(BuildContext context) {
    final names = reply.mentions.map((m) => '@${m.nickname}').toSet().toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    final pattern = names.isEmpty
        ? null
        : RegExp(names.map(RegExp.escape).join('|'));
    final spans = <TextSpan>[];
    var offset = 0;
    for (final match in pattern?.allMatches(reply.body) ?? <RegExpMatch>[]) {
      if (match.start > offset) {
        spans.add(TextSpan(text: reply.body.substring(offset, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(0),
          style: TextStyle(
            color: AtmaColors.accent(context),
            fontWeight: FontWeight.w700,
          ),
        ),
      );
      offset = match.end;
    }
    spans.add(TextSpan(text: reply.body.substring(offset)));
    return SelectableText.rich(
      TextSpan(children: spans),
      scrollPhysics: const NeverScrollableScrollPhysics(),
      style: AtmaType.forText(
        reply.body,
        const TextStyle(height: 1.65, fontSize: 14),
      ),
    );
  }
}

class _VerseLink extends StatelessWidget {
  const _VerseLink({required this.app, required this.post});
  final AppController app;
  final SanghaPost post;
  @override
  Widget build(BuildContext context) {
    final verse = app.catalog.findPassage(post.verseId);
    return GlassCard(
      dense: true,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: Theme.of(context).colorScheme.outlineVariant.withValues(
            alpha: Theme.of(context).brightness == Brightness.dark
                ? 0.35
                : 0.50,
          ),
        ),
      ),
      child: ListTile(
        leading: const Icon(Icons.menu_book_outlined),
        title: AtmaText(
          verse?.reference ?? 'Referenced verse',
          translate: verse == null,
        ),
        subtitle: const AtmaText('Read the source'),
        trailing: const Icon(Icons.arrow_forward_rounded, size: 18),
        onTap: () async {
          if (verse == null) {
            await app.fetchVerseForLanguage(
              post.verseId,
              app.readingLanguage.code,
            );
          }
          final found = app.findLoadedPassage(post.verseId);
          if (!context.mounted) return;
          if (found == null) {
            showMessage(
              context,
              'This verse is not available in your current edition.',
            );
            return;
          }
          app.openPassage(post.verseId);
        },
      ),
    );
  }
}

class _Gratitude extends StatefulWidget {
  const _Gratitude({required this.app, required this.postId});
  final AppController app;
  final String postId;
  @override
  State<_Gratitude> createState() => _GratitudeState();
}

class _GratitudeState extends State<_Gratitude> {
  Stream<bool>? stream;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    stream = widget.app.sangha.repository.watchGratitude(
      widget.postId,
      widget.app.sangha.uid!,
    );
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<bool>(
    stream: stream,
    builder: (context, snapshot) => Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: busy
            ? null
            : () async {
                if (!await ensureSanghaMember(context, widget.app) ||
                    !context.mounted) {
                  return;
                }
                setState(() => busy = true);
                await _action(
                  context,
                  () => widget.app.sangha.repository.thank(
                    widget.postId,
                    widget.app.sangha.uid!,
                    snapshot.data != true,
                  ),
                );
                if (mounted) setState(() => busy = false);
              },
        icon: Icon(
          snapshot.data == true
              ? Icons.favorite_rounded
              : Icons.favorite_border_rounded,
          size: 18,
        ),
        label: AtmaText(
          snapshot.data == true ? 'Gratitude offered' : 'Offer gratitude',
        ),
      ),
    ),
  );
}

Future<void> _composePost(
  BuildContext context,
  AppController app,
  SanghaCircle circle, {
  SanghaPost? existing,
  Passage? initialVerse,
  ValueChanged<String>? onPublished,
}) async {
  final id = await Navigator.of(context).push<String>(
    MaterialPageRoute(
      builder: (_) => _PostComposer(
        app: app,
        circle: circle,
        existing: existing,
        initialVerse: initialVerse,
      ),
    ),
  );
  if (id != null && context.mounted && existing == null) {
    if (onPublished != null) {
      onPublished(id);
    } else {
      app.go(Destination.sanghaThread, id: id);
    }
  }
}

class _PostComposer extends StatefulWidget {
  const _PostComposer({
    required this.app,
    required this.circle,
    this.existing,
    this.initialVerse,
  });
  final AppController app;
  final SanghaCircle circle;
  final SanghaPost? existing;
  final Passage? initialVerse;
  @override
  State<_PostComposer> createState() => _PostComposerState();
}

class _PostComposerState extends State<_PostComposer> {
  final draftId = newSanghaDraftId();
  late final title = TextEditingController(text: widget.existing?.title ?? '');
  late final body = TextEditingController(text: widget.existing?.body ?? '');
  late String kind =
      widget.existing?.kind ??
      (widget.circle.id == 'contemplation' ? 'reflection' : 'question');
  Passage? verse;
  bool busy = false;
  String? error;
  final form = GlobalKey<FormState>();
  late final owner = widget.app.sangha.uid;
  @override
  void initState() {
    super.initState();
    verse =
        widget.initialVerse ??
        widget.app.catalog.findPassage(widget.existing?.verseId ?? '');
  }

  @override
  void dispose() {
    title.dispose();
    body.dispose();
    super.dispose();
  }

  bool get dirty =>
      title.text != (widget.existing?.title ?? '') ||
      body.text != (widget.existing?.body ?? '') ||
      (widget.existing == null && verse?.id != widget.initialVerse?.id);
  Future<void> _back() async {
    if (busy) return;
    if (!dirty ||
        await _confirm(
          context,
          'Discard this draft?',
          'Your unpublished writing will be discarded.',
        )) {
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> _save() async {
    if (busy || !form.currentState!.validate()) return;
    if (owner == null ||
        widget.app.sangha.uid != owner ||
        !widget.app.sangha.ready) {
      showMessage(context, 'Your session changed. Please reopen this draft.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final existing = widget.existing;
      String id;
      if (existing != null) {
        await widget.app.sangha.repository.editPost(
          existing.id,
          title.text,
          body.text,
        );
        id = existing.id;
      } else {
        final prompt = SanghaPrompt.at(DateTime.now());
        id = await widget.app.sangha.repository.publish(
          owner!,
          SanghaPost(
            id: draftId,
            circleId: widget.circle.id,
            authorId: owner!,
            nickname: widget.app.sangha.member!.nickname,
            title: title.text.trim(),
            body: body.text.trim(),
            kind: kind,
            createdAt: DateTime.now(),
            verseId: verse?.id ?? '',
            verseReference: verse?.reference ?? '',
            promptKey: widget.circle.id == 'contemplation' ? prompt.key : '',
          ),
        );
      }
      if (existing == null) widget.app.dipti.recordSanghaDiscussionCreated();
      if (mounted) Navigator.pop(context, id);
    } catch (e) {
      if (mounted) setState(() => error = SanghaService.message(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _back();
    },
    child: Scaffold(
      appBar: PageHeader(
        title: widget.existing == null
            ? 'Start a discussion'
            : 'Edit discussion',
        onBack: _back,
        logo: false,
      ),
      body: Form(
        key: form,
        child: ContentList(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
          children: [
            AtmaText(
              widget.circle.title,
              style: TextStyle(color: AtmaColors.muted(context)),
            ),
            const SizedBox(height: 18),
            if (widget.existing == null) ...[
              Wrap(
                spacing: 8,
                children: [
                  for (final item in const [
                    ('question', 'Question'),
                    ('reflection', 'Reflection'),
                  ])
                    ChoiceChip(
                      label: AtmaText(item.$2),
                      selected: kind == item.$1,
                      onSelected: busy
                          ? null
                          : (_) => setState(() => kind = item.$1),
                    ),
                ],
              ),
              const SizedBox(height: 18),
            ],
            if (widget.circle.id == 'contemplation' &&
                widget.existing == null) ...[
              AtmaText(
                SanghaPrompt.at(DateTime.now()).text(widget.app.uiLanguage),
                translate: false,
                style: TextStyle(height: 1.6, color: AtmaColors.muted(context)),
              ),
              const SizedBox(height: 20),
            ],
            TextFormField(
              key: const ValueKey('sangha-post-title'),
              scrollPhysics: const ClampingScrollPhysics(),
              controller: title,
              enabled: !busy,
              maxLength: 120,
              minLines: 1,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: context.tr('A clear title'),
              ),
              validator: (v) => (v?.trim().length ?? 0) < 3
                  ? context.tr('Add a title with at least 3 characters.')
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              key: const ValueKey('sangha-post-body'),
              scrollPhysics: const ClampingScrollPhysics(),
              controller: body,
              enabled: !busy,
              minLines: 7,
              maxLines: 18,
              maxLength: 4000,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: context.tr('Your contribution'),
                alignLabelWithHint: true,
                hintText: context.tr(
                  'Share your question or experience. Name the source if you quote a teaching.',
                ),
              ),
              validator: (v) => (v?.trim().isEmpty ?? true)
                  ? context.tr('Write a few words before sharing.')
                  : null,
            ),
            const SizedBox(height: 12),
            if (widget.existing == null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: busy || widget.initialVerse != null
                      ? null
                      : () async {
                          if (verse != null) {
                            setState(() => verse = null);
                            return;
                          }
                          final selected = await showGlassBottomSheet<Passage>(
                            context: context,
                            isScrollControlled: true,
                            builder: (_) => _VersePicker(app: widget.app),
                          );
                          if (mounted && selected != null) {
                            setState(() => verse = selected);
                          }
                        },
                  icon: Icon(
                    verse == null || widget.initialVerse != null
                        ? Icons.menu_book_outlined
                        : Icons.close_rounded,
                    size: 18,
                  ),
                  label: verse == null
                      ? const AtmaText('Attach a verse')
                      : AtmaText(verse!.reference, translate: false),
                ),
              ),
            const SizedBox(height: 14),
            AtmaText(
              'Posted with your Sangha nickname. Please keep personal details private.',
              style: TextStyle(
                fontSize: 12,
                color: AtmaColors.muted(context),
                height: 1.5,
              ),
            ),
            if (error != null) ...[
              const SizedBox(height: 16),
              _Notice(message: error!),
            ],
            const SizedBox(height: 22),
            AtmaFilledButton(
              key: const ValueKey('sangha-publish'),
              onPressed: busy ? null : _save,
              child: AtmaText(
                busy
                    ? 'Sharing…'
                    : widget.existing == null
                    ? 'Share with circle'
                    : 'Save changes',
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _VersePicker extends StatefulWidget {
  const _VersePicker({required this.app});
  final AppController app;
  @override
  State<_VersePicker> createState() => _VersePickerState();
}

class _VersePickerState extends State<_VersePicker> {
  final scriptureQuery = TextEditingController();
  final referenceQuery = TextEditingController();
  Scripture? scripture;
  Passage? verse;
  _VersePickerMenu openMenu = _VersePickerMenu.scriptures;

  @override
  void dispose() {
    scriptureQuery.dispose();
    referenceQuery.dispose();
    super.dispose();
  }

  List<Scripture> get _scriptures {
    final query = scriptureQuery.text.trim().toLowerCase();
    return widget.app.catalog.scriptures.where((item) {
      return query.isEmpty ||
          '${item.title} ${item.sanskrit} ${item.id}'.toLowerCase().contains(
            query,
          );
    }).toList();
  }

  List<Passage> get _verses {
    final selected = scripture;
    if (selected == null) return const [];
    final query = referenceQuery.text.trim().toLowerCase();
    return widget.app.catalog
        .versesFor(selected.id)
        .where((item) {
          return query.isEmpty ||
              '${item.location} ${item.reference} ${item.id}'
                  .toLowerCase()
                  .contains(query);
        })
        .take(60)
        .toList();
  }

  void _selectScripture(Scripture selected) {
    setState(() {
      scripture = selected;
      verse = null;
      scriptureQuery.text = selected.titleFor(widget.app.uiLanguage);
      referenceQuery.clear();
      openMenu = _VersePickerMenu.references;
    });
  }

  void _selectVerse(Passage selected) {
    setState(() {
      verse = selected;
      referenceQuery.text = selected.location;
      openMenu = _VersePickerMenu.none;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scriptures = _scriptures;
    final verses = _verses;
    final showScriptures = openMenu == _VersePickerMenu.scriptures;
    final showReferences = openMenu == _VersePickerMenu.references;
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .78,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: AtmaText(
                  'Attach a verse',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: 6),
              AtmaText(
                'Choose a scripture to filter verses.',
                style: TextStyle(
                  fontSize: 13,
                  color: AtmaColors.muted(context),
                ),
              ),
              const SizedBox(height: 16),
              _VersePickerCombo(
                fieldKey: const ValueKey('sangha-scripture-combo'),
                controller: scriptureQuery,
                label: 'Scripture',
                hint: 'Search or choose scripture',
                enabled: true,
                open: showScriptures,
                onTap: () =>
                    setState(() => openMenu = _VersePickerMenu.scriptures),
                onMenuToggle: () => setState(
                  () => openMenu = showScriptures
                      ? _VersePickerMenu.none
                      : _VersePickerMenu.scriptures,
                ),
                onChanged: (_) => setState(() {
                  scripture = null;
                  verse = null;
                  referenceQuery.clear();
                  openMenu = _VersePickerMenu.scriptures;
                }),
              ),
              const SizedBox(height: 12),
              _VersePickerCombo(
                fieldKey: const ValueKey('sangha-verse-reference-combo'),
                controller: referenceQuery,
                label: 'Verse reference',
                hint: scripture == null
                    ? 'Choose a scripture first'
                    : 'Type 1.2 or choose a verse',
                enabled: scripture != null,
                open: showReferences,
                onTap: () {
                  if (scripture != null) {
                    setState(() => openMenu = _VersePickerMenu.references);
                  }
                },
                onMenuToggle: () {
                  if (scripture != null) {
                    setState(
                      () => openMenu = showReferences
                          ? _VersePickerMenu.none
                          : _VersePickerMenu.references,
                    );
                  }
                },
                onChanged: (_) => setState(() {
                  verse = null;
                  openMenu = _VersePickerMenu.references;
                }),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: showScriptures
                    ? _VersePickerList<Scripture>(
                        items: scriptures,
                        emptyTitle: 'No matching scriptures',
                        emptyBody: 'Try a different word.',
                        itemBuilder: (item) => ListTile(
                          key: ValueKey('sangha-scripture-option-${item.id}'),
                          leading: const Icon(Icons.menu_book_outlined),
                          title: AtmaText(
                            item.titleFor(widget.app.uiLanguage),
                            translate: false,
                          ),
                          subtitle: item.sanskrit.isEmpty
                              ? null
                              : AtmaText(item.sanskrit, translate: false),
                          trailing: item.id == scripture?.id
                              ? const Icon(Icons.check_rounded)
                              : null,
                          onTap: () => _selectScripture(item),
                        ),
                      )
                    : showReferences && scripture == null
                    ? const _Empty(
                        'Choose a scripture first',
                        'Select or search for the scripture above.',
                      )
                    : showReferences
                    ? _VersePickerList<Passage>(
                        items: verses,
                        emptyTitle: 'No matching verses',
                        emptyBody: 'Try 1.2 or another reference.',
                        itemBuilder: (item) => ListTile(
                          key: ValueKey('sangha-verse-option-${item.id}'),
                          title: AtmaText(item.location, translate: false),
                          subtitle: AtmaText(
                            item.reference,
                            translate: false,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: item.id == verse?.id
                              ? const Icon(Icons.check_rounded)
                              : null,
                          onTap: () => _selectVerse(item),
                        ),
                      )
                    : verse == null
                    ? const _Empty(
                        'Choose a verse reference',
                        'Type 1.2 or open the reference list.',
                      )
                    : ListView(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.menu_book_outlined),
                            title: AtmaText(verse!.reference, translate: false),
                            subtitle: AtmaText(
                              verse!.original,
                              translate: false,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 12),
              AtmaFilledButton(
                key: const ValueKey('sangha-attach-selected-verse'),
                onPressed: verse == null
                    ? null
                    : () => Navigator.pop(context, verse),
                child: const AtmaText('Attach selected verse'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _VersePickerMenu { none, scriptures, references }

class _VersePickerCombo extends StatelessWidget {
  const _VersePickerCombo({
    required this.fieldKey,
    required this.controller,
    required this.label,
    required this.hint,
    required this.enabled,
    required this.open,
    required this.onTap,
    required this.onMenuToggle,
    required this.onChanged,
  });
  final Key fieldKey;
  final TextEditingController controller;
  final String label;
  final String hint;
  final bool enabled;
  final bool open;
  final VoidCallback onTap;
  final VoidCallback onMenuToggle;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => TextField(
    key: fieldKey,
    controller: controller,
    enabled: enabled,
    onTap: onTap,
    onChanged: onChanged,
    textInputAction: TextInputAction.done,
    decoration: InputDecoration(
      labelText: context.tr(label),
      hintText: context.tr(hint),
      prefixIcon: const Icon(Icons.search_rounded),
      suffixIcon: IconButton(
        tooltip: context.tr(open ? 'Close' : 'Open'),
        onPressed: enabled ? onMenuToggle : null,
        icon: Icon(
          open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
        ),
      ),
    ),
  );
}

class _VersePickerList<T> extends StatelessWidget {
  const _VersePickerList({
    required this.items,
    required this.emptyTitle,
    required this.emptyBody,
    required this.itemBuilder,
  });
  final List<T> items;
  final String emptyTitle;
  final String emptyBody;
  final Widget Function(T item) itemBuilder;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return _Empty(emptyTitle, emptyBody);
    return ListView.builder(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: items.length,
      itemBuilder: (context, index) => itemBuilder(items[index]),
    );
  }
}

Future<String?> _replyEditor(
  BuildContext context,
  AppController app,
  SanghaPost post, {
  SanghaReply? existing,
  SanghaReply? replyTo,
  List<SanghaMention> participants = const [],
}) => showGlassBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _ReplyEditor(
    app: app,
    post: post,
    existing: existing,
    replyTo: replyTo,
    participants: participants,
  ),
);

class _ReplyEditor extends StatefulWidget {
  const _ReplyEditor({
    required this.app,
    required this.post,
    this.existing,
    this.replyTo,
    this.participants = const [],
  });
  final AppController app;
  final SanghaPost post;
  final SanghaReply? existing;
  final SanghaReply? replyTo;
  final List<SanghaMention> participants;
  @override
  State<_ReplyEditor> createState() => _ReplyEditorState();
}

class _ReplyEditorState extends State<_ReplyEditor> {
  final selectedMentions = <String, SanghaMention>{};
  final draftId = newSanghaDraftId();
  late final controller = TextEditingController(
    text: widget.existing?.body ?? '',
  );
  late final owner = widget.app.sangha.uid;
  String? error;
  bool busy = false;
  RegExpMatch? get mentionQuery {
    final selection = controller.selection;
    if (!selection.isValid || !selection.isCollapsed) return null;
    return RegExp(r'(?:^|\s)@([^\s@]*)$')
        .firstMatch(controller.text.substring(0, selection.extentOffset));
  }

  void _insertMention(SanghaMention person) {
    final match = mentionQuery;
    if (match == null) return;
    final end = controller.selection.extentOffset;
    final start = controller.text.lastIndexOf('@', end - 1);
    final replacement = '@${person.nickname} ';
    final value = controller.text.replaceRange(start, end, replacement);
    if (value.length > 2000) return;
    setState(() {
      selectedMentions[person.uid] = person;
      controller.value = TextEditingValue(
        text: value,
        selection: TextSelection.collapsed(offset: start + replacement.length),
      );
    });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (busy || controller.text.trim().isEmpty) {
      setState(() => error = 'Write a few words before sharing.');
      return;
    }
    if (owner == null ||
        widget.app.sangha.uid != owner ||
        !widget.app.sangha.ready) {
      setState(() => error = 'Your session changed. Please reopen this draft.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (widget.existing != null) {
        await widget.app.sangha.repository.editReply(
          widget.post.id,
          widget.existing!.id,
          controller.text,
        );
      } else {
        await widget.app.sangha.repository.reply(
          owner!,
          widget.post.id,
          widget.app.sangha.member!.nickname,
          controller.text,
          draftId: draftId,
          replyTo: widget.replyTo,
          mentions: selectedMentions.values
              .where((m) => controller.text.contains('@${m.nickname}'))
              .toList(),
        );
      }
      if (widget.existing == null) widget.app.dipti.recordSanghaReplyCreated();
      if (mounted) Navigator.pop(context, widget.existing?.id ?? draftId);
    } catch (e) {
      if (mounted) setState(() => error = SanghaService.message(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          22,
          8,
          22,
          22 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            AtmaText(
              widget.existing == null ? 'Add a thoughtful reply' : 'Edit reply',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 18),
            if (widget.replyTo != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AtmaColors.accent(context).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AtmaText(
                      '@${widget.replyTo!.nickname}',
                      translate: false,
                      style: TextStyle(
                        color: AtmaColors.accent(context),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    AtmaText(
                      widget.replyTo!.body,
                      translate: false,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    const AtmaText(
                      'Replies stay together, two levels deep.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            TextField(
              key: const ValueKey('sangha-reply-input'),
              controller: controller,
              enabled: !busy,
              minLines: 4,
              maxLines: 12,
              scrollPhysics: const ClampingScrollPhysics(),
              maxLength: 2000,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() {
                selectedMentions.removeWhere(
                  (_, m) => !controller.text.contains('@${m.nickname}'),
                );
              }),
              decoration: InputDecoration(
                hintText: context.tr('Listen closely. Reply with care.'),
              ),
            ),
            if (widget.existing == null) ...[
              const SizedBox(height: 6),
              const AtmaText(
                'Type @ to mention someone in this discussion.',
                style: TextStyle(fontSize: 12),
              ),
              if (mentionQuery != null)
                Builder(
                  builder: (context) {
                    final needle = mentionQuery!.group(1)!.toLowerCase();
                    final people = widget.participants
                        .where(
                          (m) =>
                              m.nickname.toLowerCase().startsWith(needle) &&
                              (!selectedMentions.containsKey(m.uid) ||
                                  controller.text.contains('@${m.nickname}')) &&
                              (selectedMentions.length < 3 ||
                                  selectedMentions.containsKey(m.uid)),
                        )
                        .take(5)
                        .toList();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (people.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: AtmaText(
                              'No matching participants. Mention up to three seekers.',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        for (final person in people)
                          ListTile(
                            key: ValueKey('mention-${person.uid}'),
                            dense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 8,
                            ),
                            leading: const Icon(
                              Icons.alternate_email_rounded,
                              size: 19,
                            ),
                            title: AtmaText(person.nickname, translate: false),
                            subtitle: const AtmaText('In this discussion'),
                            onTap: () => _insertMention(person),
                          ),
                      ],
                    );
                  },
                ),
            ],
            if (error != null) ...[
              const SizedBox(height: 10),
              AtmaText(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            AtmaFilledButton(
              onPressed: busy ? null : _save,
              child: AtmaText(busy ? 'Sharing…' : 'Share reply'),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<bool> _confirm(BuildContext context, String title, String body) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: AtmaText(title),
        content: AtmaText(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const AtmaText('Cancel'),
          ),
          AtmaFilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const AtmaText('Continue'),
          ),
        ],
      ),
    ) ==
    true;

Future<void> _showInvite(BuildContext context, SanghaCircle circle) =>
    showGlassBottomSheet<void>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AtmaText(
                'Invite a seeker',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              AtmaText(circle.title),
              const SizedBox(height: 12),
              const AtmaText(
                'In AtmaDeepa, open Sangha → Join with invitation and enter:',
              ),
              const SizedBox(height: 16),
              SelectableText(
                circle.code,
                scrollPhysics: const NeverScrollableScrollPhysics(),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 20),
              AtmaFilledButton.icon(
                onPressed: () => inviteToSangha(sheet, circle),
                icon: const Icon(Icons.ios_share_rounded, size: 18),
                label: const AtmaText('Share invitation'),
              ),
              TextButton(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: circle.code));
                  if (sheet.mounted) {
                    showMessage(sheet, 'Invitation code copied');
                  }
                },
                child: const AtmaText('Copy code'),
              ),
            ],
          ),
        ),
      ),
    );

Future<void> _report(
  BuildContext context,
  AppController app,
  String postId,
  String replyId,
  String authorId, {
  bool user = false,
}) async {
  if (!await ensureSanghaMember(context, app) || !context.mounted) return;
  final reason = await showGlassBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AtmaText(
              user ? 'Report seeker' : 'Report contribution',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            const AtmaText(
              'Your report is private. A moderator can review this contribution and take action.',
            ),
            const SizedBox(height: 12),
            for (final reason
                in user
                    ? const [
                        'User conduct',
                        'Unkind or abusive',
                        'Harassment or hate',
                        'Spam or promotion',
                        'Personal information',
                      ]
                    : const [
                        'Unkind or abusive',
                        'Harassment or hate',
                        'Unsafe advice',
                        'Off-topic',
                        'Spam or promotion',
                        'Misleading attribution',
                        'Personal information',
                      ])
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: AtmaText(reason),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.pop(sheet, reason),
              ),
          ],
        ),
      ),
    ),
  );
  if (reason != null && context.mounted) {
    await _action(
      context,
      () => app.sangha.repository.report(
        app.sangha.uid!,
        postId,
        replyId,
        authorId,
        reason,
      ),
      success: 'Report sent for review',
    );
  }
}

Future<void> _blockedSeekers(BuildContext context, AppController app) async {
  if (!await ensureSanghaMember(context, app) || !context.mounted) return;
  await showGlassBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => SafeArea(
      child: ListenableBuilder(
        listenable: app.sangha,
        builder: (sheet, _) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AtmaText(
                'Blocked seekers',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              if (app.sangha.member?.blocked.isEmpty ?? true)
                const _Empty(
                  'No blocked seekers',
                  'You can block a seeker from a discussion or reply menu.',
                ),
              for (final uid in app.sangha.member?.blocked ?? <String>[])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: SanghaAuthor(app: app, uid: uid, fallback: 'Seeker'),
                  trailing: TextButton(
                    onPressed: () => _action(
                      sheet,
                      () => app.sangha.changeList('blocked', uid, false),
                    ),
                    child: const AtmaText('Unblock'),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class SanghaActivityScreen extends StatelessWidget {
  const SanghaActivityScreen({super.key, required this.app});
  final AppController app;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: PageHeader(title: 'Replies for you', onBack: app.back),
    body: ListenableBuilder(
      listenable: app.sangha,
      builder: (context, _) {
        final items = app.sangha.activity
            .where((a) => app.sangha.visible(a.actorId))
            .toList();
        return ContentList(
          children: [
            const AtmaText(
              'A quiet place to return to conversations you began.',
            ),
            const SizedBox(height: 20),
            if (app.sangha.activityError != null)
              _Notice(
                message: app.sangha.activityError!,
                onRetry: app.sangha.retry,
              ),
            if (items.isEmpty)
              const _Empty(
                'No replies yet',
                'Replies and mentions from your discussions appear here.',
              ),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: GlassCard(
                  child: InkWell(
                    onTap: () async {
                      if (app.sangha.uid == null) return;
                      final ok = await _action(
                        context,
                        () => app.sangha.repository.markActivitySeen(
                          app.sangha.uid!,
                          item.id,
                        ),
                      );
                      if (context.mounted && ok) {
                        app.go(Destination.sanghaThread, id: item.postId);
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: SanghaAuthor(
                                  app: app,
                                  uid: item.actorId,
                                  fallback: 'Seeker',
                                ),
                              ),
                              if (!item.seen)
                                Icon(
                                  Icons.circle,
                                  size: 7,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          const AtmaText('Replied or mentioned you'),
                          const SizedBox(height: 8),
                          AtmaText(
                            _date(context, item.createdAt),
                            translate: false,
                            style: TextStyle(
                              fontSize: 11,
                              color: AtmaColors.muted(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (items.length >= 50)
              const AtmaText('Your 50 most recent replies are shown here.'),
          ],
        );
      },
    ),
  );
}

class SanghaSavedScreen extends StatefulWidget {
  const SanghaSavedScreen({super.key, required this.app});
  final AppController app;
  @override
  State<SanghaSavedScreen> createState() => _SanghaSavedScreenState();
}

class _SanghaSavedScreenState extends State<SanghaSavedScreen> {
  Future<List<SanghaPost>>? future;
  String signature = '';
  @override
  void initState() {
    super.initState();
    widget.app.sangha.start();
    widget.app.sangha.addListener(_update);
    _update();
  }

  void _update() {
    final next =
        '${widget.app.sangha.uid}:${widget.app.sangha.member?.saved.join(',')}';
    if (next == signature) return;
    signature = next;
    final ids = widget.app.sangha.member?.saved ?? [];
    try {
      future = ids.isEmpty
          ? Future.value([])
          : widget.app.sangha.repository.savedPosts(ids);
    } catch (e) {
      future = Future.error(e);
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.app.sangha.removeListener(_update);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: PageHeader(title: 'Saved discussions', onBack: widget.app.back),
    body: FutureBuilder<List<SanghaPost>>(
      future: future,
      builder: (context, snapshot) => ContentList(
        children: [
          if (snapshot.hasError)
            _Notice(
              message: SanghaService.message(snapshot.error!),
              onRetry: () {
                signature = '';
                _update();
              },
            ),
          if (snapshot.connectionState == ConnectionState.waiting)
            const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          if (snapshot.hasData &&
              snapshot.data!
                  .where(
                    (p) => !p.removed && widget.app.sangha.visible(p.authorId),
                  )
                  .isEmpty)
            const _Empty(
              'Keep a conversation close',
              'Save a discussion to return to it quietly, in your own time.',
            ),
          for (final post in snapshot.data ?? <SanghaPost>[])
            if (!post.removed && widget.app.sangha.visible(post.authorId))
              _PostRow(app: widget.app, post: post),
        ],
      ),
    ),
  );
}

class SanghaModerationScreen extends StatefulWidget {
  const SanghaModerationScreen({super.key, required this.app});
  final AppController app;
  @override
  State<SanghaModerationScreen> createState() => _SanghaModerationScreenState();
}

class _SanghaModerationScreenState extends State<SanghaModerationScreen> {
  Stream<List<SanghaReport>>? stream;
  @override
  void initState() {
    super.initState();
    if (widget.app.sangha.moderator) {
      stream = widget.app.sangha.repository.watchReports();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: PageHeader(title: 'Moderation', onBack: widget.app.back),
    body: !widget.app.sangha.moderator
        ? const _Empty(
            'Moderator access required',
            'This space is available to appointed Sangha moderators.',
          )
        : StreamBuilder<List<SanghaReport>>(
            stream: stream,
            builder: (context, snapshot) => ContentList(
              children: [
                const AtmaText(
                  'Review reports with care. Open the discussion for context before removing a contribution.',
                ),
                const SizedBox(height: 20),
                if (snapshot.hasError)
                  _Notice(
                    message: SanghaService.message(snapshot.error!),
                    onRetry: () => setState(
                      () =>
                          stream = widget.app.sangha.repository.watchReports(),
                    ),
                  ),
                if (snapshot.hasData && snapshot.data!.isEmpty)
                  const _Empty('No open reports', 'The report queue is clear.'),
                for (final report in snapshot.data ?? <SanghaReport>[])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: GlassCard(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AtmaText(
                              report.reason,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            SanghaAuthor(
                              app: widget.app,
                              uid: report.authorId,
                              fallback: 'Seeker',
                            ),
                            if (report.replyId.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              const AtmaText('Reported reply'),
                              _ReportedReply(
                                app: widget.app,
                                postId: report.postId,
                                replyId: report.replyId,
                              ),
                            ],
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              children: [
                                TextButton(
                                  onPressed: () => widget.app.go(
                                    Destination.sanghaThread,
                                    id: report.postId,
                                  ),
                                  child: const AtmaText('Read discussion'),
                                ),
                                TextButton(
                                  onPressed: () async {
                                    if (await _confirm(
                                          context,
                                          'Remove this contribution?',
                                          'Its text will be removed. Replies to a discussion remain in the circle’s history.',
                                        ) &&
                                        context.mounted) {
                                      await _action(context, () async {
                                        await widget.app.sangha.repository
                                            .moderate(
                                              report.postId,
                                              'hide',
                                              replyId: report.replyId,
                                            );
                                        await widget.app.sangha.repository
                                            .dismissReport(report.id);
                                      });
                                    }
                                  },
                                  child: const AtmaText('Remove'),
                                ),
                                TextButton(
                                  onPressed: () => _action(
                                    context,
                                    () => widget.app.sangha.repository
                                        .dismissReport(report.id),
                                  ),
                                  child: const AtmaText('Dismiss report'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                if ((snapshot.data?.length ?? 0) >= 50)
                  const AtmaText(
                    'The oldest 50 reports are shown. Resolve these to reveal the next reports.',
                  ),
              ],
            ),
          ),
  );
}

class _ReportedReply extends StatelessWidget {
  const _ReportedReply({
    required this.app,
    required this.postId,
    required this.replyId,
  });
  final AppController app;
  final String postId, replyId;
  @override
  Widget build(BuildContext context) => FutureBuilder<List<SanghaReply>>(
    future: _find(),
    builder: (context, snapshot) => AtmaText(
      snapshot.data?.firstOrNull?.body ??
          (snapshot.hasError ? 'Reply unavailable' : 'Loading…'),
      translate: snapshot.data == null,
    ),
  );
  Future<List<SanghaReply>> _find() async {
    final reply = await app.sangha.repository.getReply(postId, replyId);
    return reply == null ? [] : [reply];
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AtmaText(
          message,
          style: TextStyle(
            color: Theme.of(context).colorScheme.error,
            height: 1.5,
          ),
        ),
        if (onRetry != null)
          TextButton(onPressed: onRetry, child: const AtmaText('Try again')),
      ],
    ),
  );
}

class _SanghaAccessScaffold extends StatelessWidget {
  const _SanghaAccessScaffold({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.loading = false,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final Future<void> Function()? onAction;
  final bool loading;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const PageHeader(title: 'Sangha'),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(32, 32, 32, 120),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (loading)
                const SizedBox(
                  width: 32,
                  height: 32,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                )
              else
                Icon(icon, size: 46, color: AtmaColors.muted(context)),
              const SizedBox(height: 18),
              AtmaText(
                title,
                translate: false,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              if (message != null) ...[
                const SizedBox(height: 10),
                AtmaText(
                  message!,
                  translate: false,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AtmaColors.muted(context),
                    height: 1.55,
                  ),
                ),
              ],
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 22),
                AtmaFilledButton.icon(
                  key: ValueKey(
                    actionLabel == 'Retry'
                        ? 'sangha-retry-connection'
                        : 'sangha-sign-in',
                  ),
                  onPressed: onAction,
                  icon: Icon(
                    actionLabel == 'Retry'
                        ? Icons.refresh_rounded
                        : Icons.login_rounded,
                    size: 19,
                  ),
                  label: AtmaText(actionLabel!, translate: false),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _Empty extends StatelessWidget {
  const _Empty(this.title, this.message);
  final String title, message;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 8),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AtmaText(
          title,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        AtmaText(
          message,
          style: TextStyle(color: AtmaColors.muted(context), height: 1.6),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}

class _Missing extends StatelessWidget {
  const _Missing({required this.app});
  final AppController app;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: PageHeader(title: 'Sangha', onBack: app.back),
    body: const _Empty(
      'Circle unavailable',
      'Return to Sangha and choose a circle.',
    ),
  );
}
