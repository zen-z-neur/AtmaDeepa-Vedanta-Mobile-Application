import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:share_plus/share_plus.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../content_catalog.dart';
import '../sangha/circle_chat_widgets.dart';
import '../sangha/sangha_models.dart';
import '../sangha/circle_practice_view.dart';
import '../sangha/private_rooms.dart';
import '../widgets/atma_loading_indicator.dart';
import '../widgets/atma_skeletons.dart';
import '../widgets/practice_badges.dart';
import '../sangha/sangha_repository.dart';
import '../sangha/sangha_service.dart';
import '../sangha/sangha_widgets.dart';
import '../ui_components.dart';
import 'login_screen.dart';

String? _writingError(BuildContext context, String value, int maxCharacters) {
  final error = validateSanghaWriting(value, maxCharacters: maxCharacters);
  return error == null ? null : context.tr(error);
}

int _newestPost(SanghaPost a, SanghaPost b) {
  final order = b.createdAt.compareTo(a.createdAt);
  return order == 0 ? b.id.compareTo(a.id) : order;
}

IconData _circleIcon(String id) => switch (id) {
  'welcome' => Icons.waving_hand_outlined,
  'gita' => Icons.menu_book_outlined,
  'upanishads' => Icons.auto_stories_outlined,
  'questions' => Icons.question_answer_outlined,
  'sadhana' => Icons.spa_outlined,
  _ => Icons.light_mode_outlined,
};

String _date(BuildContext context, DateTime date) =>
    sanghaFormatShortDate(context, date);

String _time(BuildContext context, DateTime date) =>
    sanghaFormatTime(context, date);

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

