import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/sadhana_experience_repository.dart';
import '../services/sadhana_practices_data.dart';
import '../ui_components.dart';
import '../widgets/access_notice.dart';
import '../widgets/sadhana_atmosphere.dart';
import 'login_screen.dart';

int _sortExperiencesNewest(SadhanaExperience a, SadhanaExperience b) {
  final cmp = b.createdAt.compareTo(a.createdAt);
  return cmp == 0 ? b.id.compareTo(a.id) : cmp;
}

/// Selects up to [maxUsers] latest experiences, keeping only the newest
/// experience per distinct user (`authorId`).
List<SadhanaExperience> selectLatestByDifferentUsers(
  Iterable<SadhanaExperience> sortedNewestFirst, {
  int maxUsers = 5,
}) {
  final seenAuthors = <String>{};
  final picked = <SadhanaExperience>[];
  for (final exp in sortedNewestFirst) {
    if (exp.removed) continue;
    if (seenAuthors.add(exp.authorId)) {
      picked.add(exp);
      if (picked.length >= maxUsers) break;
    }
  }
  return picked;
}

Future<void> _openExperienceEditDialog(
  BuildContext context,
  AppController app,
  SadhanaPractice practice,
  SadhanaExperience experience,
) async {
  final controller = TextEditingController(text: experience.body);
  String? dialogError;
  final updatedBody = await showGlassDialog<String>(
    context: context,
    builder: (dialog) => SadhanaSanctuaryScope(
      child: StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          backgroundColor: SadhanaPalette.sheetSurface,
          title: const AtmaText('Edit Experience'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: controller,
                  minLines: 3,
                  maxLines: 7,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  style: const TextStyle(color: SadhanaPalette.ink),
                  decoration: InputDecoration(
                    hintText: practice.experiencePromptFor(context.appLanguage),
                  ),
                ),
                if (dialogError != null) ...[
                  const SizedBox(height: 8),
                  AtmaText(
                    dialogError!,
                    translate: false,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Theme.of(dialogCtx).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const AtmaText('Cancel'),
            ),
            AtmaFilledButton(
              onPressed: () {
                final candidate = controller.text.trim();
                final err = validateSadhanaExperience(candidate);
                if (err != null) {
                  setDialogState(() => dialogError = dialogCtx.tr(err));
                  return;
                }
                Navigator.pop(dialog, candidate);
              },
              child: const AtmaText('Save'),
            ),
          ],
        ),
      ),
    ),
  );
  await Future<void>.delayed(const Duration(milliseconds: 250));
  controller.dispose();
  if (!context.mounted || updatedBody == null) return;
  try {
    await app.sadhanaExperiences.edit(experience.id, updatedBody);
    if (context.mounted) {
      showMessage(context, 'Experience updated.');
    }
  } catch (e) {
    if (context.mounted) {
      showMessage(
        context,
        FirestoreSadhanaExperienceRepository.errorMessage(e),
      );
    }
  }
}

Future<bool> _confirmExperienceDelete(
  BuildContext context,
  AppController app,
  SadhanaExperience experience,
) async {
  final confirmed = await showGlassDialog<bool>(
    context: context,
    builder: (dialog) => SadhanaSanctuaryScope(
      child: AlertDialog(
        backgroundColor: SadhanaPalette.sheetSurface,
        title: const AtmaText('Delete Experience'),
        content: const AtmaText('Remove this shared experience?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const AtmaText('Cancel'),
          ),
          AtmaFilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialog).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(dialog, true),
            child: const AtmaText('Delete'),
          ),
        ],
      ),
    ),
  );
  if (confirmed != true || !context.mounted) return false;
  try {
    await app.sadhanaExperiences.remove(experience.id);
    if (context.mounted) {
      showMessage(context, 'Experience removed.');
    }
    return true;
  } catch (e) {
    if (context.mounted) {
      showMessage(
        context,
        FirestoreSadhanaExperienceRepository.errorMessage(e),
      );
    }
    return false;
  }
}

