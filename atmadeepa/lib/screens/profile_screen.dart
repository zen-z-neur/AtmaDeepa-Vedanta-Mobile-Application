import 'dart:async';

import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/auth_service.dart';
import '../services/cloud_sync_service.dart';
import '../ui_components.dart';
import '../widgets/ai_settings_panel.dart';
import '../widgets/dipa_widgets.dart';
import '../widgets/scripture_sync_card.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.app, this.targetSection});

  final AppController app;
  final String? targetSection;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  AppController get app => widget.app;
  AuthService get auth => widget.app.auth;
  CloudSyncService get syncService => widget.app.syncService;

  final _scrollController = ScrollController();
  final _allSettingsKey = GlobalKey();
  final _readingKey = GlobalKey();
  final _fontSizeKey = GlobalKey();
  final _sanskritFontKey = GlobalKey();
  final _studyLanguageKey = GlobalKey();
  final _layoutKey = GlobalKey();
  final _keepAwakeKey = GlobalKey();
  final _appearanceKey = GlobalKey();
  final _languageKey = GlobalKey();
  final _aiKey = GlobalKey();
  final _audioKey = GlobalKey();
  final _syncKey = GlobalKey();
  final _accountKey = GlobalKey();
  final _privacyKey = GlobalKey();
  final _actionsKey = GlobalKey();
  final _aboutKey = GlobalKey();

  int _lastHandledEpoch = -1;
  GlobalKey? _highlightedKey;
  Timer? _highlightTimer;
  Timer? _scrollRetryTimer;

  @override
  void initState() {
    super.initState();
    widget.app.sangha.start();
    widget.app.addListener(_handleAppRouteTarget);
    final initial = widget.targetSection ?? widget.app.route.id;
    if (initial != null) {
      _lastHandledEpoch = widget.app.settingsNavigationEpoch;
      _scrollToTargetSection(initial);
    }
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newTarget = widget.targetSection ?? widget.app.route.id;
    final oldTarget = oldWidget.targetSection ?? oldWidget.app.route.id;
    if (newTarget != null &&
        (newTarget != oldTarget ||
            widget.app.settingsNavigationEpoch != _lastHandledEpoch)) {
      _lastHandledEpoch = widget.app.settingsNavigationEpoch;
      _scrollToTargetSection(newTarget);
    }
  }

  void _handleAppRouteTarget() {
    if (widget.app.route.destination == Destination.profile) {
      final epoch = widget.app.settingsNavigationEpoch;
      final target = widget.app.route.id ?? widget.targetSection;
      if (target != null && epoch != _lastHandledEpoch) {
        _lastHandledEpoch = epoch;
        _scrollToTargetSection(target);
      }
    }
  }

  @override
  void dispose() {
    _highlightTimer?.cancel();
    _scrollRetryTimer?.cancel();
    widget.app.removeListener(_handleAppRouteTarget);
    _scrollController.dispose();
    super.dispose();
  }

  GlobalKey? _resolveTargetKey(String? target) {
    if (target == null) return null;
    final normalized = target.toLowerCase().trim().replaceAll('-', '_');
    return switch (normalized) {
      'all' || 'all_settings' || 'settings' => _allSettingsKey,

      'sync' ||
      'scripture_sync' ||
      'offline' ||
      'download' ||
      'editions' ||
      'updates' => _syncKey,

      'account' ||
      'profile' ||
      'cloud' ||
      'backup' ||
      'sync_account' ||
      'cloud_backup' ||
      'user' ||
      'seeker' => _accountKey,

      'study_language' ||
      'reading_language' ||
      'verse_study_language' ||
      'verse_language' ||
      'meaning_language' => _studyLanguageKey,

      'language' ||
      'app_language' ||
      'ui_language' ||
      'interface_language' => _languageKey,

      'appearance' ||
      'theme' ||
      'palette' ||
      'color' ||
      'colors' ||
      'dark_mode' ||
      'light_mode' ||
      'theme_mode' => _appearanceKey,

      'layout' ||
      'verse_layout' ||
      'layer' ||
      'layers' ||
      'layer_order' => _layoutKey,

      'size' ||
      'font_size' ||
      'shloka_size' ||
      'verse_size' ||
      'text_size' => _fontSizeKey,

      'font' || 'sanskrit_font' || 'fonts' || 'typography' => _sanskritFontKey,

      'keep_awake' || 'screen_awake' || 'awake' => _keepAwakeKey,

      'reading' || 'scripture_reading' => _readingKey,

      'audio' ||
      'voice' ||
      'chant' ||
      'chanting' ||
      'speech' ||
      'recitation' ||
      'tts' ||
      'sound' ||
      'pace' => _audioKey,

      'ai' ||
      'ai_settings' ||
      'ai_setup' ||
      'setup_ai' ||
      'setup' ||
      'acharya' ||
      'acharya_ai' ||
      'model' ||
      'preceptor' ||
      'gemini' ||
      'api_key' ||
      'provider' ||
      'developer' ||
      'dev' ||
      'dipa' ||
      'dipti' => _aiKey,

      'privacy' ||
      'data' ||
      'saved' ||
      'saved_verses' ||
      'security' => _privacyKey,

      'actions' ||
      'reset' ||
      'defaults' ||
      'journey' ||
      'replay' => _actionsKey,

      'about' => _aboutKey,

      _ => _allSettingsKey,
    };
  }

  void _scrollToTargetSection(String target) {
    final key = _resolveTargetKey(target);
    if (key == null) return;

    void attemptScroll([int retriesLeft = 8]) {
      if (!mounted) return;
      final targetContext = key.currentContext;
      if (targetContext != null && targetContext.mounted) {
        Scrollable.ensureVisible(
          targetContext,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutCubic,
          alignment: 0.04,
        );
        if (mounted) {
          setState(() => _highlightedKey = key);
          _highlightTimer?.cancel();
          _highlightTimer = Timer(const Duration(milliseconds: 2200), () {
            if (mounted && _highlightedKey == key) {
              setState(() => _highlightedKey = null);
            }
          });
        }
      } else if (retriesLeft > 0) {
        _scrollRetryTimer?.cancel();
        _scrollRetryTimer = Timer(const Duration(milliseconds: 60), () {
          attemptScroll(retriesLeft - 1);
        });
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollRetryTimer?.cancel();
      _scrollRetryTimer = Timer(const Duration(milliseconds: 80), () {
        attemptScroll();
      });
    });
  }

  Widget _highlightWrap({required GlobalKey key, required Widget child}) {
    final isTarget = _highlightedKey == key;
    return KeyedSubtree(
      key: key,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: isTarget
              ? Border.all(
                  color: Theme.of(context).colorScheme.primary,
                  width: 2.2,
                )
              : Border.all(color: Colors.transparent, width: 2.2),
          color: isTarget
              ? Theme.of(context).colorScheme.primary.withValues(alpha: .06)
              : Colors.transparent,
        ),
        child: child,
      ),
    );
  }

  Future<void> _openLogin() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) =>
            LoginScreen(app: app, isPushed: true, preserveRoute: true),
      ),
    );
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _confirmSignOut() async {
    final confirmed = await showGlassDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const AtmaText('Sign Out?'),
        content: const AtmaText(
          'Your spiritual sadhana, Dipa offerings, and progress are saved in your account. You can sign in anytime.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const AtmaText('Cancel'),
          ),
          AtmaFilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const AtmaText('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      showGlassDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => const PopScope(
          canPop: false,
          child: AlertDialog(
            content: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.2),
                ),
                SizedBox(width: 16),
                AtmaText(
                  'Signing out...',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ),
      );

      try {
        await Future.wait([
          app.signOut(preserveRoute: true),
          Future<void>.delayed(const Duration(milliseconds: 700)),
        ]);
      } finally {
        if (mounted) {
          final nav = Navigator.of(context, rootNavigator: true);
          if (nav.canPop()) {
            nav.pop();
          }
        }
      }

      if (mounted) {
        setState(() {});
      }
    }
  }

  void _confirm(String title, String message, VoidCallback onConfirm) =>
      showGlassDialog<void>(
        context: context,
        builder: (d) => AlertDialog(
          title: AtmaText(title),
          content: AtmaText(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(d),
              child: const AtmaText('Cancel'),
            ),
            AtmaFilledButton(
              onPressed: () {
                onConfirm();
                app.changed();
                Navigator.pop(d);
              },
              child: const AtmaText('Proceed'),
            ),
          ],
        ),
      );

  Future<void> _openAvatarPickerDirectly() async {
    final user = auth.currentUser;
    await showAvatarPickerSheet(
      context,
      currentAvatar: user?.avatarUrl,
      googlePhotoUrl: auth.googlePhotoUrl,
      facebookPhotoUrl: auth.facebookPhotoUrl,
      onSelected: (newAvatar) async {
        await app.auth.updateProfile(avatarUrl: newAvatar);
        if (app.auth.isAuthenticated) {
          await app.triggerCloudSync();
        }
        if (mounted) {
          setState(() {});
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: AtmaText('Profile picture updated successfully.'),
              duration: Duration(seconds: 2),
            ),
          );
        }
      },
    );
  }

  Future<void> _openEditProfileSheet() async {
    final user = auth.currentUser;
    await showGlassBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _EditProfileSheet(
        app: app,
        user: user,
        onSaved: () {
          if (!mounted) return;
          setState(() {});
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: AtmaText('Profile updated successfully.'),
              duration: Duration(seconds: 2),
            ),
          );
        },
      ),
    );
  }

  void _openAboutSheet() {
    showGlassBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _AboutAppSheet(),
    );
  }

  void _openPrivacyPolicySheet() {
    showGlassBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _PrivacyPolicySheet(),
    );
  }

  void _openTermsSheet() {
    showGlassBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _TermsOfUseSheet(),
    );
  }

  TextStyle _rowTitleStyle(BuildContext context) {
    final theme = Theme.of(context);
    return (theme.textTheme.titleSmall ?? const TextStyle()).copyWith(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      height: 1.3,
      color: theme.colorScheme.onSurface,
    );
  }

  TextStyle _rowSubtitleStyle(BuildContext context) {
    return TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w400,
      height: 1.35,
      color: AtmaColors.muted(context),
    );
  }

  Widget _leadingBadge(BuildContext context, IconData icon) {
    final theme = Theme.of(context);
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AtmaColors.badgeMass(context),
      ),
      child: Icon(icon, size: 18, color: theme.colorScheme.primary),
    );
  }

  Widget _settingsGroupCard({
    required BuildContext context,
    required Widget child,
  }) {
    return AtmaGlass(
      radius: 18,
      dense: true,
      shadow: false,
      child: Material(
        color: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final titleStyle = _rowTitleStyle(context);
    final subtitleStyle = _rowSubtitleStyle(context);

    return Scaffold(
      appBar: PageHeader(title: 'Profile', onBack: app.back),
      body: ListenableBuilder(
        listenable: Listenable.merge([
          auth,
          syncService,
          app.connectivity,
          app.sangha,
        ]),
        builder: (context, _) {
          final user = auth.currentUser;
          final isAuthenticated = auth.isAuthenticated;
          final hasSyncIssue =
              app.isOffline ||
              syncService.status == SyncStatus.offline ||
              syncService.status == SyncStatus.error;

          return ListTileTheme.merge(
            titleTextStyle: titleStyle,
            subtitleTextStyle: subtitleStyle,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 2,
            ),
            minVerticalPadding: 8,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 780),
                child: SingleChildScrollView(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. MINIMAL SEEKER IDENTITY (Larger Circular Avatar, Name, Edit Icon)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Center(
                              child: Container(
                                padding: const EdgeInsets.all(3.5),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AtmaColors.headingContrast(context)
                                        .withValues(alpha: 0.38),
                                    width: 2.2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AtmaColors.accent(
                                        context,
                                      ).withValues(alpha: isDark ? 0.22 : 0.10),
                                      blurRadius: 18,
                                      offset: const Offset(0, 5),
                                    ),
                                  ],
                                ),
                                child: SeekerAvatar(
                                  avatarUrl: user?.avatarUrl,
                                  displayName:
                                      user?.displayName.isNotEmpty ?? false
                                      ? user!.displayName
                                      : 'Guest Seeker',
                                  gender: user?.gender,
                                  size: 104,
                                  showEditBadge: true,
                                  isOffline: hasSyncIssue,
                                  showOfflineBadge: hasSyncIssue,
                                  fallbackToEmblem: false,
                                  onTap: _openAvatarPickerDirectly,
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: AtmaText(
                                    user?.displayName.isNotEmpty ?? false
                                        ? user!.displayName
                                        : 'Guest Seeker',
                                    translate: false,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.1,
                                        ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                IconButton(
                                  key: const ValueKey('edit_profile_button'),
                                  tooltip: context.tr(
                                    'Edit Profile & Spiritual Details',
                                  ),
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 19,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.all(6),
                                  constraints: const BoxConstraints(
                                    minWidth: 32,
                                    minHeight: 32,
                                  ),
                                  color: AtmaColors.muted(context),
                                  onPressed: _openEditProfileSheet,
                                ),
                              ],
                            ),
                            if ((user?.seekerTitle?.trim().isNotEmpty ??
                                    false) ||
                                (user?.occupation?.trim().isNotEmpty ??
                                    false)) ...[
                              const SizedBox(height: 4),
                              AtmaText(
                                [
                                  if (user?.seekerTitle?.trim().isNotEmpty ??
                                      false)
                                    user!.seekerTitle!.trim(),
                                  if (user?.occupation?.trim().isNotEmpty ??
                                      false)
                                    user!.occupation!.trim(),
                                ].join(' · '),
                                translate: false,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                  color: AtmaColors.muted(context),
                                ),
                              ),
                            ],
                            if (user?.spiritualIntent?.trim().isNotEmpty ??
                                false) ...[
                              const SizedBox(height: 4),
                              AtmaText(
                                '"${user!.spiritualIntent!.trim()}"',
                                translate: false,
                                maxLines: 2,
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontStyle: FontStyle.italic,
                                  color: AtmaColors.muted(context),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),

                      // GROUP 1: ACCOUNT
                      _highlightWrap(
                        key: _accountKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SectionLabel('ACCOUNT'),
                            _settingsGroupCard(
                              context: context,
                              child: Column(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      14,
                                      16,
                                      14,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              width: 36,
                                              height: 36,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color:
                                                    (isAuthenticated
                                                            ? (hasSyncIssue
                                                                  ? AtmaColors
                                                                        .gold
                                                                  : Colors
                                                                        .green)
                                                            : AtmaColors
                                                                  .primaryCta)
                                                        .withValues(
                                                          alpha: isDark
                                                              ? .20
                                                              : .12,
                                                        ),
                                              ),
                                              child: Icon(
                                                isAuthenticated
                                                    ? (hasSyncIssue
                                                          ? Icons
                                                                .cloud_off_rounded
                                                          : Icons
                                                                .cloud_done_rounded)
                                                    : Icons.cloud_off_outlined,
                                                color: isAuthenticated
                                                    ? (hasSyncIssue
                                                          ? AtmaColors.gold
                                                          : (isDark
                                                                ? Colors
                                                                      .greenAccent
                                                                : Colors
                                                                      .green[800]))
                                                    : AtmaColors.accent(
                                                        context,
                                                      ),
                                                size: 18,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  AtmaText(
                                                    isAuthenticated
                                                        ? 'Signed-in Account'
                                                        : 'Guest / Offline Only',
                                                    style: titleStyle,
                                                  ),
                                                  const SizedBox(height: 2),
                                                  AtmaText(
                                                    isAuthenticated
                                                        ? (user?.email.isNotEmpty ??
                                                                  false
                                                              ? user!.email
                                                              : context.tr(
                                                                  'Cloud backup active',
                                                                ))
                                                        : 'Offline Mode',
                                                    translate:
                                                        !isAuthenticated ||
                                                        !(user
                                                                ?.email
                                                                .isNotEmpty ??
                                                            false),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: subtitleStyle,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        if (isAuthenticated) ...[
                                          SizedBox(
                                            width: double.infinity,
                                            child: OutlinedButton.icon(
                                              onPressed: _confirmSignOut,
                                              icon: const Icon(
                                                Icons.logout_rounded,
                                                size: 15,
                                              ),
                                              label: const AtmaText(
                                                'Sign Out',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              style: OutlinedButton.styleFrom(
                                                minimumSize: const Size(0, 40),
                                                tapTargetSize:
                                                    MaterialTapTargetSize
                                                        .shrinkWrap,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 8,
                                                    ),
                                                visualDensity:
                                                    VisualDensity.compact,
                                                foregroundColor:
                                                    theme.colorScheme.error,
                                                side: BorderSide(
                                                  color: theme.colorScheme.error
                                                      .withValues(alpha: .45),
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(11),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ] else ...[
                                          SizedBox(
                                            width: double.infinity,
                                            child: AtmaFilledButton.icon(
                                              onPressed: _openLogin,
                                              icon: const Icon(
                                                Icons.login_rounded,
                                                size: 17,
                                              ),
                                              label: const AtmaText(
                                                'Sign In',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              style: FilledButton.styleFrom(
                                                minimumSize: const Size(0, 42),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  Divider(
                                    height: 1,
                                    indent: 16,
                                    endIndent: 16,
                                    color: AtmaColors.line(context)
                                        .withValues(alpha: 0.15),
                                  ),
                                  _highlightWrap(
                                    key: _syncKey,
                                    child: ListTile(
                                      leading: _leadingBadge(
                                        context,
                                        Icons.download_for_offline_outlined,
                                      ),
                                      title: const AtmaText(
                                        'Offline Scriptures',
                                      ),
                                      subtitle: const AtmaText(
                                        'Manage editions & local storage',
                                      ),
                                      trailing: const Icon(
                                        Icons.chevron_right_rounded,
                                        size: 20,
                                      ),
                                      onTap: () {
                                        showGlassBottomSheet(
                                          context: context,
                                          isScrollControlled: true,
                                          builder: (ctx) => Padding(
                                            padding: const EdgeInsets.all(16),
                                            child: ScriptureSyncCard(
                                              app: app,
                                              detailed: true,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  Divider(
                                    height: 1,
                                    indent: 16,
                                    endIndent: 16,
                                    color: AtmaColors.line(context)
                                        .withValues(alpha: 0.15),
                                  ),
                                  ListTile(
                                    leading: Container(
                                      width: 36,
                                      height: 36,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: AtmaColors.badgeMass(context),
                                      ),
                                      child: const DipaIcon(size: 20),
                                    ),
                                    title: const AtmaText('Dipa Hub'),
                                    subtitle: const AtmaText(
                                      'Daily practice & offerings',
                                    ),
                                    trailing: DipaBalancePill(app: app),
                                    onTap: app.openDipaHub,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // 5. ALL SETTINGS ANCHOR
                      KeyedSubtree(
                        key: _allSettingsKey,
                        child: const SizedBox.shrink(),
                      ),

                      // GROUP 2: APPEARANCE & LANGUAGE
                      _highlightWrap(
                        key: _appearanceKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SectionLabel('APPEARANCE & LANGUAGE'),
                            _settingsGroupCard(
                              context: context,
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        _leadingBadge(
                                          context,
                                          Icons.palette_outlined,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              AtmaText(
                                                'Color Theme',
                                                style: titleStyle,
                                              ),
                                              AtmaText(
                                                'Light, Dark, or System mode',
                                                style: subtitleStyle,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        for (final (mode, titleKey, iconData)
                                            in const [
                                              (
                                                ThemeMode.light,
                                                'Light',
                                                Icons.light_mode_rounded,
                                              ),
                                              (
                                                ThemeMode.dark,
                                                'Dark',
                                                Icons.dark_mode_rounded,
                                              ),
                                              (
                                                ThemeMode.system,
                                                'System',
                                                Icons.brightness_auto_rounded,
                                              ),
                                            ]) ...[
                                          Expanded(
                                            child: _ThemeSelectionButton(
                                              label: context.tr(titleKey),
                                              icon: iconData,
                                              isSelected: app.themeMode == mode,
                                              onTap: () => app.setTheme(mode),
                                            ),
                                          ),
                                          if (mode != ThemeMode.system)
                                            const SizedBox(width: 8),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 14),
                                    Divider(
                                      height: 1,
                                      color: AtmaColors.line(context)
                                          .withValues(alpha: 0.15),
                                    ),
                                    const SizedBox(height: 14),
                                    _highlightWrap(
                                      key: _languageKey,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              _leadingBadge(
                                                context,
                                                Icons.language_rounded,
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    AtmaText(
                                                      'App language',
                                                      style: titleStyle,
                                                    ),
                                                    AtmaText(
                                                      'Interface display language',
                                                      style: subtitleStyle,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 10),
                                          SizedBox(
                                            width: double.infinity,
                                            child: SegmentedButton<AppLanguage>(
                                              showSelectedIcon: false,
                                              segments: [
                                                for (final lang
                                                    in AppLanguage.values)
                                                  ButtonSegment(
                                                    value: lang,
                                                    label: AtmaText(
                                                      lang.labelFor(
                                                        app.uiLanguage,
                                                      ),
                                                      translate: false,
                                                    ),
                                                  ),
                                              ],
                                              selected: {app.uiLanguage},
                                              onSelectionChanged: (value) => app
                                                  .setUiLanguage(value.single),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // GROUP 3: SCRIPTURE READING
                      _highlightWrap(
                        key: _readingKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SectionLabel('SCRIPTURE READING'),
                            _settingsGroupCard(
                              context: context,
                              child: Column(
                                children: [
                                  _highlightWrap(
                                    key: _studyLanguageKey,
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        12,
                                        16,
                                        12,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              _leadingBadge(
                                                context,
                                                Icons.translate_rounded,
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    AtmaText(
                                                      'Verse Study Language',
                                                      style: titleStyle,
                                                    ),
                                                    AtmaText(
                                                      'Meaning & commentary language',
                                                      style: subtitleStyle,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 10),
                                          SizedBox(
                                            width: double.infinity,
                                            child: SegmentedButton<AppLanguage>(
                                              showSelectedIcon: false,
                                              segments: [
                                                for (final lang
                                                    in AppLanguage.values)
                                                  ButtonSegment(
                                                    value: lang,
                                                    label: AtmaText(
                                                      lang.labelFor(
                                                        app.uiLanguage,
                                                      ),
                                                      translate: false,
                                                    ),
                                                  ),
                                              ],
                                              selected: {app.readingLanguage},
                                              onSelectionChanged: (value) =>
                                                  app.setReadingLanguage(
                                                    value.single,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Divider(
                                    height: 1,
                                    indent: 54,
                                    endIndent: 16,
                                    color: AtmaColors.line(context)
                                        .withValues(alpha: 0.15),
                                  ),
                                  _highlightWrap(
                                    key: _fontSizeKey,
                                    child: ListTile(
                                      leading: _leadingBadge(
                                        context,
                                        Icons.format_size_rounded,
                                      ),
                                      title: const AtmaText(
                                        'Sanskrit Verse Font Size',
                                      ),
                                      subtitle: AtmaText(
                                        app.fontScale < .95
                                            ? 'Small · लघु'
                                            : app.fontScale > 1.1
                                            ? 'Large · दीर्घ'
                                            : 'Medium · मध्यम',
                                      ),
                                      trailing: const Icon(
                                        Icons.chevron_right_rounded,
                                        size: 20,
                                      ),
                                      onTap: () => showSizePicker(context, app),
                                    ),
                                  ),
                                  Divider(
                                    height: 1,
                                    indent: 54,
                                    endIndent: 16,
                                    color: AtmaColors.line(context)
                                        .withValues(alpha: 0.15),
                                  ),
                                  _highlightWrap(
                                    key: _sanskritFontKey,
                                    child: ListTile(
                                      leading: _leadingBadge(
                                        context,
                                        Icons.font_download_rounded,
                                      ),
                                      title: const AtmaText(
                                        'Sanskrit Verse Font',
                                      ),
                                      subtitle: AtmaText(
                                        '${app.sanskritFont} · ${popularSanskritFonts.length} classic Devanagari fonts',
                                        translate: false,
                                      ),
                                      trailing: const Icon(
                                        Icons.chevron_right_rounded,
                                        size: 20,
                                      ),
                                      onTap: () =>
                                          showSanskritFontPicker(context, app),
                                    ),
                                  ),
                                  Divider(
                                    height: 1,
                                    indent: 54,
                                    endIndent: 16,
                                    color: AtmaColors.line(context)
                                        .withValues(alpha: 0.15),
                                  ),
                                  _highlightWrap(
                                    key: _layoutKey,
                                    child: ListTile(
                                      leading: _leadingBadge(
                                        context,
                                        Icons.tune_rounded,
                                      ),
                                      title: const AtmaText('Verse Layout'),
                                      subtitle: const AtmaText(
                                        'Reorder and toggle sections',
                                      ),
                                      trailing: const Icon(
                                        Icons.chevron_right_rounded,
                                        size: 20,
                                      ),
                                      onTap: () =>
                                          showLayerEditor(context, app),
                                    ),
                                  ),
                                  Divider(
                                    height: 1,
                                    indent: 54,
                                    endIndent: 16,
                                    color: AtmaColors.line(context)
                                        .withValues(alpha: 0.15),
                                  ),
                                  _highlightWrap(
                                    key: _keepAwakeKey,
                                    child: SwitchListTile(
                                      secondary: _leadingBadge(
                                        context,
                                        Icons.screen_lock_portrait_outlined,
                                      ),
                                      title: AtmaText(
                                        'Keep Screen Awake',
                                        style: titleStyle,
                                      ),
                                      subtitle: AtmaText(
                                        'Prevent display sleep while reading',
                                        style: subtitleStyle,
                                      ),
                                      value: app.keepAwake,
                                      onChanged: app.setKeepAwake,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // GROUP 4: CHANTING VOICE & AUDIO
                      _highlightWrap(
                        key: _audioKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SectionLabel('CHANTING VOICE & AUDIO'),
                            _settingsGroupCard(
                              context: context,
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        _leadingBadge(
                                          context,
                                          Icons.record_voice_over_outlined,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              AtmaText(
                                                'Voice Engine',
                                                style: titleStyle,
                                              ),
                                              AtmaText(
                                                'Speech synthesis engine',
                                                style: subtitleStyle,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    for (final engine in const [
                                      (
                                        'Device TTS',
                                        'Offline device speech synthesizer',
                                        Icons.phone_android_rounded,
                                      ),
                                      (
                                        'AI powered TTS',
                                        'Natural neural Sanskrit Acharya reciter',
                                        Icons.auto_awesome_outlined,
                                      ),
                                    ])
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 8,
                                        ),
                                        child: ListTile(
                                          dense: true,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            side: BorderSide(
                                              color:
                                                  (engine.$1 == 'Device TTS' &&
                                                          (app.speechEngine ==
                                                                  'Device TTS' ||
                                                              app.speechEngine ==
                                                                  'Device Voice')) ||
                                                      (engine.$1 ==
                                                              'AI powered TTS' &&
                                                          (app.speechEngine ==
                                                                  'AI powered TTS' ||
                                                              app.speechEngine ==
                                                                  'Gemini AI Voice'))
                                                  ? theme.colorScheme.primary
                                                  : AtmaColors.line(
                                                      context,
                                                    ).withValues(alpha: 0.25),
                                            ),
                                          ),
                                          leading: Icon(engine.$3, size: 19),
                                          title: AtmaText(
                                            engine.$1,
                                            style: titleStyle,
                                          ),
                                          subtitle: AtmaText(
                                            engine.$2,
                                            style: subtitleStyle,
                                          ),
                                          trailing: Icon(
                                            (engine.$1 == 'Device TTS' &&
                                                        (app.speechEngine ==
                                                                'Device TTS' ||
                                                            app.speechEngine ==
                                                                'Device Voice')) ||
                                                    (engine.$1 ==
                                                            'AI powered TTS' &&
                                                        (app.speechEngine ==
                                                                'AI powered TTS' ||
                                                            app.speechEngine ==
                                                                'Gemini AI Voice'))
                                                ? Icons.radio_button_checked
                                                : Icons.radio_button_off,
                                            color: theme.colorScheme.primary,
                                            size: 19,
                                          ),
                                          onTap: () {
                                            app.speechEngine = engine.$1;
                                            app.changed();
                                          },
                                        ),
                                      ),
                                    if (app.speechEngine == 'AI powered TTS' ||
                                        app.speechEngine ==
                                            'Gemini AI Voice') ...[
                                      const SizedBox(height: 8),
                                      AtmaText(
                                        'Sanskrit Reciter',
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                      const SizedBox(height: 6),
                                      Wrap(
                                        spacing: 7,
                                        runSpacing: 5,
                                        children: [
                                          for (final reciter
                                              in SanskritReciterVoice.all)
                                            ChoiceChip(
                                              label: AtmaText(
                                                reciter.label,
                                                translate: false,
                                              ),
                                              selected:
                                                  SanskritReciterVoice.normalizeId(
                                                    app.speechVoice,
                                                  ) ==
                                                  reciter.id,
                                              onSelected: (_) {
                                                app.speechVoice = reciter.id;
                                                app.changed();
                                              },
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 5),
                                      AtmaText(
                                        SanskritReciterVoice.byId(
                                          app.speechVoice,
                                        ).subtitle,
                                        translate: false,
                                        style: subtitleStyle,
                                      ),
                                    ],
                                    const SizedBox(height: 10),
                                    AtmaText(
                                      'Chanting Pace',
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 7,
                                      runSpacing: 5,
                                      children: [
                                        for (final pace in const [
                                          'Slow',
                                          'Balanced',
                                          'Quick',
                                        ])
                                          ChoiceChip(
                                            label: AtmaText(
                                              pace == 'Quick'
                                                  ? 'Quick (Default)'
                                                  : pace,
                                            ),
                                            selected: app.pace == pace,
                                            onSelected: (_) {
                                              app.pace = pace;
                                              app.changed();
                                            },
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // GROUP 6: PERSONAL STUDY & PRIVACY
                      _highlightWrap(
                        key: _privacyKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SectionLabel('PRIVACY & ISOLATION'),
                            _settingsGroupCard(
                              context: context,
                              child: Column(
                                children: [
                                  ListTile(
                                    leading: _leadingBadge(
                                      context,
                                      Icons.bookmark_added_outlined,
                                    ),
                                    title: const AtmaText('Saved Verses'),
                                    subtitle: const AtmaText(
                                      'Bookmarked for meditation',
                                    ),
                                    trailing: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AtmaColors.badgeMass(context),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        '${app.savedIds.length}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                          color: theme.colorScheme.primary,
                                        ),
                                      ),
                                    ),
                                    onTap: () => app.go(Destination.saved),
                                  ),
                                  Divider(
                                    height: 1,
                                    indent: 54,
                                    endIndent: 16,
                                    color: AtmaColors.line(context)
                                        .withValues(alpha: 0.15),
                                  ),
                                  ListTile(
                                    leading: _leadingBadge(
                                      context,
                                      Icons.menu_book_outlined,
                                    ),
                                    title: const AtmaText(
                                      'Active Reading Places',
                                    ),
                                    subtitle: const AtmaText(
                                      'Scriptures in progress',
                                    ),
                                    trailing: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AtmaColors.badgeMass(context),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        '${app.positions.length}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                          color: theme.colorScheme.primary,
                                        ),
                                      ),
                                    ),
                                    onTap: app.resumeReading,
                                  ),
                                  Divider(
                                    height: 1,
                                    indent: 54,
                                    endIndent: 16,
                                    color: AtmaColors.line(context)
                                        .withValues(alpha: 0.15),
                                  ),
                                  ListTile(
                                    leading: _leadingBadge(
                                      context,
                                      Icons.verified_user_outlined,
                                    ),
                                    title: const AtmaText(
                                      'Zero-Knowledge Personal Study',
                                    ),
                                    subtitle: const AtmaText(
                                      'Private to your account; not shared',
                                    ),
                                    trailing: const Icon(
                                      Icons.info_outline_rounded,
                                      size: 18,
                                    ),
                                    onTap: () => showGlassDialog<void>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const AtmaText(
                                          'Privacy & Data Pledge',
                                        ),
                                        content: const AtmaText(
                                          'Your bookmarks, reading progress, and backed-up settings belong to your signed-in account. Other app users cannot read them.',
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(ctx),
                                            child: const AtmaText('Close'),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // GROUP 7: ACTIONS & RESET
                      _highlightWrap(
                        key: _actionsKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SectionLabel('ACTIONS & RESET'),
                            _settingsGroupCard(
                              context: context,
                              child: Column(
                                children: [
                                  ListTile(
                                    key: const ValueKey(
                                      'profile_reset_profile_settings_button',
                                    ),
                                    leading: _leadingBadge(
                                      context,
                                      Icons.person_off_outlined,
                                    ),
                                    title: const AtmaText(
                                      'Reset Profile Settings to Default',
                                    ),
                                    subtitle: const AtmaText(
                                      'Reset seeker title, spiritual intent, avatar, age & occupation',
                                    ),
                                    trailing: const Icon(
                                      Icons.chevron_right_rounded,
                                      size: 20,
                                    ),
                                    onTap: () => _confirm(
                                      'Reset Profile Settings to Default?',
                                      'This resets your custom seeker title, spiritual intent, avatar, age, and occupation to default values. Your saved verses and notes are kept.',
                                      () =>
                                          unawaited(app.resetProfileSettings()),
                                    ),
                                  ),
                                  Divider(
                                    height: 1,
                                    indent: 54,
                                    endIndent: 16,
                                    color: AtmaColors.line(context)
                                        .withValues(alpha: 0.15),
                                  ),
                                  ListTile(
                                    leading: _leadingBadge(
                                      context,
                                      Icons.restart_alt_rounded,
                                    ),
                                    title: const AtmaText(
                                      'Restore Appearance & Audio Defaults',
                                    ),
                                    subtitle: const AtmaText(
                                      'Reset theme, Sanskrit font, verse size, layout & reciter voice',
                                    ),
                                    trailing: const Icon(
                                      Icons.chevron_right_rounded,
                                      size: 20,
                                    ),
                                    onTap: () => _confirm(
                                      'Restore default preferences?',
                                      'Reset theme, verse size, text layers, voice and screen-awake settings?',
                                      app.resetAppearance,
                                    ),
                                  ),
                                  Divider(
                                    height: 1,
                                    indent: 54,
                                    endIndent: 16,
                                    color: AtmaColors.line(context)
                                        .withValues(alpha: 0.15),
                                  ),
                                  ListTile(
                                    leading: _leadingBadge(
                                      context,
                                      Icons.cleaning_services_outlined,
                                    ),
                                    title: const AtmaText(
                                      'Clear Reading Progress & Notes',
                                    ),
                                    subtitle: AtmaText(
                                      '${app.positions.length} active reading places · ${app.verseNotes.length} notes',
                                    ),
                                    trailing: const Icon(
                                      Icons.chevron_right_rounded,
                                      size: 20,
                                    ),
                                    onTap: () => _confirm(
                                      'Clear Reading Progress & Notes?',
                                      'Remove active scripture positions and personal verse notes on this device?',
                                      app.clearReadingProgressAndNotes,
                                    ),
                                  ),
                                  Divider(
                                    height: 1,
                                    indent: 54,
                                    endIndent: 16,
                                    color: AtmaColors.line(context)
                                        .withValues(alpha: 0.15),
                                  ),
                                  ListTile(
                                    leading: _leadingBadge(
                                      context,
                                      Icons.explore_outlined,
                                    ),
                                    title: const AtmaText(
                                      'Replay Spiritual Journey',
                                    ),
                                    subtitle: const AtmaText(
                                      'Restart introductory inquiry',
                                    ),
                                    trailing: const Icon(
                                      Icons.chevron_right_rounded,
                                      size: 20,
                                    ),
                                    onTap: app.replayJourney,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // GROUP 8: ABOUT, PRIVACY POLICY & LEGAL
                      _highlightWrap(
                        key: _aboutKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SectionLabel('ABOUT & HERITAGE'),
                            _settingsGroupCard(
                              context: context,
                              child: Column(
                                children: [
                                  ListTile(
                                    leading: const BrandLogo(size: 36),
                                    title: const AtmaText(
                                      'AtmaDeepa · आत्मदीपः',
                                      translate: false,
                                    ),
                                    subtitle: const AtmaText(
                                      'Mission, scripture lineage & version 1.0.0',
                                    ),
                                    trailing: const Icon(
                                      Icons.chevron_right_rounded,
                                      size: 20,
                                    ),
                                    onTap: _openAboutSheet,
                                  ),
                                  Divider(
                                    height: 1,
                                    indent: 54,
                                    endIndent: 16,
                                    color: AtmaColors.line(context)
                                        .withValues(alpha: 0.15),
                                  ),
                                  ListTile(
                                    leading: _leadingBadge(
                                      context,
                                      Icons.privacy_tip_outlined,
                                    ),
                                    title: const AtmaText('Privacy Policy'),
                                    subtitle: const AtmaText(
                                      'Data protection, cloud backup & AI privacy',
                                    ),
                                    trailing: const Icon(
                                      Icons.chevron_right_rounded,
                                      size: 20,
                                    ),
                                    onTap: _openPrivacyPolicySheet,
                                  ),
                                  Divider(
                                    height: 1,
                                    indent: 54,
                                    endIndent: 16,
                                    color: AtmaColors.line(context)
                                        .withValues(alpha: 0.15),
                                  ),
                                  ListTile(
                                    leading: _leadingBadge(
                                      context,
                                      Icons.gavel_rounded,
                                    ),
                                    title: const AtmaText(
                                      'Terms of Use & Disclaimer',
                                    ),
                                    subtitle: const AtmaText(
                                      'Guidelines for contemplative study & AI Acharya',
                                    ),
                                    trailing: const Icon(
                                      Icons.chevron_right_rounded,
                                      size: 20,
                                    ),
                                    onTap: _openTermsSheet,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // GROUP 9 (LAST): DEVELOPER OPTIONS & AI
                      _highlightWrap(
                        key: _aiKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SectionLabel('DEVELOPER OPTIONS & AI'),
                            AiSettingsPanel(app: app),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ThemeSelectionButton extends StatelessWidget {
  const _ThemeSelectionButton({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$label theme',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        constraints: const BoxConstraints(minHeight: 48),
        decoration: BoxDecoration(
          color: isSelected
              ? primary.withValues(alpha: isDark ? .18 : .14)
              : AtmaColors.glassFill(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? primary.withValues(alpha: .7)
                : AtmaColors.glassEdge(context),
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 18,
                    color: isSelected ? primary : AtmaColors.muted(context),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected
                            ? primary
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet({
    required this.app,
    required this.user,
    required this.onSaved,
  });

  final AppController app;
  final UserModel? user;
  final VoidCallback onSaved;

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _intentCtrl;
  late final TextEditingController _ageCtrl;
  late final TextEditingController _occupationCtrl;
  String? _gender;
  String? _currentAvatar;
  final _formKey = GlobalKey<FormState>();

  static const _suggestedTitles = [
    'Mumukshu',
    'Advaita Sadhaka',
    'Jnana Yoga Seeker',
    'Upanishad Student',
    'Vedanta Inquirer',
    'Bhakti Sadhaka',
  ];

  static const _suggestedOccupations = [
    'Student',
    'Professional',
    'Educator',
    'Householder',
    'Sadhaka',
    'Sannyasin',
    'Retired',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(
      text: (widget.user?.displayName.isNotEmpty ?? false)
          ? widget.user!.displayName
          : 'Guest Seeker',
    );
    _titleCtrl = TextEditingController(text: widget.user?.seekerTitle ?? '');
    _intentCtrl = TextEditingController(
      text: widget.user?.spiritualIntent ?? '',
    );
    _ageCtrl = TextEditingController(text: widget.user?.age ?? '');
    _occupationCtrl = TextEditingController(
      text: widget.user?.occupation ?? '',
    );
    _gender = widget.user?.gender ?? 'female';
    _currentAvatar =
        widget.user?.avatarUrl ?? widget.app.auth.currentUser?.avatarUrl;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _titleCtrl.dispose();
    _intentCtrl.dispose();
    _ageCtrl.dispose();
    _occupationCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop();
    await widget.app.auth.updateProfile(
      displayName: _nameCtrl.text.trim(),
      avatarUrl: _currentAvatar,
      seekerTitle: _titleCtrl.text.trim(),
      spiritualIntent: _intentCtrl.text.trim(),
      gender: _gender,
      age: _ageCtrl.text.trim().isNotEmpty ? _ageCtrl.text.trim() : null,
      occupation: _occupationCtrl.text.trim(),
    );
    if (widget.app.auth.isAuthenticated) {
      await widget.app.triggerCloudSync();
    }
    widget.onSaved();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        left: 20,
        right: 20,
        top: 16,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.edit_note_rounded,
                    color: theme.colorScheme.primary,
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AtmaText(
                          'Edit Seeker Profile',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        AtmaText(
                          'साधक परिचय सम्पादनम्',
                          style: TextStyle(
                            fontSize: 12,
                            color: AtmaColors.muted(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    tooltip: context.tr('Close'),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (widget.app.auth.isGoogleLinked) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AtmaColors.gold.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AtmaColors.gold.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const GoogleLogoIcon(size: 15),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AtmaText(
                          'Google Account Linked (${widget.app.auth.currentUser?.email ?? ''}). Profile photo and name are synced from Google and cached offline.',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (widget.app.auth.isFacebookLinked) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1877F2).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFF1877F2).withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const FacebookLogoIcon(size: 15),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AtmaText(
                          'Facebook Account Linked (${widget.app.auth.currentUser?.email ?? ''}). Profile photo and name are synced from Facebook and cached offline.',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Center(
                child: Column(
                  children: [
                    SeekerAvatar(
                      avatarUrl: _currentAvatar,
                      displayName: _nameCtrl.text.isNotEmpty
                          ? _nameCtrl.text
                          : (widget.user?.displayName ?? 'Seeker'),
                      gender: _gender,
                      size: 78,
                      showEditBadge: true,
                      fallbackToEmblem: false,
                      onTap: () {
                        showAvatarPickerSheet(
                          context,
                          currentAvatar: _currentAvatar,
                          googlePhotoUrl: widget.app.auth.googlePhotoUrl,
                          facebookPhotoUrl: widget.app.auth.facebookPhotoUrl,
                          onSelected: (newAvatar) {
                            setState(() {
                              _currentAvatar = newAvatar;
                            });
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () {
                        showAvatarPickerSheet(
                          context,
                          currentAvatar: _currentAvatar,
                          googlePhotoUrl: widget.app.auth.googlePhotoUrl,
                          facebookPhotoUrl: widget.app.auth.facebookPhotoUrl,
                          onSelected: (newAvatar) {
                            setState(() {
                              _currentAvatar = newAvatar;
                            });
                          },
                        );
                      },
                      icon: const Icon(Icons.photo_library_outlined, size: 16),
                      label: const AtmaText('Change Sacred Emblem / Photo'),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: context.tr('Seeker Name / Moniker'),
                  hintText: context.tr('e.g. Anand, Priya, Shankara'),
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return context.tr('Please enter a name.');
                  }
                  return null;
                },
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              AtmaText(
                'Gender / लिङ्गम्',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AtmaColors.gold,
                ),
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 'male', label: AtmaText('पुरुष (Male)')),
                  ButtonSegment(
                    value: 'female',
                    label: AtmaText('स्त्री (Female)'),
                  ),
                  ButtonSegment(
                    value: 'other',
                    label: AtmaText('सर्व (Universal)'),
                  ),
                ],
                selected: {_gender ?? 'other'},
                onSelectionChanged: (set) {
                  setState(() {
                    _gender = set.first;
                  });
                },
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      key: const ValueKey('profile_age_field'),
                      controller: _ageCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: context.tr('Age / आयुः'),
                        hintText: context.tr('e.g. 28'),
                        prefixIcon: const Icon(Icons.cake_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      controller: _occupationCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: context.tr('Occupation / वृत्तिः'),
                        hintText: context.tr(
                          'e.g. Student, Professional, Educator',
                        ),
                        prefixIcon: const Icon(Icons.work_outline_rounded),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      maxLength: 100,
                      buildCounter: (
                        _, {
                        required currentLength,
                        required isFocused,
                        maxLength,
                      }) => null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: _suggestedOccupations.map((occ) {
                  final isSelected = _occupationCtrl.text == occ;
                  return ChoiceChip(
                    label: AtmaText(
                      occ,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        _occupationCtrl.text = selected ? occ : '';
                      });
                    },
                    visualDensity: VisualDensity.compact,
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _titleCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: context.tr('Spiritual Focus / Tradition Title'),
                  hintText: context.tr('e.g. Mumukshu, Advaita Sadhaka'),
                  prefixIcon: const Icon(Icons.self_improvement_rounded),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                maxLength: 100,
                buildCounter: (
                  _, {
                  required currentLength,
                  required isFocused,
                  maxLength,
                }) => null,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: _suggestedTitles.map((title) {
                  final isSelected = _titleCtrl.text == title;
                  return ChoiceChip(
                    label: AtmaText(
                      title,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        _titleCtrl.text = selected ? title : '';
                      });
                    },
                    visualDensity: VisualDensity.compact,
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _intentCtrl,
                maxLines: 3,
                maxLength: 300,
                decoration: InputDecoration(
                  labelText: context.tr(
                    'Contemplative Aspiration / Intent (Sankalpa)',
                  ),
                  hintText: context.tr(
                    'e.g. Contemplating the Upanishadic Mahavakyas and seeking inner freedom (Moksha)...',
                  ),
                  alignLabelWithHint: true,
                  prefixIcon: const Padding(
                    padding: EdgeInsets.only(bottom: 40),
                    child: Icon(Icons.format_quote_rounded),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              AtmaFilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.check_rounded, size: 18),
                label: const AtmaText('Save Profile Changes'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () async {
                  Navigator.of(context).pop();
                  await widget.app.resetProfileSettings();
                  widget.onSaved();
                },
                icon: const Icon(Icons.restart_alt_rounded, size: 17),
                label: const AtmaText('Reset Profile Settings to Default'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoSectionCard extends StatelessWidget {
  const _InfoSectionCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.04)
            : Colors.black.withValues(alpha: 0.025),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AtmaColors.line(context).withValues(alpha: 0.16),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: AtmaText(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          AtmaText(
            body,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.5,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutAppSheet extends StatelessWidget {
  const _AboutAppSheet();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const BrandLogo(size: 38),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AtmaText(
                          'About ĀtmaDīpa',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        AtmaText(
                          'आत्मदीपः · Version 1.0.0 (Production)',
                          translate: false,
                          style: TextStyle(
                            fontSize: 12,
                            color: AtmaColors.muted(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  children: const [
                    _InfoSectionCard(
                      icon: Icons.wb_incandescent_outlined,
                      title: 'Contemplative Sanctuary (आत्मदीपः)',
                      body: 'ĀtmaDīpa ("The Lamp of the Self") is a serene, distraction-free sanctuary for the study, chanting, and contemplation of classical Advaita Vedānta and Upaniṣadic scriptures in Sanskrit, English, Hindi, and Nepali.',
                    ),
                    _InfoSectionCard(
                      icon: Icons.menu_book_rounded,
                      title: 'Authentic Scriptural Canon (प्रस्थानत्रयी एवं प्रकरणग्रन्थाः)',
                      body: 'Explore original Devanāgarī verses, IAST transliteration, word-by-word padārtha, Ādi Śaṅkarācārya Bhāṣya insights, and contemplative inquiry across the Bhagavad Gītā, Principal Upaniṣads, Aṣṭāvakra Gītā, Vivekachūḍāmaṇi, Ātmabodha, Dṛg-Dṛśya-Viveka, and Upadeśa Sāhasrī.',
                    ),
                    _InfoSectionCard(
                      icon: Icons.offline_pin_outlined,
                      title: 'Offline-First & Cloud Synchronized',
                      body: 'Designed to work seamlessly without an internet connection. Your profile, bookmarks, active reading positions, and downloaded scripture editions remain available offline and synchronize securely when connected.',
                    ),
                    _InfoSectionCard(
                      icon: Icons.auto_awesome_outlined,
                      title: 'AI Ācārya & Sacred Audio',
                      body: 'Engage in reflective Śāstra-Vicāra (scriptural inquiry) with the AI Preceptor grounded in authentic verses, supported by natural Sanskrit & multilingual voice recitation.',
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PrivacyPolicySheet extends StatelessWidget {
  const _PrivacyPolicySheet();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DraggableScrollableSheet(
      initialChildSize: 0.84,
      minChildSize: 0.55,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.privacy_tip_outlined,
                    color: theme.colorScheme.primary,
                    size: 24,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AtmaText(
                          'Privacy Policy',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        AtmaText(
                          'Effective Date: October 2026 · Zero-Ad & Private by Design',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AtmaColors.muted(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  children: const [
                    _InfoSectionCard(
                      icon: Icons.phonelink_lock_rounded,
                      title: '1. Local-First & Guest Privacy',
                      body: 'You can use ĀtmaDīpa completely offline as a Guest Seeker without creating an account. Your reading progress, saved verses, and preferences are stored locally on your device.',
                    ),
                    _InfoSectionCard(
                      icon: Icons.account_circle_outlined,
                      title: '2. Account, Google & Facebook Sign-In Data',
                      body: 'When you sign in via Google, Facebook, or Email, we receive your basic profile identifiers (name, email address, and profile photo URL). Your profile picture and seeker details are cached locally on your device so your identity remains visible even when offline.',
                    ),
                    _InfoSectionCard(
                      icon: Icons.cloud_done_outlined,
                      title: '3. Cloud Sync & Data Isolation',
                      body: 'Signed-in seekers have their bookmarks, reading positions, custom profile details, and Dīpa offerings synchronized via Google Cloud Firestore. Strict security rules isolate your data so no other user can read or modify your personal study records.',
                    ),
                    _InfoSectionCard(
                      icon: Icons.psychology_outlined,
                      title: '4. AI Preceptor & API Key Security',
                      body: 'When you ask questions to the Vedānta AI Preceptor, your prompt and the relevant verse context are sent to Google Gemini APIs to generate a response. If you configure a personal API Key, it is stored exclusively on your device and is never uploaded to our servers.',
                    ),
                    _InfoSectionCard(
                      icon: Icons.shield_outlined,
                      title: '5. No Ads, No Tracking, No Data Selling',
                      body: 'ĀtmaDīpa contains zero third-party advertising SDKs, zero behavioral trackers, and never sells, rents, or shares your personal or spiritual study data with marketers or data brokers.',
                    ),
                    _InfoSectionCard(
                      icon: Icons.delete_sweep_outlined,
                      title: '6. Your Control & Data Deletion',
                      body: 'You may sign out, clear local preferences, or update your profile at any time from the Profile screen. Signing out immediately isolates your cloud data from the active guest session.',
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TermsOfUseSheet extends StatelessWidget {
  const _TermsOfUseSheet();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DraggableScrollableSheet(
      initialChildSize: 0.76,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.gavel_rounded,
                    color: theme.colorScheme.primary,
                    size: 24,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AtmaText(
                          'Terms of Use & Disclaimer',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        AtmaText(
                          'Guidelines for Contemplative Study & Deployment',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AtmaColors.muted(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  children: const [
                    _InfoSectionCard(
                      icon: Icons.self_improvement_rounded,
                      title: '1. Contemplative & Educational Purpose',
                      body: 'ĀtmaDīpa is provided for spiritual study, philosophical reflection, and educational exploration of classical Vedānta scriptures. It is not a substitute for professional medical, psychological, or legal advice.',
                    ),
                    _InfoSectionCard(
                      icon: Icons.smart_toy_outlined,
                      title: '2. AI Ācārya Guidance Disclaimer',
                      body: 'Responses from the Vedānta AI Preceptor are generated by artificial intelligence grounded in scriptural context. Seekers are encouraged to verify subtle philosophical points directly against original Sanskrit verses and traditional commentaries (Bhāṣyas).',
                    ),
                    _InfoSectionCard(
                      icon: Icons.local_fire_department_outlined,
                      title: '3. Dīpa Offerings & Dīpti Credits',
                      body: 'Dīpa flames and Dīpti credits within the app are virtual contemplative tokens earned through daily practice and study to support AI inquiry. They hold no monetary or cash redemption value.',
                    ),
                    _InfoSectionCard(
                      icon: Icons.copyright_rounded,
                      title: '4. Classical Texts & Attribution',
                      body: 'Original Sanskrit root texts (Mūla Ślokas) belong to the timeless public heritage of Sanātana Dharma. Curated translations, structural pedagogy, and application design are part of ĀtmaDīpa.',
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