class _SanghaScreenState extends State<SanghaScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  int _tabIndex = 0;
  String category = 'All';
  String query = '';
  final circleSearch = TextEditingController();
  bool searching = false;
  final Set<String> _joiningIds = {};
  AppController get app => widget.app;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this)
      ..addListener(_hubTabChanged);
    app.sangha.start();
    if (app.sangha.repository is FirestoreSanghaRepository) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(app.connectivity.checkConnection());
      });
    }
  }

  @override
  void dispose() {
    _tabController
      ..removeListener(_hubTabChanged)
      ..dispose();
    circleSearch.dispose();
    super.dispose();
  }

  void _hubTabChanged() {
    if (!mounted) return;
    final next = _tabController.index;
    if (next == _tabIndex) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _tabIndex = next;
      if (next != 1 && searching) {
        searching = false;
        query = '';
        circleSearch.clear();
      }
    });
  }

  Future<void> _retryConnection() async {
    final online = await app.connectivity.checkConnection();
    if (online) app.sangha.retry();
  }

  Future<void> _signIn() async {
    await Navigator.of(context).push(
      AtmaPageRoute<void>(
        builder: (_) =>
            LoginScreen(app: app, isPushed: true, preserveRoute: true),
      ),
    );
  }

  Future<void> _open(SanghaCircle circle) async {
    if (app.auth.isAuthenticated && app.sangha.ready && !app.isOffline) {
      app.go(Destination.sanghaCircle, id: circle.id);
      return;
    }
    if (await ensureSanghaMember(context, app)) {
      app.go(Destination.sanghaCircle, id: circle.id);
    }
  }

  Future<void> _openPrivateRoom(SanghaPrivateRoom room) async {
    if (!await ensureSanghaMember(context, app) || !mounted) return;
    await Navigator.of(context).push(
      AtmaPageRoute<void>(
        builder: (_) => PrivateCircleChatScreen(app: app, roomId: room.id),
      ),
    );
  }

  Future<void> _toggleJoin(SanghaCircle circle, bool join) async {
    if (_joiningIds.contains(circle.id)) return;
    if (!await ensureSanghaMember(context, app) || !mounted) return;
    setState(() => _joiningIds.add(circle.id));
    await _action(
      context,
      () => app.sangha.changeList('joined', circle.id, join),
    );
    if (mounted) setState(() => _joiningIds.remove(circle.id));
  }

  void _menu(String action) {
    switch (action) {
      case 'practice':
        Navigator.of(context).push(
          AtmaPageRoute<void>(builder: (_) => MilestoneCollection(app)),
        );
      case 'saved':
        ensureSanghaMember(context, app).then((ok) {
          if (ok && mounted) app.go(Destination.sanghaSaved);
        });
      case 'invite':
        showSanghaJoinCodeSheet(context, app);
      case 'blocked':
        _blockedSeekers(context, app);
      case 'guidelines':
        showSanghaGuidelines(context);
      case 'moderation':
        app.go(Destination.sanghaModeration);
    }
  }

  Widget _discussionsTab() => Padding(
    padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
    child: SanghaDiscussionFeed(
      app: app,
      onOpenDiscussion: (id) => app.go(Destination.sanghaThread, id: id),
    ),
  );

  Widget _circlesTab(
    List<SanghaCircle> matchingCircles,
    List<SanghaCircle> myDisplayCircles,
    List<SanghaPrivateRoom> myPrivateCircles,
    List<String> joinedIds,
  ) => ContentList(
    pageStorageKey: const PageStorageKey('sangha-circles-tab'),
    padding: const EdgeInsets.fromLTRB(18, 14, 18, 130),
    children: [
      Row(
        children: [
          Expanded(
            child: AtmaFilledButton.icon(
              key: const ValueKey('sangha-create-private-btn'),
              onPressed: () => showCreatePrivateCircleSheet(context, app),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const AtmaText('Create private'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              key: const ValueKey('sangha-join-code-btn'),
              onPressed: () => showSanghaJoinCodeSheet(context, app),
              icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
              label: const AtmaText('Join with code'),
            ),
          ),
        ],
      ),
      if (app.sangha.privateRoomsError != null) ...[
        const SizedBox(height: 12),
        _Notice(
          message: app.sangha.privateRoomsError!,
          onRetry: app.sangha.retry,
        ),
      ],
      if (myPrivateCircles.isNotEmpty || myDisplayCircles.isNotEmpty) ...[
        const SizedBox(height: 18),
        const AtmaText(
          'Your circles',
          style: TextStyle(fontSize: 18.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        for (final room in myPrivateCircles)
          _PrivateCircleTile(
            key: ValueKey('sangha-private-circle-${room.id}'),
            room: room,
            isAdmin: room.isAdmin(app.sangha.uid),
            onTap: () => _openPrivateRoom(room),
          ),
        for (final circle in myDisplayCircles)
          _MySanghaGroupTile(
            key: ValueKey('sangha-my-group-${circle.id}'),
            app: app,
            circle: circle,
            onTap: () => _open(circle),
          ),
      ],
      const SizedBox(height: 18),
      const AtmaText(
        'General circles',
        style: TextStyle(fontSize: 18.5, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 10),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final label in {
              'All',
              ...SanghaCircle.all.map((circle) => circle.category),
            })
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: AtmaText(label),
                  selected: category == label,
                  onSelected: (_) => setState(() => category = label),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      for (final circle in matchingCircles)
        _ExploreGroupTile(
          key: ValueKey('explore-tile-${circle.id}'),
          circle: circle,
          joined: joinedIds.contains(circle.id),
          joining: _joiningIds.contains(circle.id),
          onTap: () => _open(circle),
          onToggleJoin: () =>
              _toggleJoin(circle, !joinedIds.contains(circle.id)),
        ),
      if (matchingCircles.isEmpty && myPrivateCircles.isEmpty)
        const _Empty('No circles found', 'Try a different word.'),
    ],
  );

  Widget _friendsTab() => ContentList(
    pageStorageKey: const PageStorageKey('sangha-friends-tab'),
    padding: const EdgeInsets.fromLTRB(18, 14, 18, 130),
    children: [FriendsTabView(app: app)],
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([app, app.auth, app.connectivity, app.sangha]),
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
          message: !app.auth.isAuthenticated
              ? 'Offline & Guest Mode: Connect to the internet and sign in to join Sangha. Scripture reading works offline.'
              : 'Sangha requires an internet connection. You can continue reading scriptures offline.',
          actionLabel: 'Retry',
          onAction: _retryConnection,
        );
      }
      if (!app.auth.isAuthenticated) {
        return _SanghaAccessScaffold(
          key: const ValueKey('sangha-sign-in-state'),
          icon: Icons.groups_2_outlined,
          title: 'Join Sangha',
          message: 'Sign in to join and discuss.',
          actionLabel: 'Sign in',
          onAction: _signIn,
        );
      }
      if (!app.sangha.ready && app.sangha.loading) {
        return const _SanghaAccessScaffold(
          icon: Icons.groups_2_outlined,
          title: 'Opening Sangha…',
          loading: true,
        );
      }
      if (!app.sangha.ready && app.sangha.error == null) {
        return SanghaGuidelinesGateView(app: app);
      }

      final member = app.sangha.member;
      final joinedIds = member?.joined ?? const <String>[];
      final joinedCircles = SanghaCircle.all
          .where((circle) => joinedIds.contains(circle.id))
          .toList();
      final matchingCircles = SanghaCircle.all
          .where((circle) => category == 'All' || circle.category == category)
          .where(
            (circle) =>
                query.isEmpty ||
                '${context.tr(circle.title)} ${context.tr(circle.description)} ${circle.title}'
                    .toLowerCase()
                    .contains(query.toLowerCase()),
          )
          .toList();
      final myDisplayCircles = joinedCircles
          .where(
            (circle) =>
                query.isEmpty ||
                '${context.tr(circle.title)} ${context.tr(circle.description)} ${circle.title}'
                    .toLowerCase()
                    .contains(query.toLowerCase()),
          )
          .toList();
      final myPrivateCircles = app.sangha.privateCircles
          .where(
            (room) =>
                query.isEmpty ||
                '${room.name} ${room.description}'.toLowerCase().contains(
                  query.toLowerCase(),
                ),
          )
          .toList();

      return Scaffold(
        appBar: PageHeader(
          title: 'Sangha',
          actions: [
            if (_tabIndex == 1)
              IconButton(
                key: const ValueKey('sangha-circles-search-toggle'),
                tooltip: context.tr('Find a circle'),
                icon: Icon(
                  searching ? Icons.close_rounded : Icons.search_rounded,
                ),
                onPressed: () {
                  setState(() {
                    searching = !searching;
                    if (!searching) {
                      query = '';
                      circleSearch.clear();
                    }
                  });
                },
              ),
            IconButton(
              tooltip: context.tr('Replies for you'),
              icon: Badge(
                isLabelVisible: app.sangha.activity.any(
                  (activity) =>
                      !activity.seen && app.sangha.visible(activity.actorId),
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
                  ('practice', 'Streaks'),
                  ('saved', 'Saved discussions'),
                  ('invite', 'Join with code'),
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
        body: Column(
          children: [
            _SanghaTabBar(controller: _tabController),
            if (searching && _tabIndex == 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
                child: TextField(
                  key: const ValueKey('sangha-circle-search'),
                  controller: circleSearch,
                  autofocus: true,
                  onChanged: (value) => setState(() => query = value.trim()),
                  decoration: InputDecoration(
                    hintText: context.tr('Find a circle'),
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: context.tr('Clear search'),
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              circleSearch.clear();
                              setState(() => query = '');
                            },
                          ),
                  ),
                ),
              ),
            if (app.sangha.error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
                child: _Notice(
                  message: app.sangha.error!,
                  onRetry: app.sangha.retry,
                ),
              ),
            if (app.sangha.loading)
              const AtmaShimmerScope(
                child: AtmaSkeletonBlock(height: 3, radius: 0),
              ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _discussionsTab(),
                  _circlesTab(
                    matchingCircles,
                    myDisplayCircles,
                    myPrivateCircles,
                    joinedIds,
                  ),
                  _friendsTab(),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _SanghaTabBar extends StatelessWidget {
  const _SanghaTabBar({required this.controller});
  final TabController controller;

  @override
  Widget build(BuildContext context) => _SanghaSwipeTabBar(
    controller: controller,
    tabs: [
      Tab(
        key: const ValueKey('sangha-tab-discussions'),
        text: context.tr('Discussions'),
      ),
      Tab(
        key: const ValueKey('sangha-tab-circles'),
        text: context.tr('Circles'),
      ),
      Tab(
        key: const ValueKey('sangha-tab-friends'),
        text: context.tr('Friends'),
      ),
    ],
  );
}

class _SanghaSwipeTabBar extends StatelessWidget {
  const _SanghaSwipeTabBar({required this.controller, required this.tabs});
  final TabController controller;
  final List<Widget> tabs;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scaledLabelSize = MediaQuery.textScalerOf(context).scale(13.5);
      final needsScrolling = scaledLabelSize > 18 || constraints.maxWidth < 340;
      return Padding(
        padding: EdgeInsets.fromLTRB(needsScrolling ? 4 : 16, 4, 16, 0),
        child: TabBar(
          controller: controller,
          isScrollable: needsScrolling,
          tabAlignment: needsScrolling ? TabAlignment.start : TabAlignment.fill,
          labelPadding: needsScrolling
              ? const EdgeInsets.symmetric(horizontal: 18)
              : null,
          indicatorColor: AtmaColors.accent(context),
          indicatorWeight: 2.4,
          indicatorSize: TabBarIndicatorSize.label,
          dividerColor: Colors.transparent,
          labelColor: AtmaColors.accent(context),
          unselectedLabelColor: AtmaColors.muted(context),
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
          unselectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 13.5,
          ),
          tabs: tabs,
        ),
      );
    },
  );
}

class _PrivateCircleTile extends StatelessWidget {
  const _PrivateCircleTile({
    super.key,
    required this.room,
    required this.isAdmin,
    required this.onTap,
  });
  final SanghaPrivateRoom room;
  final bool isAdmin;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = AtmaColors.accent(context);
    final muted = AtmaColors.muted(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        dense: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.lock_outline_rounded,
                    size: 23,
                    color: accent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: AtmaText(
                              room.name,
                              translate: false,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.25,
                              ),
                            ),
                          ),
                          if (isAdmin) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: .14),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: AtmaText(
                                'Admin',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: accent,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      AtmaText(
                        room.description.isNotEmpty
                            ? room.description
                            : '${room.members.length} ${context.tr('members')}',
                        translate: false,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: muted,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(Icons.chevron_right_rounded, color: muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MySanghaGroupTile extends StatefulWidget {
  const _MySanghaGroupTile({
    super.key,
    required this.app,
    required this.circle,
    required this.onTap,
  });
  final AppController app;
  final SanghaCircle circle;
  final VoidCallback onTap;

  @override
  State<_MySanghaGroupTile> createState() => _MySanghaGroupTileState();
}

class _MySanghaGroupTileState extends State<_MySanghaGroupTile> {
  Stream<List<SanghaChatMessage>>? _stream;

  @override
  void initState() {
    super.initState();
    try {
      _stream = widget.app.sangha.repository.watchCircleMessages(
        widget.circle.id,
        limit: 1,
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final circle = widget.circle;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        dense: true,
        child: InkWell(
          key: ValueKey('sangha-my-tile-${circle.id}'),
          borderRadius: BorderRadius.circular(18),
          onTap: widget.onTap,
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: StreamBuilder<List<SanghaChatMessage>>(
              stream: _stream,
              builder: (context, snapshot) {
                final latest = (snapshot.data ?? const <SanghaChatMessage>[])
                    .where((m) => widget.app.sangha.visible(m.uid))
                    .lastOrNull;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AtmaColors.accent(context)
                                .withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            circle.icon,
                            size: 24,
                            color: AtmaColors.accent(context),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: AtmaText(
                                      circle.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.25,
                                      ),
                                    ),
                                  ),
                                  if (latest != null) ...[
                                    const SizedBox(width: 6),
                                    AtmaText(
                                      _date(context, latest.createdAt),
                                      translate: false,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: AtmaColors.muted(context),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 3),
                              AtmaText(
                                latest != null
                                    ? '${latest.nickname}: ${latest.body}'
                                    : circle.description,
                                translate: latest == null,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AtmaColors.muted(context),
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      alignment: WrapAlignment.end,
                      runSpacing: 8,
                      children: [
                        KeyedSubtree(
                          key: ValueKey('sangha-joined-${circle.id}'),
                          child: AtmaFilledButton.icon(
                            key: ValueKey('sangha-open-${circle.id}'),
                            onPressed: widget.onTap,
                            icon: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 14,
                            ),
                            label: const AtmaText('Open circle'),
                            style: FilledButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 6,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _ExploreGroupTile extends StatelessWidget {
  const _ExploreGroupTile({
    super.key,
    required this.circle,
    required this.joined,
    required this.joining,
    required this.onTap,
    required this.onToggleJoin,
  });
  final SanghaCircle circle;
  final bool joined;
  final bool joining;
  final VoidCallback onTap;
  final VoidCallback onToggleJoin;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        dense: true,
        child: InkWell(
          key: ValueKey('sangha-circle-${circle.id}'),
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AtmaColors.accent(context)
                            .withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        circle.icon,
                        size: 24,
                        color: AtmaColors.accent(context),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AtmaText(
                            circle.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.25,
                            ),
                          ),
                          const SizedBox(height: 3),
                          AtmaText(
                            circle.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AtmaColors.muted(context),
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  alignment: WrapAlignment.end,
                  runSpacing: 8,
                  children: [
                    if (joined)
                      OutlinedButton.icon(
                        onPressed: onTap,
                        icon: const Icon(Icons.arrow_forward_rounded, size: 14),
                        label: const AtmaText('Open circle'),
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      )
                    else
                      AtmaFilledButton.icon(
                        key: ValueKey('sangha-join-${circle.id}'),
                        onPressed: joining ? null : onToggleJoin,
                        icon: const Icon(Icons.add_rounded, size: 15),
                        label: AtmaText(joining ? 'Joining…' : 'Join circle'),
                        style: FilledButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Used by Reader verse discussions sheet and cross-group search on Explore.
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
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                    child: SanghaDiscussionFeed(
                      app: app,
                      verse: verse,
                      onOpenDiscussion: (id) {
                        Navigator.pop(sheet);
                        app.go(Destination.sanghaThread, id: id);
                      },
                    ),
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
  final _feedScroll = ScrollController();
  final seen = <String, SanghaPost>{};
  Stream<List<SanghaPost>>? stream;
  Timer? debounce;
  String query = '';
  String selectedTopic = '';
  String? owner, error;
  SanghaPost? cursor;
  bool more = false, busy = false;
  int generation = 0;
  AppController get app => widget.app;

  @override
  void initState() {
    super.initState();
    owner = app.sangha.uid;
    app.sangha.addListener(_sessionChanged);
    _feedScroll.addListener(_onFeedScroll);
    _connect();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) app.sangha.start();
    });
  }

  void _onFeedScroll() {
    if (!more || busy || cursor == null || !_feedScroll.hasClients) return;
    final pos = _feedScroll.position;
    if (pos.pixels >= pos.maxScrollExtent - 260) {
      _more();
    }
  }

  void _sessionChanged() {
    if (!mounted) return;
    if (owner != app.sangha.uid) {
      owner = app.sangha.uid;
      search.clear();
      query = '';
      selectedTopic = '';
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
    stream = null;
    try {
      stream = owner == null
          ? null
          : app.sangha.repository.watchDiscussions(
              verseId: widget.verse?.id ?? '',
              search: query,
              topicId: widget.verse == null ? selectedTopic : '',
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
        topicId: widget.verse == null ? selectedTopic : '',
      );
      if (!mounted || version != generation) return;
      setState(() {
        for (final post in page) {
          seen[post.id] = post;
        }
        if (page.isNotEmpty) cursor = page.last;
        more = page.length == 20;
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
    final topicId = verse != null
        ? (verse.scriptureId == 'gita'
              ? 'gita'
              : verse.scriptureId.contains('upanishad')
              ? 'upanishads'
              : 'questions')
        : (selectedTopic.isNotEmpty ? selectedTopic : 'questions');
    final topic = SanghaCircle.find(topicId) ?? SanghaCircle.all.first;
    await _composePost(
      context,
      app,
      topic,
      initialVerse: verse,
      onPublished: widget.onOpenDiscussion,
    );
  }

  @override
  void dispose() {
    ++generation;
    debounce?.cancel();
    _feedScroll.removeListener(_onFeedScroll);
    _feedScroll.dispose();
    app.sangha.removeListener(_sessionChanged);
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return CustomScrollView(
      controller: _feedScroll,
      physics: AtmaScrollPhysics.elastic,
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.verse != null) ...[
                AtmaFilledButton.icon(
                  key: const ValueKey('verse-start-discussion'),
                  onPressed: _start,
                  icon: const Icon(Icons.add_comment_outlined, size: 18),
                  label: const AtmaText('Start a discussion'),
                ),
                const SizedBox(height: 14),
              ],
              if (widget.verse == null && owner != null) ...[
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const AtmaText(
                      'Open forum',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    AtmaFilledButton.icon(
                      key: const ValueKey('sangha-compose'),
                      onPressed: _start,
                      icon: const Icon(Icons.edit_note_rounded, size: 18),
                      label: const AtmaText('New discussion'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const ValueKey('sangha-global-search'),
                  controller: search,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: context.tr('Search discussions'),
                    prefixIcon: const Icon(Icons.search_rounded),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    suffixIcon: ValueListenableBuilder<TextEditingValue>(
                      valueListenable: search,
                      builder: (context, value, _) => value.text.isEmpty
                          ? const SizedBox.shrink()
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
                  ),
                  onChanged: (value) {
                    debounce?.cancel();
                    debounce = Timer(const Duration(milliseconds: 300), () {
                      if (mounted) {
                        setState(() {
                          query = value.trim();
                          _connect();
                        });
                      }
                    });
                  },
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          key: const ValueKey('sangha-topic-all'),
                          label: const AtmaText('All topics'),
                          selected: selectedTopic.isEmpty,
                          onSelected: (_) => setState(() {
                            selectedTopic = '';
                            _connect();
                          }),
                        ),
                      ),
                      for (final circle in SanghaCircle.all)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            key: ValueKey('sangha-topic-${circle.id}'),
                            label: AtmaText(circle.title),
                            selected: selectedTopic == circle.id,
                            onSelected: (_) => setState(() {
                              selectedTopic = selectedTopic == circle.id
                                  ? ''
                                  : circle.id;
                              _connect();
                            }),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
        if (owner != null)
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
                if (p.removed || !app.sangha.visible(p.authorId)) {
                  return false;
                }
                if (widget.verse == null &&
                    selectedTopic.isNotEmpty &&
                    p.circleId != selectedTopic) {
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
              final prefix = <Widget>[
                if (issue != null)
                  _Notice(message: issue, onRetry: () => setState(_connect)),
                if (snapshot.connectionState == ConnectionState.waiting &&
                    candidates.isEmpty &&
                    issue == null)
                  const AtmaFeedCardSkeleton(
                    itemCount: 3,
                    padding: EdgeInsets.symmetric(vertical: 8),
                  ),
                if (snapshot.hasData && candidates.isEmpty && issue == null)
                  _Empty(
                    query.isEmpty
                        ? 'No messages yet'
                        : 'No matching discussions',
                    'Bring a question, a verse or a reflection. A thoughtful beginning is enough.',
                  ),
              ];
              final showFooter = more || busy;
              return SliverPadding(
                padding: const EdgeInsets.only(bottom: 110),
                sliver: SliverList.builder(
                  itemCount:
                      prefix.length + candidates.length + (showFooter ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index < prefix.length) return prefix[index];
                    final postIndex = index - prefix.length;
                    if (postIndex < candidates.length) {
                      final post = candidates[postIndex];
                      return _PostRow(
                        key: ValueKey('post-${post.id}'),
                        app: app,
                        post: post,
                        onOpen: widget.onOpenDiscussion,
                      );
                    }
                    if (busy) {
                      return const AtmaFeedCardSkeleton(
                        itemCount: 1,
                        padding: EdgeInsets.symmetric(vertical: 12),
                      );
                    }
                    return TextButton(
                      onPressed: _more,
                      child: const AtmaText('Explore older discussions'),
                    );
                  },
                ),
              );
            },
          ),
      ],
    );
  }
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

class _SanghaCircleScreenState extends State<SanghaCircleScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _roomTabController;
  final chatController = TextEditingController();
  final chatFocus = FocusNode();
  final searchController = TextEditingController();
  final scrollController = ScrollController();
  int roomTab = 0;
  int chatLimit = 40;
  SanghaChatMessage? quotedMessage;
  String chatDraftId = newSanghaDraftId();
  Passage? chatVerse;
  Stream<List<SanghaChatMessage>>? stream;
  String? owner, error, chatError;
  String query = '';
  bool searching = false, joining = false;
  int generation = 0;
  AppController get app => widget.app;
  SanghaCircle? get circle => SanghaCircle.find(widget.circleId);
  String get draftKey => 'circle-${widget.circleId}';

  void _rememberDraft() => app.sangha.rememberDraft(
    draftKey,
    SanghaDraft(
      id: chatDraftId,
      text: chatController.text,
      verseId: chatVerse?.id ?? '',
      quotedMessage: quotedMessage,
    ),
  );

  @override
  void initState() {
    super.initState();
    _roomTabController = TabController(length: 3, vsync: this)
      ..addListener(_roomTabChanged);
    app.sangha.start();
    owner = app.sangha.uid;
    final draft = app.sangha.draft(draftKey);
    if (draft != null) {
      chatController.text = draft.text;
      chatDraftId = draft.id;
      quotedMessage = draft.quotedMessage;
      chatVerse = app.catalog.findPassage(draft.verseId);
    }
    chatController.addListener(_rememberDraft);
    app.sangha.addListener(_sessionChanged);
    _connect();
  }

  void _roomTabChanged() {
    final index = _roomTabController.index;
    if (!mounted || roomTab == index) return;
    if (index != 0) FocusManager.instance.primaryFocus?.unfocus();
    setState(() => roomTab = index);
  }

  void _selectRoomTab(int index) {
    FocusManager.instance.primaryFocus?.unfocus();
    _roomTabController.animateTo(index);
  }

  void _sessionChanged() {
    if (!mounted || owner == app.sangha.uid) return;
    setState(() {
      owner = app.sangha.uid;
      quotedMessage = null;
      chatVerse = null;
      chatController.clear();
      searchController.clear();
      chatDraftId = newSanghaDraftId();
      chatLimit = 40;
      query = '';
      chatError = null;
      joining = false;
      _connect();
    });
  }

  void _connect() {
    ++generation;
    stream = null;
    error = null;
    if (owner == null) return;
    try {
      stream = app.sangha.repository.watchCircleMessages(
        widget.circleId,
        limit: chatLimit,
      );
    } catch (e) {
      error = SanghaService.message(e);
    }
  }

  @override
  void dispose() {
    ++generation;
    _roomTabController
      ..removeListener(_roomTabChanged)
      ..dispose();
    app.sangha.removeListener(_sessionChanged);
    chatController.removeListener(_rememberDraft);
    chatController.dispose();
    chatFocus.dispose();
    searchController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  Future<void> _join(bool value) async {
    if (joining || !await ensureSanghaMember(context, app) || !mounted) return;
    final version = generation;
    setState(() => joining = true);
    await _action(
      context,
      () => app.sangha.changeList('joined', widget.circleId, value),
    );
    if (mounted && version == generation) setState(() => joining = false);
  }

  Future<void> _leaveCircle() async {
    final leave = await showSanghaConfirmDialog(
      context,
      title: 'Leave chat?',
      message: 'You can join this circle again later from Circles.',
      confirmLabel: 'Leave chat',
      destructive: true,
    );
    if (leave && mounted) await _join(false);
  }

  Future<void> _pickChatVerse() async {
    final version = generation;
    final selected = await showSanghaVersePicker(context, app);
    if (mounted && version == generation && selected != null) {
      setState(() => chatVerse = selected);
      _rememberDraft();
    }
  }

  String get _chatKey => SanghaService.circleChatKey(widget.circleId);

  Future<void> _sendChatMessage() async {
    final raw = chatController.text.trim();
    if (raw.isEmpty && chatVerse == null) return;
    final message = raw.isEmpty
        ? context.tr('Sharing a verse with Sangha.')
        : raw;
    final validation = validateSanghaWriting(message, maxCharacters: 4000);
    if (validation != null) {
      setState(() => chatError = validation);
      return;
    }
    if (app.sangha.uid == null || !app.sangha.ready) {
      final ok = await ensureSanghaMember(context, app);
      if (!ok || !mounted || app.sangha.uid == null || !app.sangha.ready) {
        return;
      }
    }
    final quoteText = quotedMessage == null
        ? ''
        : '${quotedMessage!.nickname}: ${quotedMessage!.body}';
    final verseId = chatVerse?.id ?? '';
    final verseRef = chatVerse?.reference ?? '';
    final id = chatDraftId;

    chatController.clear();
    setState(() {
      chatVerse = null;
      quotedMessage = null;
      chatDraftId = newSanghaDraftId();
      chatError = null;
    });
    app.sangha.clearDraft(draftKey);
    app.sangha.sendCircleChatMessage(
      widget.circleId,
      body: message,
      quote: quoteText,
      verseId: verseId,
      verseReference: verseRef,
      draftId: id,
      onSuccess: app.dipti.recordSanghaDiscussionCreated,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !scrollController.hasClients) return;
      if (scrollController.offset > 0) {
        scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _deleteChatMessage(SanghaChatMessage msg) async {
    if (app.sangha.isLocalUnsentMessage(_chatKey, msg.id)) {
      app.sangha.removeOutboxMessage(_chatKey, msg.id);
      return;
    }
    final confirmed = await showSanghaConfirmDialog(
      context,
      title: 'Delete message',
      message: 'This removes the message for everyone in this chat.',
      confirmLabel: 'Delete message',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await app.sangha.repository.deleteCircleMessage(widget.circleId, msg.id);
      app.sangha.removeOutboxMessage(_chatKey, msg.id);
    } catch (e) {
      if (mounted) showMessage(context, SanghaService.message(e));
    }
  }

  Future<void> _info() => showGlassBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            AtmaText(
              circle!.title,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            AtmaText(circle!.description, style: const TextStyle(height: 1.6)),
            const SizedBox(height: 18),
            const AtmaText(
              'A place for shared inquiry, grounded in Vedanta. Community reflections are not scripture.',
              style: TextStyle(height: 1.6),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: () => showSanghaGuidelines(context),
              icon: const Icon(Icons.shield_outlined),
              label: const AtmaText('Community guidelines'),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _practiceTab(bool challenge) => ListenableBuilder(
    listenable: app.dipti,
    builder: (context, _) {
      final streak = app.dipti.streak;
      final today = streak.now;
      final monday = DateTime(
        today.year,
        today.month,
        today.day - today.weekday + 1,
      );
      final days = List.generate(
        7,
        (i) => DateTime(monday.year, monday.month, monday.day + i),
      );
      final dates = streak.dates;
      bool visited(DateTime d) => dates.contains(
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
      );
      final completed = days.where(visited).length;
      final loc = MaterialLocalizations.of(context);
      return ContentList(
        pageStorageKey: PageStorageKey('practice-$challenge'),
        children: [
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AtmaText(
                  challenge ? 'Seven days of practice' : 'Your study streak',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 10),
                AtmaText(
                  challenge
                      ? 'Return to AtmaDeepa each day this week. Bring one insight back to your circle.'
                      : 'Each day you open AtmaDeepa online counts toward your study streak.',
                ),
                const SizedBox(height: 16),
                if (challenge) ...[
                  LinearProgressIndicator(value: completed / 7),
                  const SizedBox(height: 8),
                  AtmaText(
                    '${loc.formatDecimal(completed)} / ${loc.formatDecimal(7)}',
                    translate: false,
                  ),
                ] else ...[
                  ListTile(
                    leading: const Icon(Icons.local_fire_department_outlined),
                    title: const AtmaText('Current streak'),
                    trailing: Text(loc.formatDecimal(streak.count)),
                  ),
                  ListTile(
                    leading: const Icon(Icons.emoji_events_outlined),
                    title: const AtmaText('Longest streak'),
                    trailing: Text(loc.formatDecimal(streak.best)),
                  ),
                ],
              ],
            ),
          ),
          if (!challenge) ...[
            ListTile(
              title: const AtmaText('Your milestones'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                AtmaPageRoute<void>(
                  builder: (_) => MilestoneCollection(app),
                ),
              ),
            ),
            if (owner != null &&
                app.sangha.member?.joined.contains(widget.circleId) == true)
              CirclePracticeView(
                app,
                widget.circleId,
                key: ValueKey('$owner/${widget.circleId}'),
              )
            else
              const AtmaText('Join this circle to see member streaks.'),
          ],
          if (challenge) ...[
            for (final d in days)
              ListTile(
                leading: Icon(
                  visited(d)
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: visited(d)
                      ? AtmaColors.accent(context)
                      : AtmaColors.muted(context),
                ),
                title: Text(loc.formatFullDate(d)),
                subtitle: AtmaText(
                  visited(d)
                      ? 'Completed'
                      : DateUtils.isSameDay(d, today)
                      ? 'Today'
                      : d.isAfter(today)
                      ? 'Upcoming'
                      : 'Missed',
                ),
              ),
            FilledButton.icon(
              onPressed: () {
                _selectRoomTab(0);
                if (chatController.text.trim().isEmpty) {
                  final intro = context.tr('My practice this week');
                  final progress =
                      '$intro · ${loc.formatDecimal(completed)} / ${loc.formatDecimal(7)}';
                  chatController.value = TextEditingValue(
                    text: progress,
                    selection: TextSelection.collapsed(offset: progress.length),
                  );
                }
                chatFocus.requestFocus();
              },
              icon: const Icon(Icons.chat_bubble_outline),
              label: const AtmaText('Share a check-in'),
            ),
            TextButton.icon(
              onPressed: () {
                _selectRoomTab(0);
                if (chatController.text.trim().isEmpty) {
                  final prompt = SanghaPrompt.at(DateTime.now())
                      .text(app.uiLanguage);
                  chatController.value = TextEditingValue(
                    text: prompt,
                    selection: TextSelection.collapsed(offset: prompt.length),
                  );
                }
                chatFocus.requestFocus();
              },
              icon: const Icon(Icons.self_improvement),
              label: const AtmaText('Contemplation'),
            ),
          ],
        ],
      );
    },
  );

  Widget _chatView(
    AsyncSnapshot<List<SanghaChatMessage>> snapshot,
    List<SanghaChatMessage> allMessages,
    List<SanghaChatMessage> visible,
    String? issue,
    bool joined,
  ) {
    final canLoadMore =
        !searching && allMessages.length >= chatLimit && chatLimit < 50;
    return ColoredBox(
      color: sanghaChatCanvas(context),
      child: Column(
        children: [
          Expanded(
            child: Builder(
              builder: (context) {
                final reversed = !searching && visible.isNotEmpty;
                final topItems = <Widget>[
                  Center(
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 320),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: sanghaIncomingBubble(context)
                            .withValues(alpha: .82),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: AtmaText(
                        circle!.description,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AtmaColors.muted(context),
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (!joined && owner != null) ...[
                    Center(
                      child: FilledButton.tonalIcon(
                        key: const ValueKey('sangha-join-circle-button'),
                        onPressed: joining ? null : () => _join(true),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: AtmaText(joining ? 'Joining…' : 'Join circle'),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (widget.circleId == 'contemplation') ...[
                    GlassCard(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AtmaText(
                              'This week’s contemplation',
                              style: TextStyle(
                                color: AtmaColors.accent(context),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            AtmaText(
                              SanghaPrompt.at(DateTime.now())
                                  .text(app.uiLanguage),
                              translate: false,
                              style: const TextStyle(fontSize: 18, height: 1.5),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],
                  if (searching) ...[
                    TextField(
                      key: const ValueKey('sangha-room-search'),
                      controller: searchController,
                      autofocus: true,
                      onChanged: (value) =>
                          setState(() => query = value.trim()),
                      decoration: InputDecoration(
                        hintText: context.tr('Search…'),
                        prefixIcon: const Icon(Icons.search_rounded),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (issue != null)
                    _Notice(message: issue, onRetry: () => setState(_connect)),
                  if (stream != null &&
                      snapshot.connectionState == ConnectionState.waiting &&
                      visible.isEmpty)
                    const AtmaFeedCardSkeleton(
                      itemCount: 3,
                      padding: EdgeInsets.symmetric(vertical: 8),
                    ),
                  if (snapshot.hasData && visible.isEmpty && issue == null)
                    _Empty(
                      query.isEmpty
                          ? 'No messages yet'
                          : 'No matching discussions',
                      query.isEmpty
                          ? 'Start the conversation below.'
                          : 'Try a different word.',
                    ),
                  if (stream != null &&
                      snapshot.connectionState == ConnectionState.waiting &&
                      visible.isNotEmpty)
                    const AtmaFeedCardSkeleton(
                      itemCount: 1,
                      padding: EdgeInsets.symmetric(vertical: 8),
                    )
                  else if (canLoadMore)
                    Center(
                      child: TextButton(
                        onPressed: () => setState(() {
                          chatLimit = 50;
                          _connect();
                        }),
                        child: const AtmaText('Earlier messages'),
                      ),
                    ),
                ];

                Widget buildMessageEntry(int i) {
                  final msg = visible[i];
                  final showDate =
                      i == 0 ||
                      !DateUtils.isSameDay(
                        msg.createdAt.toLocal(),
                        visible[i - 1].createdAt.toLocal(),
                      );
                  final mine = owner != null && msg.uid == owner;
                  final canDelete = mine || app.sangha.moderator;
                  final canModerateMessage =
                      !mine && !msg.isSending && !msg.isFailed;
                  final bubble = SanghaChatBubble(
                    key: ValueKey('circle-chat-${msg.id}'),
                    app: app,
                    message: msg,
                    canDelete: canDelete,
                    onReply: () {
                      setState(() => quotedMessage = msg);
                      chatFocus.requestFocus();
                      _rememberDraft();
                    },
                    onDelete: canDelete ? () => _deleteChatMessage(msg) : null,
                    onReport: canModerateMessage
                        ? () => showSanghaReportSheet(
                            context,
                            app,
                            authorId: msg.uid,
                            circleId: widget.circleId,
                            messageId: msg.id,
                            messagePreview: msg.body,
                          )
                        : null,
                    onBlock: canModerateMessage
                        ? () => confirmAndBlockSanghaSeeker(
                            context,
                            app,
                            targetUid: msg.uid,
                            displayName: msg.nickname,
                          )
                        : null,
                    onRetry: msg.isFailed
                        ? () => app.sangha.retryChatMessage(_chatKey, msg.id)
                        : null,
                  );
                  if (!showDate) return bubble;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SanghaChatDatePill(date: msg.createdAt),
                      bubble,
                    ],
                  );
                }

                return Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 780),
                    child: ListView.builder(
                      key: PageStorageKey(
                        'sangha-circle-${widget.circleId}-$owner',
                      ),
                      reverse: reversed,
                      controller: scrollController,
                      physics: AtmaScrollPhysics.elastic,
                      scrollCacheExtent: const ScrollCacheExtent.pixels(250),
                      padding: const EdgeInsets.fromLTRB(10, 12, 10, 16),
                      itemCount: visible.length + topItems.length,
                      itemBuilder: (context, index) {
                        if (reversed) {
                          if (index < visible.length) {
                            return buildMessageEntry(
                              visible.length - 1 - index,
                            );
                          }
                          final topIdx =
                              topItems.length - 1 - (index - visible.length);
                          return topItems[topIdx];
                        }
                        if (index < topItems.length) return topItems[index];
                        return buildMessageEntry(index - topItems.length);
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (circle == null) return _Missing(app: app);
    return ListenableBuilder(
      listenable: app.sangha,
      builder: (context, _) {
        if (app.auth.isAuthenticated &&
            !app.sangha.loading &&
            !app.sangha.ready &&
            app.sangha.error == null) {
          return SanghaGuidelinesGateView(app: app, onBack: app.back);
        }
        final joined =
            app.sangha.member?.joined.contains(widget.circleId) == true;
        return Scaffold(
          appBar: PageHeader(
            title: circle!.title,
            onBack: app.back,
            logo: false,
            actions: [
              IconButton(
                tooltip: context.tr('Search…'),
                icon: Icon(
                  searching ? Icons.close_rounded : Icons.search_rounded,
                ),
                onPressed: () {
                  _selectRoomTab(0);
                  setState(() {
                    searching = !searching;
                    query = '';
                    searchController.clear();
                  });
                },
              ),
              PopupMenuButton<String>(
                tooltip: context.tr('Circle options'),
                onSelected: (value) {
                  if (value == 'info') {
                    _info();
                  } else if (value == 'invite') {
                    _showInvite(context, circle!);
                  } else if (value == 'leave') {
                    _leaveCircle();
                  } else if (value == 'guidelines') {
                    showSanghaGuidelines(context);
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'info',
                    child: AtmaText('About this circle'),
                  ),
                  const PopupMenuItem(
                    value: 'invite',
                    child: AtmaText('Invite a seeker'),
                  ),
                  const PopupMenuItem(
                    value: 'guidelines',
                    child: AtmaText('Community guidelines'),
                  ),
                  if (joined)
                    PopupMenuItem(
                      value: 'leave',
                      child: Text(
                        context.tr('Leave chat'),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          resizeToAvoidBottomInset: true,
          body: Column(
            children: [
              _SanghaSwipeTabBar(
                controller: _roomTabController,
                tabs: [
                  Tab(
                    key: const ValueKey('sangha-room-tab-chat'),
                    text: context.tr('Chat'),
                  ),
                  Tab(
                    key: const ValueKey('sangha-room-tab-streaks'),
                    text: context.tr('Streaks'),
                  ),
                  Tab(
                    key: const ValueKey('sangha-room-tab-challenge'),
                    text: context.tr('Challenge'),
                  ),
                ],
              ),
              Expanded(
                child: StreamBuilder<List<SanghaChatMessage>>(
                  key: ValueKey('circle-$generation'),
                  stream: stream,
                  builder: (context, snapshot) {
                    final allMessages = app.sangha.mergeChatMessages(
                      _chatKey,
                      snapshot.data ?? const <SanghaChatMessage>[],
                    );
                    final visible = allMessages
                        .where(
                          (msg) =>
                              app.sangha.visible(msg.uid) &&
                              (query.isEmpty ||
                                  '${msg.body} ${msg.nickname} ${msg.verseReference}'
                                      .toLowerCase()
                                      .contains(query.toLowerCase())),
                        )
                        .toList();
                    final issue =
                        error ??
                        (snapshot.hasError
                            ? SanghaService.message(snapshot.error!)
                            : null);
                    return TabBarView(
                      controller: _roomTabController,
                      children: [
                        _chatView(
                          snapshot,
                          allMessages,
                          visible,
                          issue,
                          joined,
                        ),
                        _practiceTab(false),
                        _practiceTab(true),
                      ],
                    );
                  },
                ),
              ),
              if (owner != null && roomTab == 0)
                SanghaChatComposerBar(
                  controller: chatController,
                  focusNode: chatFocus,
                  verse: chatVerse,
                  quotedSender: quotedMessage?.nickname ?? '',
                  quotedBody: quotedMessage?.body ?? '',
                  onClearQuote: () {
                    setState(() => quotedMessage = null);
                    _rememberDraft();
                  },
                  sending: false,
                  error: chatError,
                  onPickVerse: _pickChatVerse,
                  onClearVerse: () {
                    setState(() => chatVerse = null);
                    _rememberDraft();
                  },
                  onCheckIn: () => _selectRoomTab(2),
                  onSend: _sendChatMessage,
                ),
            ],
          ),
        );
      },
    );
  }
}

class _PostRow extends StatelessWidget {
  const _PostRow({
    super.key,
    required this.app,
    required this.post,
    this.onOpen,
  });
  final AppController app;
  final SanghaPost post;
  final ValueChanged<String>? onOpen;

  void _open() => onOpen != null
      ? onOpen!(post.id)
      : app.go(Destination.sanghaThread, id: post.id);

  @override
  Widget build(BuildContext context) {
    final accent = AtmaColors.accent(context);
    final secondary = AtmaColors.muted(context);
    final single = isSameSanghaTitleAndBody(post.title, post.body);
    final saved = app.sangha.member?.saved.contains(post.id) == true;
    final topic = SanghaCircle.find(post.circleId);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        dense: true,
        elevation: 0,
        child: InkWell(
          key: ValueKey('open-replies-${post.id}'),
          onTap: _open,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (topic != null || post.pinned || post.locked || saved) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 10,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (topic != null)
                              Text.rich(
                                TextSpan(
                                  children: [
                                    WidgetSpan(
                                      alignment: PlaceholderAlignment.middle,
                                      child: Padding(
                                        padding: const EdgeInsets.only(right: 5),
                                        child: Icon(
                                          _circleIcon(topic.id),
                                          size: 13,
                                          color: accent,
                                        ),
                                      ),
                                    ),
                                    TextSpan(
                                      text: context.tr(topic.title),
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: accent,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (post.pinned)
                              const _PostStatus(
                                Icons.push_pin_outlined,
                                'Pinned',
                              ),
                            if (post.locked)
                              const _PostStatus(
                                Icons.lock_outline_rounded,
                                'Closed',
                              ),
                          ],
                        ),
                      ),
                      if (saved)
                        Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: Icon(
                            Icons.bookmark_rounded,
                            size: 15,
                            color: accent,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
                AtmaText(
                  single
                      ? (post.body.isEmpty ? post.title : post.body)
                      : post.title,
                  translate: false,
                  maxLines: single ? 3 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15.5,
                    height: 1.4,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (!single && post.body.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  AtmaText(
                    post.body,
                    translate: false,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: secondary,
                    ),
                  ),
                ],
                if (post.verseId.isNotEmpty) ...[
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      Icon(
                        Icons.menu_book_outlined,
                        size: 15,
                        color: accent,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: AtmaText(
                          post.verseReference.isEmpty
                              ? post.verseId
                              : post.verseReference,
                          translate: false,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SanghaAuthor(
                            app: app,
                            uid: post.authorId,
                            fallback: post.nickname,
                          ),
                          const SizedBox(height: 2),
                          Padding(
                            padding: const EdgeInsets.only(left: 40),
                            child: Wrap(
                              spacing: 4,
                              runSpacing: 2,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                AtmaText(
                                  _date(context, post.createdAt),
                                  translate: false,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: secondary,
                                  ),
                                ),
                                if (post.edited) ...[
                                  AtmaText(
                                    '·',
                                    translate: false,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: secondary,
                                    ),
                                  ),
                                  AtmaText(
                                    'Edited',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: secondary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: secondary,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PostStatus extends StatelessWidget {
  const _PostStatus(this.icon, this.label);
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) {
    final muted = AtmaColors.muted(context);
    return Text.rich(
      TextSpan(
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Icon(icon, size: 14, color: muted),
            ),
          ),
          TextSpan(
            text: context.tr(label),
            style: TextStyle(fontSize: 12, color: muted),
          ),
        ],
      ),
    );
  }
}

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
  Stream<SanghaPost?>? postStream;
  Stream<List<SanghaReply>>? replyStream;
  final older = <SanghaReply>[];
  final seenReplies = <String, SanghaReply>{};
  final replyController = TextEditingController();
  final replyFocus = FocusNode();
  final selectedMentions = <String, SanghaMention>{};
  late String replyDraftId = newSanghaDraftId();
  SanghaReply? replyTo;
  SanghaReply? replyCursor;

  bool hasMore = true, loadingMore = false, sendingReply = false;
  String? error, owner, replyError;
  int generation = 0;
  String get draftKey => 'thread-${widget.postId}';

  void _rememberDraft() => app.sangha.rememberDraft(
    draftKey,
    SanghaDraft(
      id: replyDraftId,
      text: replyController.text,
      replyTo: replyTo,
      mentions: selectedMentions.values.toList(),
    ),
  );

  void _sessionChanged() {
    if (!mounted || owner == app.sangha.uid) return;
    setState(() {
      owner = app.sangha.uid;
      replyTo = null;
      selectedMentions.clear();
      replyController.clear();
      replyDraftId = newSanghaDraftId();
      older.clear();
      seenReplies.clear();

      replyCursor = null;
      hasMore = true;
      loadingMore = false;
      sendingReply = false;
      replyError = null;
      _connect();
    });
  }

  AppController get app => widget.app;

  @override
  void initState() {
    super.initState();
    app.sangha.start();
    owner = app.sangha.uid;
    final draft = app.sangha.draft(draftKey);
    if (draft != null) {
      replyDraftId = draft.id;
      replyController.text = draft.text;
      replyTo = draft.replyTo;
      selectedMentions.addEntries(
        draft.mentions.map((m) => MapEntry(m.uid, m)),
      );
    }
    replyController.addListener(_rememberDraft);
    app.sangha.addListener(_sessionChanged);
    _connect();
  }

  @override
  void dispose() {
    ++generation;
    app.sangha.removeListener(_sessionChanged);
    replyController.removeListener(_rememberDraft);
    replyController.dispose();
    replyFocus.dispose();
    super.dispose();
  }

  void _connect() {
    ++generation;
    postStream = null;
    replyStream = null;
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

  List<SanghaMention> _participants(SanghaPost post) => {
    post.authorId: SanghaMention(post.authorId, post.nickname),
    for (final r in [...older, ...seenReplies.values])
      if (!r.removed && app.sangha.visible(r.authorId))
        r.authorId: SanghaMention(r.authorId, r.nickname, replyId: r.id),
  }.values.where((m) => m.uid != app.sangha.uid).toList();

  RegExpMatch? get _mentionQuery {
    final selection = replyController.selection;
    final text = replyController.text;
    final offset = selection.isValid && selection.isCollapsed
        ? selection.extentOffset
        : text.length;
    return RegExp(r'(?:^|\s)@([^\s@]*)$').firstMatch(text.substring(0, offset));
  }

  void _insertMention(SanghaMention person) {
    final match = _mentionQuery;
    if (match == null) return;
    final selection = replyController.selection;
    final end = selection.isValid && selection.isCollapsed
        ? selection.extentOffset
        : replyController.text.length;
    final start = replyController.text.lastIndexOf('@', end - 1);
    if (start < 0) return;
    final replacement = '@${person.nickname} ';
    final value = replyController.text.replaceRange(start, end, replacement);
    if (value.length > 2000) return;
    setState(() {
      selectedMentions[person.uid] = person;
      replyController.value = TextEditingValue(
        text: value,
        selection: TextSelection.collapsed(offset: start + replacement.length),
      );
    });
  }

  Future<void> _replyToPost() async {
    if (!await ensureSanghaMember(context, app) || !mounted) return;
    dismissMessage();
    setState(() => replyTo = null);
    _rememberDraft();
    replyFocus.requestFocus();
  }

  void _sharePost(SanghaPost post) {
    final buffer = StringBuffer(post.title.trim());
    if (post.verseReference.isNotEmpty) {
      buffer.write('\n(${post.verseReference})');
    }
    if (!isSameSanghaTitleAndBody(post.title, post.body) &&
        post.body.trim().isNotEmpty) {
      buffer.write('\n\n${post.body.trim()}');
    }
    SharePlus.instance.share(
      ShareParams(
        text: buffer.toString(),
        subject: post.title.trim(),
      ),
    );
  }

  Future<void> _respond(SanghaPost post, SanghaReply target) async {
    if (!await ensureSanghaMember(context, app) || !mounted) return;
    dismissMessage();
    setState(() => replyTo = target);
    _rememberDraft();
    replyFocus.requestFocus();
  }

  Future<void> _sendInlineReply(SanghaPost post) async {
    if (sendingReply || post.locked || post.removed) return;
    final text = replyController.text.trim();
    final validation = validateSanghaWriting(text, maxCharacters: 2000);
    if (validation != null) {
      setState(() => replyError = validation);
      return;
    }
    final version = generation;
    final session = owner;
    final currentDraftId = replyDraftId;
    final target = replyTo;
    final mentions = selectedMentions.values
        .where((m) => text.contains('@${m.nickname}'))
        .toList();
    setState(() {
      sendingReply = true;
      replyError = null;
    });
    try {
      if (!await ensureSanghaMember(context, app) ||
          !mounted ||
          version != generation ||
          session == null) {
        return;
      }
      if (!mounted || version != generation) return;
      await app.sangha.repository.reply(
        session,
        post.id,
        app.sangha.member!.nickname,
        text,
        draftId: currentDraftId,
        replyTo: target,
        mentions: mentions,
      );
      if (!mounted || version != generation) return;
      app.dipti.recordSanghaReplyCreated();
      // The write is confirmed. A subsequent read failure must not turn it into
      // a failed submission or leave an already-published draft in the composer.
      setState(() {
        replyTo = null;
        selectedMentions.clear();
        replyController.clear();
        replyDraftId = newSanghaDraftId();
      });
      app.sangha.clearDraft(draftKey);
      FocusManager.instance.primaryFocus?.unfocus();
      try {
        final confirmed = await app.sangha.repository.getReply(
          post.id,
          currentDraftId,
        );
        if (mounted && version == generation && confirmed != null) {
          setState(() {
            seenReplies[currentDraftId] = confirmed;
          });
        }
      } catch (_) {
        // The live reply stream will supply the confirmed reply when available.
      }
    } catch (e) {
      if (mounted && version == generation) {
        setState(() => replyError = SanghaService.message(e));
      }
    } finally {
      if (mounted && version == generation) {
        setState(() => sendingReply = false);
      }
    }
  }

  Future<void> _more(SanghaReply last) async {
    if (loadingMore) return;
    final version = generation;
    setState(() => loadingMore = true);
    try {
      final page = await app.sangha.repository.moreReplies(widget.postId, last);
      if (mounted && version == generation) {
        setState(() {
          older.addAll(page);
          if (page.isNotEmpty) replyCursor = page.last;
          hasMore = page.length == 30;
        });
      }
    } catch (e) {
      if (mounted && version == generation) {
        showMessage(context, SanghaService.message(e));
      }
    } finally {
      if (mounted && version == generation) setState(() => loadingMore = false);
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
          SanghaCircle.find(post.circleId) ?? SanghaCircle.all.first,
          existing: post,
        );
      }
    } else if (value == 'delete' || value == 'hide') {
      final confirmed = await _confirm(
        context,
        value == 'hide'
            ? 'Remove this contribution?'
            : 'Delete this contribution?',
        'Its text will be removed. Replies remain visible for context.',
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
    builder: (context, _) {
      if (app.auth.isAuthenticated &&
          !app.sangha.loading &&
          !app.sangha.ready &&
          app.sangha.error == null) {
        return SanghaGuidelinesGateView(app: app, onBack: app.back);
      }
      return StreamBuilder<SanghaPost?>(
        key: ValueKey('thread-$owner-$generation'),
        stream: postStream,
        builder: (context, snapshot) {
          final post = snapshot.data;
          final issue =
              error ??
              (snapshot.hasError
                  ? SanghaService.message(snapshot.error!)
                  : null);
          final saved =
              app.sangha.member?.saved.contains(widget.postId) == true;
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
                  onPressed: () async {
                    if (!await ensureSanghaMember(context, app) ||
                        !context.mounted) {
                      return;
                    }
                    await _action(
                      context,
                      () => app.sangha.changeList('saved', post.id, !saved),
                    );
                  },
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
                  top: false,
                  child: post.locked
                      ? const Padding(
                          padding: EdgeInsets.fromLTRB(20, 8, 20, 12),
                          child: AtmaText(
                            'This discussion is closed. You can still read and reflect.',
                            textAlign: TextAlign.center,
                          ),
                        )
                      : Container(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                          decoration: BoxDecoration(
                            color: AtmaColors.headerMass(context),
                            border: Border(
                              top: BorderSide(
                                color: Theme.of(context).dividerColor
                                    .withValues(alpha: 0.22),
                              ),
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (replyError != null)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Semantics(
                                    liveRegion: true,
                                    child: AtmaText(
                                      replyError!,
                                      style: TextStyle(
                                        fontSize: 12,
                                        height: 1.5,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .error,
                                      ),
                                    ),
                                  ),
                                ),
                              if (replyTo != null)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.reply_rounded,
                                        size: 15,
                                        color: AtmaColors.accent(context),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: AtmaText(
                                          '@${replyTo!.nickname}: ${replyTo!.body}',
                                          translate: false,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AtmaColors.accent(context),
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: context.tr('Cancel reply'),
                                        visualDensity: VisualDensity.compact,
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(
                                          minWidth: 48,
                                          minHeight: 48,
                                        ),
                                        onPressed: sendingReply
                                            ? null
                                            : () => setState(() {
                                                replyTo = null;
                                                _rememberDraft();
                                              }),
                                        icon: const Icon(
                                          Icons.close_rounded,
                                          size: 16,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              if (_mentionQuery != null)
                                Builder(
                                  builder: (context) {
                                    final needle = _mentionQuery!
                                        .group(1)!
                                        .toLowerCase();
                                    final people = _participants(post)
                                        .where(
                                          (m) =>
                                              m.nickname
                                                  .toLowerCase()
                                                  .startsWith(needle) &&
                                              (!selectedMentions.containsKey(
                                                    m.uid,
                                                  ) ||
                                                  replyController.text.contains(
                                                    '@${m.nickname}',
                                                  )) &&
                                              (selectedMentions.length < 3 ||
                                                  selectedMentions.containsKey(
                                                    m.uid,
                                                  )),
                                        )
                                        .take(4)
                                        .toList();
                                    return Material(
                                      type: MaterialType.transparency,
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          for (final person in people)
                                            ListTile(
                                              key: ValueKey(
                                                'mention-${person.uid}',
                                              ),
                                              dense: true,
                                              contentPadding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                  ),
                                              leading: const Icon(
                                                Icons.alternate_email_rounded,
                                                size: 18,
                                              ),
                                              title: AtmaText(
                                                person.nickname,
                                                translate: false,
                                              ),
                                              onTap: () =>
                                                  _insertMention(person),
                                            ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Expanded(
                                    child: TextField(
                                      key: const ValueKey('sangha-reply-input'),
                                      controller: replyController,
                                      focusNode: replyFocus,
                                      enabled: !sendingReply,
                                      minLines: 1,
                                      maxLines: 4,
                                      maxLength: 2000,
                                      textCapitalization:
                                          TextCapitalization.sentences,
                                      onChanged: (_) => setState(() {
                                        selectedMentions.removeWhere(
                                          (_, m) => !replyController.text
                                              .contains('@${m.nickname}'),
                                        );
                                      }),
                                      decoration: InputDecoration(
                                        hintText: context.tr('Reply…'),
                                        counterText: '',
                                        isDense: true,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 10,
                                            ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            22,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: AtmaColors.actionFill(context),
                                    ),
                                    child: IconButton(
                                      key: const ValueKey('sangha-reply'),
                                      tooltip: context.tr('Share reply'),
                                      onPressed:
                                          sendingReply ||
                                              replyController.text
                                                  .trim()
                                                  .isEmpty
                                          ? null
                                          : () => _sendInlineReply(post),
                                      icon: sendingReply
                                          ? const SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: AtmaColors.onAction,
                                              ),
                                            )
                                          : const Icon(
                                              Icons.send_rounded,
                                              size: 19,
                                              color: AtmaColors.onAction,
                                            ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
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
              ? const SingleChildScrollView(
                  child: AtmaFeedCardSkeleton(itemCount: 2),
                )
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
                    final replies = sanghaThreadOrder({
                      for (final r in older) r.id: r,
                      ...seenReplies,
                    }.values.toList());
                    final singleMessage = isSameSanghaTitleAndBody(
                      post.title,
                      post.body,
                    );
                    final topic =
                        SanghaCircle.find(post.circleId) ??
                        SanghaCircle.all.first;
                    final accent = AtmaColors.accent(context);
                    final secondary = AtmaColors.muted(context);
                    return ContentList(
                      padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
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
                            child: Padding(
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 10,
                                    runSpacing: 6,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text.rich(
                                        TextSpan(
                                          children: [
                                            WidgetSpan(
                                              alignment:
                                                  PlaceholderAlignment.middle,
                                              child: Padding(
                                                padding: const EdgeInsets.only(
                                                  right: 5,
                                                ),
                                                child: Icon(
                                                  _circleIcon(topic.id),
                                                  size: 14,
                                                  color: accent,
                                                ),
                                              ),
                                            ),
                                            TextSpan(
                                              text: context.tr(topic.title),
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: accent,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (post.kind.isNotEmpty)
                                        AtmaText(
                                          post.kind == 'reflection'
                                              ? 'Reflection'
                                              : 'Question',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: secondary,
                                          ),
                                        ),
                                      if (post.pinned)
                                        const _PostStatus(
                                          Icons.push_pin_outlined,
                                          'Pinned',
                                        ),
                                      if (post.locked)
                                        const _PostStatus(
                                          Icons.lock_outline_rounded,
                                          'Closed',
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  SanghaAuthor(
                                    app: app,
                                    uid: post.authorId,
                                    fallback: post.nickname,
                                  ),
                                  const SizedBox(height: 4),
                                  Wrap(
                                    spacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      AtmaText(
                                        '${_date(context, post.createdAt)} · ${_time(context, post.createdAt)}',
                                        translate: false,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: secondary,
                                        ),
                                      ),
                                      if (post.edited) ...[
                                        AtmaText(
                                          '·',
                                          translate: false,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: secondary,
                                          ),
                                        ),
                                        AtmaText(
                                          'Edited',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: secondary,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  if (singleMessage)
                                    SelectableText(
                                      post.body.trim().isNotEmpty
                                          ? post.body
                                          : post.title,
                                      scrollPhysics:
                                          const NeverScrollableScrollPhysics(),
                                      style: AtmaType.forText(
                                        post.body,
                                        const TextStyle(
                                          height: 1.6,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    )
                                  else ...[
                                    SelectableText(
                                      post.title,
                                      scrollPhysics:
                                          const NeverScrollableScrollPhysics(),
                                      style: AtmaType.forText(
                                        post.title,
                                        Theme.of(context).textTheme.titleLarge
                                            ?.copyWith(
                                              height: 1.32,
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    SelectableText(
                                      post.body,
                                      scrollPhysics:
                                          const NeverScrollableScrollPhysics(),
                                      style: AtmaType.forText(
                                        post.body,
                                        const TextStyle(
                                          height: 1.6,
                                          fontSize: 15.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                  if (post.verseId.isNotEmpty) ...[
                                    const SizedBox(height: 14),
                                    _VerseLink(app: app, post: post),
                                  ],
                                  const SizedBox(height: 12),
                                  const Divider(height: 1, thickness: 0.6),
                                  const SizedBox(height: 4),
                                  LayoutBuilder(
                                    builder: (context, constraints) => Wrap(
                                      spacing: 4,
                                      runSpacing: 2,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        if (app.sangha.uid != null)
                                          ConstrainedBox(
                                            constraints: BoxConstraints(
                                              maxWidth: constraints.maxWidth,
                                            ),
                                            child: _Gratitude(
                                              app: app,
                                              postId: post.id,
                                            ),
                                          ),
                                        if (!post.locked && !post.removed)
                                          ConstrainedBox(
                                            constraints: BoxConstraints(
                                              maxWidth: constraints.maxWidth,
                                            ),
                                            child: TextButton(
                                              key: const ValueKey(
                                                'sangha-thread-reply-action',
                                              ),
                                              style: TextButton.styleFrom(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 6,
                                                    ),
                                              ),
                                              onPressed: _replyToPost,
                                              child: const Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons.reply_rounded,
                                                    size: 17,
                                                  ),
                                                  SizedBox(width: 6),
                                                  Flexible(
                                                    child: AtmaText('Reply'),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        IconButton(
                                          key: const ValueKey(
                                            'sangha-thread-share',
                                          ),
                                          tooltip: context.tr(
                                            'Share discussion',
                                          ),
                                          icon: const Icon(
                                            Icons.share_outlined,
                                            size: 19,
                                          ),
                                          onPressed: () => _sharePost(post),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        const SizedBox(height: 18),
                        Row(
                          key: const ValueKey('sangha-conversation-header'),
                          children: [
                            const AtmaText(
                              'Replies',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (replies.isNotEmpty)
                              AtmaText(
                                '(${replies.where((r) => !r.removed && app.sangha.visible(r.authorId)).length})',
                                translate: false,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AtmaColors.muted(context),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (repliesSnapshot.hasError)
                          _Notice(
                            message: SanghaService.message(
                              repliesSnapshot.error!,
                            ),
                            onRetry: () => setState(_connect),
                          ),
                        if (repliesSnapshot.connectionState ==
                                ConnectionState.waiting &&
                            replies.isEmpty)
                          const AtmaListSkeleton(
                            itemCount: 3,
                            padding: EdgeInsets.symmetric(vertical: 8),
                          ),
                        if (repliesSnapshot.hasData &&
                            replies.isEmpty &&
                            !post.locked &&
                            !post.removed)
                          const _Empty(
                            'Begin with a thoughtful reply',
                            'Share what this inquiry brings to mind.',
                          ),
                        for (final reply in replies.where(
                          (r) => app.sangha.visible(r.authorId),
                        ))
                          Builder(
                            key: ValueKey('reply-${reply.id}'),
                            builder: (context) {
                              final nested = reply.parentReplyId.isNotEmpty;
                              return Padding(
                                padding: EdgeInsets.only(
                                  left: nested ? 18 : 0,
                                  bottom: 10,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.fromLTRB(
                                    14,
                                    10,
                                    10,
                                    8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .surfaceContainerLow
                                        .withValues(alpha: nested ? 0.62 : 0.8),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                                          if (_items(post, reply).isNotEmpty)
                                            PopupMenuButton<String>(
                                              key: ValueKey(
                                                'reply-options-${reply.id}',
                                              ),
                                              tooltip: context.tr(
                                                'Reply options',
                                              ),
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(
                                                minWidth: 36,
                                                minHeight: 36,
                                              ),
                                              icon: const Icon(
                                                Icons.more_horiz_rounded,
                                                size: 18,
                                              ),
                                              onSelected: (value) => _menu(
                                                value,
                                                post,
                                                reply: reply,
                                              ),
                                              itemBuilder: (_) =>
                                                  _items(post, reply),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Wrap(
                                        spacing: 4,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          AtmaText(
                                            _date(context, reply.createdAt),
                                            translate: false,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: secondary,
                                            ),
                                          ),
                                          if (reply.edited) ...[
                                            AtmaText(
                                              '·',
                                              translate: false,
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: secondary,
                                              ),
                                            ),
                                            AtmaText(
                                              'Edited',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: secondary,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      if (reply.replyToNickname.isNotEmpty) ...[
                                        AtmaText(
                                          '@${reply.replyToNickname}',
                                          translate: false,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: accent,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                      ],
                                      reply.removed
                                          ? AtmaText(
                                              'Reply removed',
                                              style: TextStyle(
                                                color: secondary,
                                                fontStyle: FontStyle.italic,
                                              ),
                                            )
                                          : _MentionBody(reply: reply),
                                      if (!reply.removed &&
                                          !post.removed &&
                                          !post.locked) ...[
                                        const SizedBox(height: 2),
                                        TextButton.icon(
                                          key: ValueKey('reply-to-${reply.id}'),
                                          style: TextButton.styleFrom(
                                            visualDensity:
                                                VisualDensity.compact,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                            ),
                                          ),
                                          onPressed: () =>
                                              _respond(post, reply),
                                          icon: const Icon(
                                            Icons.reply_rounded,
                                            size: 15,
                                          ),
                                          label: const AtmaText('Reply'),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        if (hasMore && replies.length >= 30)
                          loadingMore
                              ? const AtmaListSkeleton(
                                  itemCount: 2,
                                  padding: EdgeInsets.symmetric(vertical: 8),
                                )
                              : TextButton(
                                  onPressed: () =>
                                      _more(replyCursor ?? replies.last),
                                  child: const AtmaText('More replies'),
                                ),
                      ],
                    );
                  },
                ),
        );
        },
      );
    },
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
        const TextStyle(height: 1.55, fontSize: 14),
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
      child: ListTile(
        dense: true,
        leading: const Icon(Icons.menu_book_outlined, size: 20),
        title: AtmaText(
          verse?.reference ??
              (post.verseReference.isNotEmpty
                  ? post.verseReference
                  : 'Referenced verse'),
          translate: verse == null && post.verseReference.isEmpty,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
        trailing: const Icon(Icons.arrow_forward_rounded, size: 17),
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
    builder: (context, snapshot) => TextButton(
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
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
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            snapshot.data == true
                ? Icons.favorite_rounded
                : Icons.favorite_border_rounded,
            size: 18,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: AtmaText(
              snapshot.data == true ? 'Gratitude offered' : 'Offer gratitude',
            ),
          ),
        ],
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
    AtmaPageRoute(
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
  late String circleId = widget.existing?.circleId ?? widget.circle.id;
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
      (widget.existing == null &&
          (circleId != widget.circle.id ||
              verse?.id != widget.initialVerse?.id ||
              kind !=
                  (widget.circle.id == 'contemplation'
                      ? 'reflection'
                      : 'question')));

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
            circleId: circleId,
            authorId: owner!,
            nickname: widget.app.sangha.member!.nickname,
            title: title.text.trim(),
            body: body.text.trim(),
            kind: kind,
            createdAt: DateTime.now(),
            verseId: verse?.id ?? '',
            verseReference: verse?.reference ?? '',
            promptKey: circleId == 'contemplation' ? prompt.key : '',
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
  Widget build(BuildContext context) {
    final activeCircle =
        SanghaCircle.find(circleId) ?? SanghaCircle.all.first;
    return PopScope(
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
            padding: const EdgeInsets.fromLTRB(22, 10, 22, 20),
            children: [
              if (widget.existing == null) ...[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final circle in SanghaCircle.all)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            key: ValueKey('sangha-compose-topic-${circle.id}'),
                            label: AtmaText(circle.title),
                            selected: circleId == circle.id,
                            onSelected: busy
                                ? null
                                : (_) => setState(() => circleId = circle.id),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final entry in const [
                      ('question', 'Question'),
                      ('reflection', 'Reflection'),
                    ])
                      ChoiceChip(
                        key: ValueKey('sangha-kind-${entry.$1}'),
                        label: AtmaText(entry.$2),
                        selected: kind == entry.$1,
                        onSelected: busy
                            ? null
                            : (_) => setState(() => kind = entry.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
              ] else ...[
                AtmaText(
                  activeCircle.title,
                  style: TextStyle(color: AtmaColors.muted(context)),
                ),
                const SizedBox(height: 10),
              ],
              TextFormField(
                key: const ValueKey('sangha-post-title'),
                scrollPhysics: const ClampingScrollPhysics(),
                controller: title,
                enabled: !busy,
                maxLength: 120,
                minLines: 1,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: context.tr('A clear title'),
                ),
                validator: (v) => (v?.trim().length ?? 0) < 3
                    ? context.tr('Add a title with at least 3 characters.')
                    : _writingError(context, v ?? '', 120),
              ),
              const SizedBox(height: 10),
              TextFormField(
                key: const ValueKey('sangha-post-body'),
                scrollPhysics: const ClampingScrollPhysics(),
                controller: body,
                enabled: !busy,
                minLines: 3,
                maxLines: 12,
                maxLength: 4000,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: context.tr('Your contribution'),
                  alignLabelWithHint: true,
                ),
                validator: (v) => (v?.trim().isEmpty ?? true)
                    ? context.tr('Write a few words before sharing.')
                    : _writingError(context, v ?? '', 4000),
              ),
              const SizedBox(height: 8),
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
                            final selected = await showSanghaVersePicker(
                              context,
                              widget.app,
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
              if (error != null) ...[
                const SizedBox(height: 8),
                _Notice(message: error!),
              ],
              const SizedBox(height: 12),
              AtmaFilledButton(
                key: const ValueKey('sangha-publish'),
                onPressed: busy ? null : _save,
                child: AtmaText(
                  busy
                      ? 'Sharing…'
                      : widget.existing == null
                      ? 'Start a discussion'
                      : 'Save changes',
                ),
              ),
            ],
          ),
        ),
      ),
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
    if (busy) return;
    final validation = validateSanghaWriting(
      controller.text,
      maxCharacters: 2000,
    );
    if (validation != null) {
      setState(() => error = validation);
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
              widget.existing == null ? 'Reply' : 'Edit reply',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            if (widget.replyTo != null) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AtmaColors.accent(context).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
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
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 2),
                    AtmaText(
                      widget.replyTo!.body,
                      translate: false,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            TextField(
              key: const ValueKey('sangha-edit-reply-input'),
              controller: controller,
              enabled: !busy,
              minLines: 3,
              maxLines: 10,
              scrollPhysics: const ClampingScrollPhysics(),
              maxLength: 2000,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() {
                selectedMentions.removeWhere(
                  (_, m) => !controller.text.contains('@${m.nickname}'),
                );
              }),
              decoration: InputDecoration(hintText: context.tr('Reply…')),
            ),
            if (widget.existing == null && mentionQuery != null)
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
                          onTap: () => _insertMention(person),
                        ),
                    ],
                  );
                },
              ),
            if (error != null) ...[
              const SizedBox(height: 8),
              AtmaText(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 12),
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

Future<void> _showInvite(
  BuildContext context,
  SanghaCircle circle,
) => showSanghaInvitePass(
  context,
  title: context.tr('Invite a seeker'),
  subtitle: context.tr(circle.title),
  code: circle.code,
  shareText: (code) =>
      '$sanghaName\n${context.tr(circle.title)}\n${context.tr('Invitation code')}: $code',
);

Future<void> _report(
  BuildContext context,
  AppController app,
  String postId,
  String replyId,
  String authorId, {
  bool user = false,
}) => showSanghaReportSheet(
  context,
  app,
  postId: postId,
  replyId: replyId,
  authorId: authorId,
  user: user,
);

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
            if (app.sangha.activityError != null)
              _Notice(
                message: app.sangha.activityError!,
                onRetry: app.sangha.retry,
              ),
            if (items.isEmpty)
              const _Empty(
                'No replies yet',
                'When someone replies to your discussion, you will find it here.',
              ),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: GlassCard(
                  dense: true,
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
                      padding: const EdgeInsets.all(16),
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
                          const SizedBox(height: 10),
                          const AtmaText('Replied to your discussion'),
                          const SizedBox(height: 6),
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
            const AtmaFeedCardSkeleton(
              itemCount: 3,
              padding: EdgeInsets.zero,
            ),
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
              _PostRow(
                key: ValueKey('post-${post.id}'),
                app: widget.app,
                post: post,
              ),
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
                if (snapshot.hasError)
                  _Notice(
                    message: SanghaService.message(snapshot.error!),
                    onRetry: () => setState(
                      () =>
                          stream = widget.app.sangha.repository.watchReports(),
                    ),
                  ),
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData)
                  const AtmaFeedCardSkeleton(
                    itemCount: 2,
                    padding: EdgeInsets.zero,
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
                            if (report.isChatMessage) ...[
                              const SizedBox(height: 8),
                              AtmaText(
                                report.roomId.isNotEmpty
                                    ? 'Reported private room message'
                                    : 'Reported circle chat message',
                              ),
                              if (report.messagePreview.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                AtmaText(
                                  report.messagePreview,
                                  translate: false,
                                  style: TextStyle(
                                    color: AtmaColors.muted(context),
                                  ),
                                ),
                              ],
                            ] else if (report.replyId.isNotEmpty) ...[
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
                                if (report.postId.isNotEmpty)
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
                                          report.isChatMessage
                                              ? 'Remove this message?'
                                              : 'Remove this contribution?',
                                          report.isChatMessage
                                              ? 'This message will be permanently deleted from the chat.'
                                              : 'Its text will be removed. Replies remain visible for context.',
                                        ) &&
                                        context.mounted) {
                                      await _action(context, () async {
                                        await widget.app.sangha.repository
                                            .moderate(
                                              report.postId,
                                              'hide',
                                              replyId: report.replyId,
                                              circleId: report.circleId,
                                              roomId: report.roomId,
                                              messageId: report.messageId,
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
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting &&
          !snapshot.hasData) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 4),
          child: AtmaTextSkeleton(lines: 2, lineHeight: 11, lastLineFraction: 0.6),
        );
      }
      return AtmaText(
        snapshot.data?.firstOrNull?.body ??
            (snapshot.hasError ? 'Reply unavailable' : 'Reply unavailable'),
        translate: snapshot.data == null,
      );
    },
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
    padding: const EdgeInsets.all(12),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AtmaText(
          message,
          style: TextStyle(
            color: Theme.of(context).colorScheme.error,
            height: 1.4,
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
                  width: 140,
                  child: AtmaShimmerScope(
                    child: AtmaSkeletonBlock(height: 5, radius: 4),
                  ),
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
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        AtmaText(
          message,
          style: TextStyle(
            color: AtmaColors.muted(context),
            height: 1.5,
            fontSize: 13,
          ),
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