/// Embedded preview section on each Sādhana practice detail screen:
/// - Composer for sharing your own experience (standalone, unlinked from Sangha)
/// - Up to 5 latest experiences from distinct seekers (no replies/comments)
/// - "See more" button at the bottom opening [SadhanaAllExperiencesScreen]
class SadhanaExperiencesPreviewSection extends StatefulWidget {
  const SadhanaExperiencesPreviewSection({
    super.key,
    required this.app,
    required this.practice,
  });

  static const int previewUserLimit = 5;

  final AppController app;
  final SadhanaPractice practice;

  @override
  State<SadhanaExperiencesPreviewSection> createState() =>
      _SadhanaExperiencesPreviewSectionState();
}

class _SadhanaExperiencesPreviewSectionState
    extends State<SadhanaExperiencesPreviewSection> {
  final TextEditingController _composer = TextEditingController();
  final Map<String, SadhanaExperience> _seen = {};
  Stream<List<SadhanaExperience>>? _stream;
  String _draftId = newSadhanaExperienceId();
  String? _owner;
  String? _loadError;
  String? _submitError;
  bool _submitting = false;
  int _generation = 0;

  AppController get app => widget.app;
  SadhanaPractice get practice => widget.practice;

  @override
  void initState() {
    super.initState();
    _owner = app.auth.isAuthenticated ? app.auth.currentUser?.id : null;
    app.auth.addListener(_onAuthChanged);
    _connect();
  }

  @override
  void didUpdateWidget(covariant SadhanaExperiencesPreviewSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.practice.id != widget.practice.id) {
      _draftId = newSadhanaExperienceId();
      _submitError = null;
      _connect();
    }
  }

  void _onAuthChanged() {
    if (!mounted) return;
    final uid = app.auth.isAuthenticated ? app.auth.currentUser?.id : null;
    if (_owner != uid) {
      _owner = uid;
      _draftId = newSadhanaExperienceId();
      _submitError = null;
      _connect();
    }
    setState(() {});
  }

  void _connect() {
    ++_generation;
    _seen.clear();
    _loadError = null;
    _stream = null;
    if (_owner == null) return;
    try {
      _stream = app.sadhanaExperiences.watchLatest(practice.id, limit: 20);
    } catch (e) {
      _loadError = FirestoreSadhanaExperienceRepository.errorMessage(e);
    }
  }

  @override
  void dispose() {
    ++_generation;
    app.auth.removeListener(_onAuthChanged);
    _composer.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    await Navigator.of(context).push(
      AtmaPageRoute<void>(
        builder: (_) =>
            LoginScreen(app: app, isPushed: true, preserveRoute: true),
      ),
    );
    if (mounted) _onAuthChanged();
  }

  Future<void> _share() async {
    if (_submitting) return;
    final raw = _composer.text.trim();
    final err = validateSadhanaExperience(raw);
    if (err != null) {
      setState(() => _submitError = context.tr(err));
      return;
    }
    final user = app.auth.currentUser;
    if (!app.auth.isAuthenticated || user == null) {
      setState(
        () => _submitError = context.tr('Please sign in again to continue.'),
      );
      return;
    }

    final version = _generation;
    setState(() {
      _submitting = true;
      _submitError = null;
    });

    try {
      final exp = SadhanaExperience(
        id: _draftId,
        practiceId: practice.id,
        authorId: user.id,
        authorName: user.displayName.trim().isNotEmpty
            ? user.displayName.trim()
            : 'Seeker',
        authorAvatarUrl: user.avatarUrl ?? '',
        body: raw,
        createdAt: DateTime.now(),
      );
      await app.sadhanaExperiences.share(user.id, exp);
      if (!mounted || version != _generation) return;

      _seen[_draftId] = exp;
      _composer.clear();
      FocusManager.instance.primaryFocus?.unfocus();
      setState(() => _draftId = newSadhanaExperienceId());
      showMessage(context, 'Experience shared.');
    } catch (e) {
      if (mounted && version == _generation) {
        setState(
          () => _submitError =
              FirestoreSadhanaExperienceRepository.errorMessage(e),
        );
      }
    } finally {
      if (mounted && version == _generation) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.appLanguage;
    final isSignedIn = app.auth.isAuthenticated && _owner != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(
          'SHARED EXPERIENCES',
          padding: EdgeInsets.only(top: 16, bottom: 10),
        ),
        if (!isSignedIn)
          _ExperienceGuestCard(accent: SadhanaPalette.gold, onSignIn: _signIn)
        else ...[
          _ExperienceComposerCard(
            app: app,
            practice: practice,
            lang: lang,
            controller: _composer,
            submitting: _submitting,
            submitError: _submitError,
            onShare: _share,
          ),
          const SizedBox(height: 16),
          if (app.connectivity.isOffline)
            _OfflineExperiencesBanner(
              app: app,
              onRetry: () => setState(_connect),
            ),
          StreamBuilder<List<SadhanaExperience>>(
            key: ValueKey('sadhana-exp-preview-$_generation'),
            stream: _stream,
            builder: (context, snapshot) {
              final incoming = snapshot.data;
              if (incoming != null) {
                for (final exp in incoming) {
                  _seen[exp.id] = exp;
                }
              }
              final active = _seen.values.where((e) => !e.removed).toList()
                ..sort(_sortExperiencesNewest);
              final preview = selectLatestByDifferentUsers(
                active,
                maxUsers: SadhanaExperiencesPreviewSection.previewUserLimit,
              );
              final issue =
                  _loadError ??
                  (snapshot.hasError
                      ? FirestoreSadhanaExperienceRepository.errorMessage(
                          snapshot.error!,
                        )
                      : null);

              if (issue != null) {
                return _ExperiencesErrorState(
                  message: issue,
                  onRetry: () => setState(_connect),
                );
              }
              if (snapshot.connectionState == ConnectionState.waiting &&
                  active.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 22),
                  child: Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: SadhanaPalette.gold,
                    ),
                  ),
                );
              }
              if (preview.isEmpty) {
                return const _EmptyExperiencesCard();
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final exp in preview) ...[
                    _SadhanaExperienceCard(
                      key: ValueKey('sadhana-exp-${exp.id}'),
                      experience: exp,
                      isMine: exp.authorId == _owner,
                      onEdit: () => _openExperienceEditDialog(
                        context,
                        app,
                        practice,
                        exp,
                      ),
                      onDelete: () async {
                        if (await _confirmExperienceDelete(context, app, exp)) {
                          if (mounted) setState(() => _seen.remove(exp.id));
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 6),
                  OutlinedButton.icon(
                    key: const ValueKey('sadhana-see-more-experiences-btn'),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: SadhanaPalette.gold.withValues(alpha: 0.35),
                      ),
                      foregroundColor: SadhanaPalette.gold,
                    ),
                    onPressed: () =>
                        app.go(Destination.sadhanaExperiences, id: practice.id),
                    icon: const Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                      color: SadhanaPalette.gold,
                    ),
                    label: const AtmaText(
                      'See more',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: SadhanaPalette.gold,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}

/// Dedicated full-page feed of all seekers' experiences for a practice.
class SadhanaAllExperiencesScreen extends StatefulWidget {
  const SadhanaAllExperiencesScreen({
    super.key,
    required this.app,
    required this.practiceId,
  });

  static const int pageSize = 15;

  final AppController app;
  final String practiceId;

  @override
  State<SadhanaAllExperiencesScreen> createState() =>
      _SadhanaAllExperiencesScreenState();
}

class _SadhanaAllExperiencesScreenState
    extends State<SadhanaAllExperiencesScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _composer = TextEditingController();
  final Map<String, SadhanaExperience> _seen = {};
  Stream<List<SadhanaExperience>>? _stream;
  SadhanaExperience? _cursor;
  String _draftId = newSadhanaExperienceId();
  String? _owner;
  String? _loadError;
  String? _submitError;
  bool _busyMore = false;
  bool _hasMore = false;
  bool _submitting = false;
  int _generation = 0;

  AppController get app => widget.app;
  SadhanaPractice get practice =>
      SadhanaPracticesData.findById(widget.practiceId) ??
      SadhanaPracticesData.dailyPracticeFor();

  @override
  void initState() {
    super.initState();
    _owner = app.auth.isAuthenticated ? app.auth.currentUser?.id : null;
    app.auth.addListener(_onAuthChanged);
    app.connectivity.addListener(_onAuthChanged);
    _scrollController.addListener(_onScroll);
    _connect();
  }

  @override
  void didUpdateWidget(covariant SadhanaAllExperiencesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.practiceId != widget.practiceId) {
      _draftId = newSadhanaExperienceId();
      _submitError = null;
      _connect();
      if (_scrollController.hasClients) _scrollController.jumpTo(0);
    }
  }

  void _onAuthChanged() {
    if (!mounted) return;
    final uid = app.auth.isAuthenticated ? app.auth.currentUser?.id : null;
    if (_owner != uid || (!app.isLimitedAccessMode && _stream == null)) {
      _owner = uid;
      _draftId = newSadhanaExperienceId();
      _submitError = null;
      _connect();
    }
    setState(() {});
  }

  void _connect() {
    ++_generation;
    _seen.clear();
    _cursor = null;
    _hasMore = false;
    _busyMore = false;
    _loadError = null;
    _stream = null;
    if (_owner == null || app.isLimitedAccessMode) return;
    try {
      _stream = app.sadhanaExperiences.watchLatest(
        practice.id,
        limit: SadhanaAllExperiencesScreen.pageSize,
      );
    } catch (e) {
      _loadError = FirestoreSadhanaExperienceRepository.errorMessage(e);
    }
  }

  void _onScroll() {
    if (!_hasMore || _busyMore || _cursor == null) return;
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 260) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    if (_busyMore || _cursor == null) return;
    final version = _generation;
    setState(() {
      _busyMore = true;
      _loadError = null;
    });
    try {
      final page = await app.sadhanaExperiences.loadMore(
        practice.id,
        _cursor!,
        limit: SadhanaAllExperiencesScreen.pageSize,
      );
      if (!mounted || version != _generation) return;
      setState(() {
        for (final exp in page) {
          _seen[exp.id] = exp;
        }
        if (page.isNotEmpty) _cursor = page.last;
        _hasMore = page.length == SadhanaAllExperiencesScreen.pageSize;
      });
    } catch (e) {
      if (mounted && version == _generation) {
        setState(
          () =>
              _loadError = FirestoreSadhanaExperienceRepository.errorMessage(e),
        );
      }
    } finally {
      if (mounted && version == _generation) {
        setState(() => _busyMore = false);
      }
    }
  }

  Future<void> _signIn() async {
    await Navigator.of(context).push(
      AtmaPageRoute<void>(
        builder: (_) =>
            LoginScreen(app: app, isPushed: true, preserveRoute: true),
      ),
    );
    if (mounted) _onAuthChanged();
  }

  Future<void> _share() async {
    if (_submitting) return;
    final raw = _composer.text.trim();
    final err = validateSadhanaExperience(raw);
    if (err != null) {
      setState(() => _submitError = context.tr(err));
      return;
    }
    final user = app.auth.currentUser;
    if (!app.auth.isAuthenticated || user == null) {
      setState(
        () => _submitError = context.tr('Please sign in again to continue.'),
      );
      return;
    }

    final version = _generation;
    setState(() {
      _submitting = true;
      _submitError = null;
    });

    try {
      final exp = SadhanaExperience(
        id: _draftId,
        practiceId: practice.id,
        authorId: user.id,
        authorName: user.displayName.trim().isNotEmpty
            ? user.displayName.trim()
            : 'Seeker',
        authorAvatarUrl: user.avatarUrl ?? '',
        body: raw,
        createdAt: DateTime.now(),
      );
      await app.sadhanaExperiences.share(user.id, exp);
      if (!mounted || version != _generation) return;

      _seen[_draftId] = exp;
      _composer.clear();
      FocusManager.instance.primaryFocus?.unfocus();
      setState(() => _draftId = newSadhanaExperienceId());
      showMessage(context, 'Experience shared.');
    } catch (e) {
      if (mounted && version == _generation) {
        setState(
          () => _submitError =
              FirestoreSadhanaExperienceRepository.errorMessage(e),
        );
      }
    } finally {
      if (mounted && version == _generation) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  void dispose() {
    ++_generation;
    app.auth.removeListener(_onAuthChanged);
    app.connectivity.removeListener(_onAuthChanged);
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _composer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (app.isLimitedAccessMode) {
      return FeatureUnavailableScaffold(
        app: app,
        feature: RestrictedFeature.sadhana,
      );
    }
    final lang = context.appLanguage;
    final isSignedIn = app.auth.isAuthenticated && _owner != null;

    return SadhanaAtmosphere(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: PageHeader(
          title: 'All Experiences',
          logo: false,
          onBack: app.back,
        ),
        body: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 780),
            child: !isSignedIn
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(18, 24, 18, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _PracticeContextStrip(practice: practice, lang: lang),
                        const SizedBox(height: 16),
                        _ExperienceGuestCard(
                          accent: SadhanaPalette.gold,
                          onSignIn: _signIn,
                        ),
                      ],
                    ),
                  )
                : StreamBuilder<List<SadhanaExperience>>(
                    key: ValueKey('sadhana-all-exp-$_generation'),
                    stream: _stream,
                    builder: (context, snapshot) {
                      final page = snapshot.data;
                      if (page != null && !_busyMore) {
                        for (final exp in page) {
                          _seen[exp.id] = exp;
                        }
                        if (_cursor == null && page.isNotEmpty) {
                          _cursor = page.last;
                          _hasMore =
                              page.length ==
                              SadhanaAllExperiencesScreen.pageSize;
                        }
                      }
                      final items =
                          _seen.values.where((e) => !e.removed).toList()
                            ..sort(_sortExperiencesNewest);
                      final issue =
                          _loadError ??
                          (snapshot.hasError
                              ? FirestoreSadhanaExperienceRepository.errorMessage(
                                  snapshot.error!,
                                )
                              : null);
                      final waitingInitial =
                          snapshot.connectionState == ConnectionState.waiting &&
                          items.isEmpty &&
                          issue == null;

                      final headerItems = <Widget>[
                        _PracticeContextStrip(practice: practice, lang: lang),
                        const SizedBox(height: 14),
                        _ExperienceComposerCard(
                          app: app,
                          practice: practice,
                          lang: lang,
                          controller: _composer,
                          submitting: _submitting,
                          submitError: _submitError,
                          onShare: _share,
                        ),
                        const SizedBox(height: 16),
                        if (app.connectivity.isOffline)
                          _OfflineExperiencesBanner(
                            app: app,
                            onRetry: () => setState(_connect),
                          ),
                        if (issue != null)
                          _ExperiencesErrorState(
                            message: issue,
                            onRetry: () => setState(_connect),
                          ),
                        if (waitingInitial)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 28),
                            child: Center(
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: SadhanaPalette.gold,
                              ),
                            ),
                          )
                        else if (items.isEmpty && issue == null)
                          const _EmptyExperiencesCard(),
                      ];

                      final showFooter = _busyMore || _hasMore;
                      return ListView.builder(
                        key: ValueKey('sadhana-all-list-${practice.id}'),
                        controller: _scrollController,
                        physics: AtmaScrollPhysics.elastic,
                        scrollCacheExtent: const ScrollCacheExtent.pixels(250),
                        padding: const EdgeInsets.fromLTRB(18, 10, 18, 48),
                        itemCount:
                            headerItems.length +
                            items.length +
                            (showFooter ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index < headerItems.length) {
                            return headerItems[index];
                          }
                          final expIdx = index - headerItems.length;
                          if (expIdx < items.length) {
                            final exp = items[expIdx];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _SadhanaExperienceCard(
                                key: ValueKey('sadhana-all-exp-${exp.id}'),
                                experience: exp,
                                isMine: exp.authorId == _owner,
                                onEdit: () => _openExperienceEditDialog(
                                  context,
                                  app,
                                  practice,
                                  exp,
                                ),
                                onDelete: () async {
                                  if (await _confirmExperienceDelete(
                                    context,
                                    app,
                                    exp,
                                  )) {
                                    if (mounted) {
                                      setState(() => _seen.remove(exp.id));
                                    }
                                  }
                                },
                              ),
                            );
                          }
                          if (_busyMore) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: SadhanaPalette.gold,
                                ),
                              ),
                            );
                          }
                          return Center(
                            child: TextButton(
                              onPressed: _loadMore,
                              child: const AtmaText('Load earlier experiences'),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }
}

class _PracticeContextStrip extends StatelessWidget {
  const _PracticeContextStrip({required this.practice, required this.lang});

  final SadhanaPractice practice;
  final AppLanguage lang;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
      decoration: BoxDecoration(
        color: SadhanaPalette.surface.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: SadhanaPalette.gold.withValues(alpha: 0.24)),
      ),
      child: Row(
        children: [
          Icon(practice.icon, size: 20, color: SadhanaPalette.gold),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AtmaText(
                  practice.titleFor(lang),
                  translate: false,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: SadhanaPalette.ink,
                  ),
                ),
                const SizedBox(height: 2),
                AtmaText(
                  practice.traditionTagFor(lang),
                  translate: false,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: SadhanaPalette.goldSoft,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExperienceGuestCard extends StatelessWidget {
  const _ExperienceGuestCard({required this.accent, required this.onSignIn});

  final Color accent;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: SadhanaPalette.surface.withValues(alpha: 0.75),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: SadhanaPalette.hairline),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(Icons.groups_2_outlined, size: 34, color: accent),
        const SizedBox(height: 10),
        const AtmaText(
          'Sign in to read seekers’ experiences and share yours',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            height: 1.5,
            color: SadhanaPalette.muted,
          ),
        ),
        const SizedBox(height: 16),
        AtmaFilledButton.icon(
          key: const ValueKey('sadhana-signin-btn'),
          onPressed: onSignIn,
          icon: const Icon(Icons.login_rounded, size: 18),
          label: const AtmaText('Sign in to share'),
        ),
      ],
    ),
  );
}

class _ExperienceComposerCard extends StatelessWidget {
  const _ExperienceComposerCard({
    required this.app,
    required this.practice,
    required this.lang,
    required this.controller,
    required this.submitting,
    required this.submitError,
    required this.onShare,
  });

  final AppController app;
  final SadhanaPractice practice;
  final AppLanguage lang;
  final TextEditingController controller;
  final bool submitting;
  final String? submitError;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final user = app.auth.currentUser;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: SadhanaPalette.surface.withValues(alpha: 0.80),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: SadhanaPalette.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SeekerAvatar(
                avatarUrl: user?.avatarUrl,
                displayName: user?.displayName ?? 'Seeker',
                gender: user?.gender,
                size: 32,
                fallbackToEmblem: false,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AtmaText(
                      user?.displayName.trim().isNotEmpty == true
                          ? user!.displayName
                          : 'Seeker',
                      translate: false,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: SadhanaPalette.ink,
                      ),
                    ),
                    const AtmaText(
                      'Share your experience',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: SadhanaPalette.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('sadhana-experience-input'),
            controller: controller,
            minLines: 2,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: SadhanaPalette.ink,
            ),
            decoration: InputDecoration(
              hintText: practice.experiencePromptFor(lang),
              hintStyle: TextStyle(
                fontSize: 13,
                color: SadhanaPalette.muted.withValues(alpha: 0.72),
              ),
              filled: true,
              fillColor: SadhanaPalette.canvasDeep.withValues(alpha: 0.48),
              contentPadding: const EdgeInsets.all(14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: SadhanaPalette.hairline),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: SadhanaPalette.hairline),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: SadhanaPalette.gold,
                  width: 1.2,
                ),
              ),
            ),
          ),
          if (submitError != null) ...[
            const SizedBox(height: 8),
            AtmaText(
              submitError!,
              translate: false,
              style: TextStyle(
                fontSize: 12.5,
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.public_outlined,
                    size: 14,
                    color: SadhanaPalette.subtle,
                  ),
                  SizedBox(width: 5),
                  Flexible(
                    child: AtmaText(
                      'Visible to signed-in seekers',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: SadhanaPalette.subtle,
                      ),
                    ),
                  ),
                ],
              ),
              AtmaFilledButton.icon(
                key: const ValueKey('sadhana-share-experience-btn'),
                onPressed: submitting ? null : onShare,
                icon: submitting
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_rounded, size: 17),
                label: AtmaText(submitting ? 'Sharing…' : 'Share Experience'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OfflineExperiencesBanner extends StatelessWidget {
  const _OfflineExperiencesBanner({required this.app, required this.onRetry});

  final AppController app;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SadhanaPalette.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SadhanaPalette.hairline),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 18,
            color: SadhanaPalette.muted,
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: AtmaText(
              'Not connected. Reconnect to view or share community experiences.',
              style: TextStyle(fontSize: 12.5, color: SadhanaPalette.muted),
            ),
          ),
          TextButton(
            onPressed: () async {
              await app.connectivity.checkConnection();
              onRetry();
            },
            child: const AtmaText('Retry'),
          ),
        ],
      ),
    ),
  );
}

class _ExperiencesErrorState extends StatelessWidget {
  const _ExperiencesErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      children: [
        AtmaText(
          message,
          translate: false,
          style: TextStyle(
            fontSize: 13,
            color: Theme.of(context).colorScheme.error,
          ),
        ),
        TextButton(onPressed: onRetry, child: const AtmaText('Retry')),
      ],
    ),
  );
}

class _EmptyExperiencesCard extends StatelessWidget {
  const _EmptyExperiencesCard();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
    decoration: BoxDecoration(
      color: SadhanaPalette.surface.withValues(alpha: 0.65),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: SadhanaPalette.hairline),
    ),
    child: const Column(
      children: [
        Icon(
          Icons.auto_stories_outlined,
          size: 26,
          color: SadhanaPalette.goldSoft,
        ),
        SizedBox(height: 10),
        AtmaText(
          'No shared experiences yet',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: SadhanaPalette.ink,
          ),
        ),
        SizedBox(height: 6),
        AtmaText(
          'Be the first seeker to share what this inquiry revealed.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.5,
            height: 1.45,
            color: SadhanaPalette.muted,
          ),
        ),
      ],
    ),
  );
}

class _SadhanaExperienceCard extends StatelessWidget {
  const _SadhanaExperienceCard({
    super.key,
    required this.experience,
    required this.isMine,
    required this.onEdit,
    required this.onDelete,
  });

  final SadhanaExperience experience;
  final bool isMine;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final loc = MaterialLocalizations.of(context);
    final localDt = experience.createdAt.toLocal();
    final dateStr =
        '${loc.formatShortDate(localDt)} · ${TimeOfDay.fromDateTime(localDt).format(context)}';

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 12),
      decoration: BoxDecoration(
        color: isMine
            ? SadhanaPalette.cardTint.withValues(alpha: 0.85)
            : SadhanaPalette.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isMine
              ? SadhanaPalette.gold.withValues(alpha: 0.34)
              : SadhanaPalette.hairline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SeekerAvatar(
                avatarUrl: experience.authorAvatarUrl.isEmpty
                    ? null
                    : experience.authorAvatarUrl,
                displayName: experience.authorName,
                size: 28,
                fallbackToEmblem: false,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: AtmaText(
                  experience.authorName,
                  translate: false,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: SadhanaPalette.ink,
                  ),
                ),
              ),
              if (isMine) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: SadhanaPalette.gold.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const AtmaText(
                    'You',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: SadhanaPalette.gold,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          AtmaText(
            experience.body,
            translate: false,
            style: const TextStyle(
              fontSize: 14,
              height: 1.56,
              color: SadhanaPalette.ink,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    AtmaText(
                      dateStr,
                      translate: false,
                      style: const TextStyle(
                        fontSize: 11,
                        color: SadhanaPalette.subtle,
                      ),
                    ),
                    if (experience.edited)
                      AtmaText(
                        '· ${context.tr('Edited')}',
                        translate: false,
                        style: const TextStyle(
                          fontSize: 11,
                          color: SadhanaPalette.subtle,
                        ),
                      ),
                  ],
                ),
              ),
              if (isMine) ...[
                IconButton(
                  key: ValueKey('sadhana-edit-${experience.id}'),
                  tooltip: context.tr('Edit Experience'),
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: SadhanaPalette.muted,
                  ),
                  onPressed: onEdit,
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  key: ValueKey('sadhana-delete-${experience.id}'),
                  tooltip: context.tr('Delete Experience'),
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  onPressed: onDelete,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
