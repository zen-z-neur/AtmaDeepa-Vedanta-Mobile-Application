import 'dart:async';

import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/atma_ai_config.dart';
import '../services/auth_service.dart';
import '../ui_components.dart';
import '../widgets/access_notice.dart';
import '../widgets/dipa_widgets.dart';
import '../widgets/notification_settings_panel.dart';
import '../widgets/settings_sheets.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.app,
    this.targetSection,
    this.pageTitle = 'Profile',
    this.notificationOptionKey = const ValueKey('profile_notification_option'),
  });

  final AppController app;
  final String? targetSection;
  final String pageTitle;
  final Key notificationOptionKey;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  AppController get app => widget.app;
  AuthService get auth => widget.app.auth;

  final _scrollController = ScrollController();
  final _accountKey = GlobalKey();
  final _profileSettingsKey = GlobalKey();
  final _deviceSettingsKey = GlobalKey();
  final _developerKey = GlobalKey();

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
      _handleTargetSection(initial);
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
      _handleTargetSection(newTarget);
    }
  }

  void _handleAppRouteTarget() {
    if (widget.app.route.destination == Destination.profile ||
        widget.app.route.destination == Destination.settings) {
      final epoch = widget.app.settingsNavigationEpoch;
      final target = widget.app.route.id ?? widget.targetSection;
      if (target != null && epoch != _lastHandledEpoch) {
        _lastHandledEpoch = epoch;
        _handleTargetSection(target);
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

  GlobalKey? _resolveSectionKey(String normalized) {
    return switch (normalized) {
      'account' ||
      'profile' ||
      'cloud' ||
      'backup' ||
      'sync_account' ||
      'cloud_backup' ||
      'user' ||
      'seeker' => _accountKey,

      'all' ||
      'all_settings' ||
      'settings' ||
      'reading' ||
      'scripture_reading' ||
      'study_language' ||
      'reading_language' ||
      'verse_study_language' ||
      'verse_language' ||
      'meaning_language' ||
      'layout' ||
      'verse_layout' ||
      'layer' ||
      'layers' ||
      'layer_order' ||
      'size' ||
      'font_size' ||
      'shloka_size' ||
      'verse_size' ||
      'text_size' ||
      'font' ||
      'sanskrit_font' ||
      'fonts' ||
      'typography' ||
      'audio' ||
      'voice' ||
      'chant' ||
      'chanting' ||
      'speech' ||
      'recitation' ||
      'tts' ||
      'vagdhenu' ||
      'sound' ||
      'pace' ||
      'privacy' ||
      'data' ||
      'saved' ||
      'saved_verses' ||
      'security' => _profileSettingsKey,

      'appearance' ||
      'theme' ||
      'palette' ||
      'color' ||
      'colors' ||
      'dark_mode' ||
      'light_mode' ||
      'theme_mode' ||
      'language' ||
      'app_language' ||
      'ui_language' ||
      'interface_language' ||
      'date' ||
      'date_system' ||
      'date_script' ||
      'calendar' ||
      'nepali_date' ||
      'keep_awake' ||
      'screen_awake' ||
      'awake' ||
      'notification' ||
      'notifications' ||
      'reminder' ||
      'reminders' ||
      'sync' ||
      'scripture_sync' ||
      'offline' ||
      'download' ||
      'editions' ||
      'updates' ||
      'actions' ||
      'reset' ||
      'defaults' ||
      'journey' ||
      'replay' ||
      'about' => _deviceSettingsKey,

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
      'dipti' => _developerKey,

      _ => null,
    };
  }

  /// Opens the relevant bottom-up sheet automatically when deep-linked to a
  /// specific settings section (e.g., `openSettings(section: 'ai')`).
  void _openSheetForTarget(String normalized) {
    if (!mounted) return;
    switch (normalized) {
      case 'reading' ||
          'scripture_reading' ||
          'study_language' ||
          'reading_language' ||
          'verse_study_language' ||
          'verse_language' ||
          'meaning_language' ||
          'layout' ||
          'verse_layout' ||
          'layer' ||
          'layers' ||
          'layer_order' ||
          'size' ||
          'font_size' ||
          'shloka_size' ||
          'verse_size' ||
          'text_size' ||
          'font' ||
          'sanskrit_font' ||
          'fonts' ||
          'typography':
        unawaited(showReadingSettingsSheet(context, app));
      case 'audio' ||
          'voice' ||
          'chant' ||
          'chanting' ||
          'speech' ||
          'recitation' ||
          'tts' ||
          'vagdhenu' ||
          'sound' ||
          'pace':
        unawaited(showChantingSettingsSheet(context, app));
      case 'privacy' || 'data' || 'saved' || 'saved_verses' || 'security':
        unawaited(showStudyDataPrivacySheet(context, app));
      case 'appearance' ||
          'theme' ||
          'palette' ||
          'color' ||
          'colors' ||
          'dark_mode' ||
          'light_mode' ||
          'theme_mode' ||
          'language' ||
          'app_language' ||
          'ui_language' ||
          'interface_language' ||
          'date' ||
          'date_system' ||
          'date_script' ||
          'calendar' ||
          'nepali_date' ||
          'keep_awake' ||
          'screen_awake' ||
          'awake' ||
          'actions' ||
          'reset' ||
          'defaults' ||
          'journey' ||
          'replay':
        unawaited(showDeviceAppearanceSheet(context, app));
      case 'sync' ||
          'scripture_sync' ||
          'offline' ||
          'download' ||
          'editions' ||
          'updates':
        unawaited(showOfflineScripturesSheet(context, app));
      case 'about':
        _openAboutHubSheet();
      case 'ai' ||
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
          'dipti':
        if (AtmaAiConfig.enableDeveloperSettings) {
          unawaited(showDeveloperOptionsSheet(context, app));
        }
    }
  }

  void _handleTargetSection(String target) {
    final normalized = target.toLowerCase().trim().replaceAll('-', '_');
    final key = _resolveSectionKey(normalized);

    void attemptScroll([int retriesLeft = 6]) {
      if (!mounted) return;
      final targetContext = key?.currentContext;
      if (targetContext != null && targetContext.mounted) {
        Scrollable.ensureVisible(
          targetContext,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          alignment: 0.06,
        );
        if (mounted) {
          setState(() => _highlightedKey = key);
          _highlightTimer?.cancel();
          _highlightTimer = Timer(const Duration(milliseconds: 2000), () {
            if (mounted && _highlightedKey == key) {
              setState(() => _highlightedKey = null);
            }
          });
        }
      } else if (key != null && retriesLeft > 0) {
        _scrollRetryTimer?.cancel();
        _scrollRetryTimer = Timer(const Duration(milliseconds: 60), () {
          attemptScroll(retriesLeft - 1);
        });
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (key != null) {
        _scrollRetryTimer?.cancel();
        _scrollRetryTimer = Timer(const Duration(milliseconds: 60), () {
          attemptScroll();
        });
      }
      _openSheetForTarget(normalized);
    });
  }

  Widget _highlightWrap({required GlobalKey key, required Widget child}) {
    final isTarget = _highlightedKey == key;
    return KeyedSubtree(
      key: key,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: isTarget
              ? Border.all(
                  color: Theme.of(context).colorScheme.primary,
                  width: 2.0,
                )
              : Border.all(color: Colors.transparent, width: 2.0),
          color: isTarget
              ? Theme.of(context).colorScheme.primary.withValues(alpha: .05)
              : Colors.transparent,
        ),
        child: child,
      ),
    );
  }

  Future<void> _openLogin() async {
    await Navigator.of(context).push(
      AtmaPageRoute<void>(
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
          showMessage(context, 'Profile picture updated successfully.');
        }
      },
    );
  }

  Future<void> _openEditProfileSheet() async {
    final user = auth.currentUser;
    await showGlassBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.90,
      ),
      builder: (sheetContext) => _EditProfileSheet(
        app: app,
        user: user,
        onSaved: () {
          if (!mounted) return;
          setState(() {});
          showMessage(context, 'Profile updated successfully.');
        },
      ),
    );
  }

  void _openAboutHubSheet() {
    showGlassBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.72,
      ),
      builder: (sheetCtx) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const BrandLogo(size: 36),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AtmaText(
                          'ĀtmaDīpa · आत्मदीपः',
                          translate: false,
                          style: Theme.of(sheetCtx).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        AtmaText(
                          'Version 1.0.0 · Light Yourself',
                          style: TextStyle(
                            fontSize: 12,
                            color: AtmaColors.muted(sheetCtx),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(sheetCtx).pop(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _settingsGroupCard(
                context: sheetCtx,
                child: Column(
                  children: [
                    ListTile(
                      leading: _leadingBadge(
                        sheetCtx,
                        Icons.wb_incandescent_outlined,
                      ),
                      title: const AtmaText('Mission & Heritage'),
                      subtitle: const AtmaText(
                        'Scriptural canon & offline design',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                      onTap: () {
                        Navigator.of(sheetCtx).pop();
                        _openAboutSheet();
                      },
                    ),
                    _rowDivider(sheetCtx),
                    ListTile(
                      leading: _leadingBadge(
                        sheetCtx,
                        Icons.privacy_tip_outlined,
                      ),
                      title: const AtmaText('Privacy Policy'),
                      subtitle: const AtmaText(
                        'Data protection & AI privacy',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                      onTap: () {
                        Navigator.of(sheetCtx).pop();
                        _openPrivacyPolicySheet();
                      },
                    ),
                    _rowDivider(sheetCtx),
                    ListTile(
                      leading: _leadingBadge(sheetCtx, Icons.gavel_rounded),
                      title: const AtmaText('Terms of Use & Disclaimer'),
                      subtitle: const AtmaText(
                        'Contemplative study & AI guidelines',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                      onTap: () {
                        Navigator.of(sheetCtx).pop();
                        _openTermsSheet();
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

  Widget _leadingBadge(
    BuildContext context,
    IconData icon, {
    Color? iconColor,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = iconColor ?? AtmaColors.actionGradient(context).first;
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(11),
        color: accent.withValues(alpha: isDark ? 0.16 : 0.10),
      ),
      child: Icon(icon, size: 19, color: accent),
    );
  }

  Widget _rowDivider(BuildContext context) => Divider(
    height: 1,
    indent: 66,
    endIndent: 16,
    color: AtmaColors.line(context).withValues(alpha: 0.09),
  );

  Widget _settingsGroupCard({
    required BuildContext context,
    required Widget child,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.055)
            : Colors.white.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.035),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: child,
      ),
    );
  }

  Widget _sectionHeading(
    BuildContext context, {
    required String label,
    required String scopeCaption,
    required IconData scopeIcon,
    Color? scopeColor,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = scopeColor ?? AtmaColors.muted(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 18, 6, 8),
      child: Row(
        children: [
          Expanded(
            child: AtmaText(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
                color: AtmaColors.muted(context),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: muted.withValues(alpha: isDark ? 0.14 : 0.09),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(scopeIcon, size: 11.5, color: muted),
                const SizedBox(width: 4),
                AtmaText(
                  scopeCaption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _minimalSettingRow({
    Key? key,
    required BuildContext context,
    required IconData icon,
    required String title,
    required String summary,
    bool translateSummary = true,
    Color? iconColor,
    Widget? badge,
    required VoidCallback onTap,
  }) {
    return ListTile(
      key: key,
      leading: _leadingBadge(context, icon, iconColor: iconColor),
      title: Row(
        children: [
          Flexible(
            child: AtmaText(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (badge != null) ...[const SizedBox(width: 8), badge],
        ],
      ),
      subtitle: AtmaText(
        summary,
        translate: translateSummary,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        size: 20,
        color: AtmaColors.muted(context).withValues(alpha: 0.55),
      ),
      onTap: onTap,
    );
  }

  String _themeLabel(BuildContext context) => switch (app.themeMode) {
    ThemeMode.light => context.tr('Light'),
    ThemeMode.dark => context.tr('Dark'),
    ThemeMode.system => context.tr('System'),
  };

  String _dateScriptShortLabel() =>
      app.dateScript == AppDateScript.nepali ? 'वि.सं.' : 'A.D.';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final titleStyle = _rowTitleStyle(context);
    final subtitleStyle = _rowSubtitleStyle(context);

    return Scaffold(
      appBar: PageHeader(title: widget.pageTitle, onBack: app.back),
      body: ListenableBuilder(
        listenable: Listenable.merge([
          app,
          auth,
          app.connectivity,
          app.sangha,
        ]),
        builder: (context, _) {
          final user = auth.currentUser;
          final isAuthenticated = auth.isAuthenticated;
          final isOffline = app.isOffline;
          final onlineColor = isDark ? Colors.greenAccent : Colors.green[800]!;

          final readingSummary = app.sanskritFont;
          final chantingSummary = '${app.speechEngine} · ${context.tr(app.pace)}';
          final studyDataSummary =
              '${app.savedIds.length} ${context.tr('saved')} · ${app.verseNotes.length} ${context.tr('notes')}';
          final appearanceSummary =
              '${_themeLabel(context)} · ${app.uiLanguage.labelFor(app.uiLanguage)} · ${_dateScriptShortLabel()}';

          return ListTileTheme.merge(
            titleTextStyle: titleStyle,
            subtitleTextStyle: subtitleStyle,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 2,
            ),
            minVerticalPadding: 6,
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
                      if (app.isLimitedAccessMode) ...[
                        AccessRestrictionBanner(
                          app: app,
                          showWhenOnlineGuest: false,
                        ),
                        const SizedBox(height: 8),
                      ],

                      // 1. MINIMAL SEEKER IDENTITY HEADER
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Center(
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AtmaColors.actionGradient(context)
                                        .first
                                        .withValues(alpha: 0.55),
                                    width: 2.0,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AtmaColors.actionGradient(context)
                                          .first
                                          .withValues(
                                            alpha: isDark ? 0.22 : 0.12,
                                          ),
                                      blurRadius: 16,
                                      offset: const Offset(0, 4),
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
                                  size: 92,
                                  showEditBadge: true,
                                  isOffline: isOffline,
                                  showOfflineBadge: isOffline,
                                  fallbackToEmblem: false,
                                  onTap: _openAvatarPickerDirectly,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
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
                                          fontSize: 19,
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
                                    size: 18,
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
                              const SizedBox(height: 2),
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

                      // 2. ACCOUNT & CLOUD SYNC CARD
                      _highlightWrap(
                        key: _accountKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _sectionHeading(
                              context,
                              label: 'ACCOUNT',
                              scopeCaption: isAuthenticated
                                  ? 'Cloud account'
                                  : 'Guest session',
                              scopeIcon: isAuthenticated
                                  ? Icons.cloud_done_outlined
                                  : Icons.person_outline_rounded,
                              scopeColor: isAuthenticated
                                  ? onlineColor
                                  : AtmaColors.muted(context),
                            ),
                            _settingsGroupCard(
                              context: context,
                              child: Column(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      14,
                                      12,
                                      14,
                                      12,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                              Container(
                                                width: 38,
                                                height: 38,
                                                decoration: BoxDecoration(
                                                  borderRadius:
                                                      BorderRadius.circular(11),
                                                  color:
                                                      (isAuthenticated
                                                              ? (isOffline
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
                                                      ? (isOffline
                                                            ? Icons
                                                                  .cloud_off_rounded
                                                            : Icons
                                                                  .cloud_done_rounded)
                                                      : Icons.person_outline_rounded,
                                                  color: isAuthenticated
                                                      ? (isOffline
                                                            ? AtmaColors.gold
                                                            : onlineColor)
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
                                                          ? (app.isOffline
                                                                ? 'Signed-in Account · Offline'
                                                                : 'Signed-in Account')
                                                          : (app.isOffline
                                                                ? 'Guest Mode · Offline'
                                                                : 'Guest / Offline Only'),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: titleStyle,
                                                    ),
                                                    const SizedBox(height: 2),
                                                    AtmaText(
                                                      isAuthenticated
                                                          ? (user?.email.isNotEmpty ??
                                                                    false
                                                                ? user!.email
                                                                : context.tr(
                                                                    'Cloud account',
                                                                  ))
                                                          : (app.isOffline
                                                                ? 'Offline Mode'
                                                                : 'Saved on this device'),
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
                                        const SizedBox(height: 10),
                                        SizedBox(
                                          width: double.infinity,
                                          child: isAuthenticated
                                              ? TextButton.icon(
                                                  onPressed: _confirmSignOut,
                                                  icon: const Icon(
                                                    Icons.logout_rounded,
                                                    size: 16,
                                                  ),
                                                  label: const AtmaText(
                                                    'Sign Out',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                  style: TextButton.styleFrom(
                                                    minimumSize: const Size(
                                                      0,
                                                      42,
                                                    ),
                                                    backgroundColor: theme
                                                        .colorScheme
                                                        .error
                                                        .withValues(
                                                          alpha: isDark
                                                              ? 0.16
                                                              : 0.08,
                                                        ),
                                                    foregroundColor:
                                                        theme.colorScheme.error,
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            14,
                                                          ),
                                                    ),
                                                  ),
                                                )
                                              : AtmaFilledButton.icon(
                                                  onPressed: _openLogin,
                                                  icon: const Icon(
                                                    Icons.login_rounded,
                                                    size: 17,
                                                  ),
                                                  label: const AtmaText(
                                                    'Sign In',
                                                    style: TextStyle(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                  style:
                                                      FilledButton.styleFrom(
                                                        minimumSize: const Size(
                                                          0,
                                                          40,
                                                        ),
                                                        shape: RoundedRectangleBorder(
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                12,
                                                              ),
                                                        ),
                                                      ),
                                                ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Divider(
                                    height: 1,
                                    indent: 14,
                                    endIndent: 14,
                                    color: AtmaColors.line(context)
                                        .withValues(alpha: 0.09),
                                  ),
                                  ListTile(
                                    leading: Container(
                                      width: 38,
                                      height: 38,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(11),
                                        color: AtmaColors.gold.withValues(
                                          alpha: isDark ? 0.18 : 0.12,
                                        ),
                                      ),
                                      child: const DipaIcon(size: 19),
                                    ),
                                    title: const AtmaText(
                                      'Dipa Hub',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    subtitle: const AtmaText(
                                      'Daily practice & offerings',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    trailing: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: 120,
                                      ),
                                      child: DipaBalancePill(
                                        app: app,
                                        showCount: true,
                                      ),
                                    ),
                                    onTap: () {
                                      if (app.isLimitedAccessMode) {
                                        showFeatureUnavailableSheet(
                                          context: context,
                                          app: app,
                                          feature: RestrictedFeature.dipa,
                                        );
                                        return;
                                      }
                                      app.openDipaHub();
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // 3. PROFILE SETTINGS (Synced across logins)
                      _highlightWrap(
                        key: _profileSettingsKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _sectionHeading(
                              context,
                              label: 'PROFILE SETTINGS',
                              scopeCaption: 'Synced with account',
                              scopeIcon: Icons.cloud_done_outlined,
                              scopeColor: onlineColor,
                            ),
                            _settingsGroupCard(
                              context: context,
                              child: Column(
                                children: [
                                  _minimalSettingRow(
                                    key: const ValueKey(
                                      'profile_reading_option',
                                    ),
                                    context: context,
                                    icon: Icons.auto_stories_outlined,
                                    title: 'Reading & Study',
                                    summary: readingSummary,
                                    translateSummary: false,
                                    onTap: () =>
                                        showReadingSettingsSheet(context, app),
                                  ),
                                  _rowDivider(context),
                                  _minimalSettingRow(
                                    key: const ValueKey(
                                      'profile_chanting_option',
                                    ),
                                    context: context,
                                    icon: Icons.record_voice_over_outlined,
                                    title: 'Chanting & Audio',
                                    summary: chantingSummary,
                                    translateSummary: false,
                                    onTap: () =>
                                        showChantingSettingsSheet(context, app),
                                  ),
                                  _rowDivider(context),
                                  _minimalSettingRow(
                                    key: const ValueKey(
                                      'profile_study_data_option',
                                    ),
                                    context: context,
                                    icon: Icons.verified_user_outlined,
                                    title: 'Study Data & Privacy',
                                    summary: studyDataSummary,
                                    translateSummary: false,
                                    onTap: () => showStudyDataPrivacySheet(
                                      context,
                                      app,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // 4. APP & DEVICE SETTINGS (Native to this device)
                      _highlightWrap(
                        key: _deviceSettingsKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _sectionHeading(
                              context,
                              label: 'APP & DEVICE SETTINGS',
                              scopeCaption: 'This device only',
                              scopeIcon: Icons.smartphone_rounded,
                            ),
                            _settingsGroupCard(
                              context: context,
                              child: Column(
                                children: [
                                  _minimalSettingRow(
                                    key: const ValueKey(
                                      'device_appearance_option',
                                    ),
                                    context: context,
                                    icon: Icons.palette_outlined,
                                    title: 'Appearance & Language',
                                    summary: appearanceSummary,
                                    translateSummary: false,
                                    onTap: () => showDeviceAppearanceSheet(
                                      context,
                                      app,
                                    ),
                                  ),
                                  _rowDivider(context),
                                  _minimalSettingRow(
                                    key: widget.notificationOptionKey,
                                    context: context,
                                    icon: Icons.notifications_none_rounded,
                                    title: 'Notifications & Reminders',
                                    summary: app.notificationSettings.enabled
                                        ? 'Enabled'
                                        : 'Paused',
                                    onTap: () =>
                                        NotificationSettingsPanel.showModal(
                                          context,
                                          app: app,
                                        ),
                                  ),
                                  _rowDivider(context),
                                  _minimalSettingRow(
                                    key: const ValueKey(
                                      'device_offline_scriptures_option',
                                    ),
                                    context: context,
                                    icon: Icons.download_for_offline_outlined,
                                    title: 'Offline Scriptures',
                                    summary: 'Manage editions & local storage',
                                    onTap: () => showOfflineScripturesSheet(
                                      context,
                                      app,
                                    ),
                                  ),
                                  _rowDivider(context),
                                  _minimalSettingRow(
                                    key: const ValueKey('device_about_option'),
                                    context: context,
                                    icon: Icons.info_outline_rounded,
                                    title: 'About & Legal',
                                    summary: 'ĀtmaDīpa v1.0.0 · Light Yourself',
                                    onTap: _openAboutHubSheet,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // 5. DEVELOPER OPTIONS (Clearly separated at bottom)
                      if (AtmaAiConfig.enableDeveloperSettings) ...[
                        const SizedBox(height: 10),
                        Divider(
                          height: 1,
                          color: AtmaColors.line(context).withValues(
                            alpha: 0.16,
                          ),
                        ),
                        _highlightWrap(
                          key: _developerKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _sectionHeading(
                                context,
                                label: 'DEVELOPER OPTIONS',
                                scopeCaption: 'Advanced · Local',
                                scopeIcon: Icons.code_rounded,
                                scopeColor: AtmaColors.gold,
                              ),
                              _settingsGroupCard(
                                context: context,
                                child: _minimalSettingRow(
                                  key: const ValueKey(
                                    'developer_options_option',
                                  ),
                                  context: context,
                                  icon: Icons.developer_mode_rounded,
                                  iconColor: AtmaColors.gold,
                                  title: 'Developer Options & AI',
                                  summary:
                                      '${app.selectedAiProvider.name} · ${app.aiAccessMode == AiAccessMode.diptiCredits ? context.tr('Managed') : context.tr('Custom Key')}',
                                  translateSummary: false,
                                  badge: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AtmaColors.gold.withValues(
                                        alpha: 0.16,
                                      ),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      'DEV',
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.5,
                                        color: AtmaColors.gold,
                                      ),
                                    ),
                                  ),
                                  onTap: () => showDeveloperOptionsSheet(
                                    context,
                                    app,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      if (app.persistenceError != null) ...[
                        const SizedBox(height: 14),
                        _ErrorBanner(message: app.persistenceError!),
                      ],
                      if (app.displayError != null) ...[
                        const SizedBox(height: 10),
                        _ErrorBanner(message: app.displayError!),
                      ],
                      const SizedBox(height: 20),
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

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.error.withValues(alpha: .35)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, size: 20, color: scheme.error),
          const SizedBox(width: 10),
          Expanded(
            child: AtmaText(
              message,
              style: TextStyle(
                color: scheme.onErrorContainer,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
        ],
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
    'Bhakti Sadhaka',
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
    _gender = widget.user?.gender ?? 'other';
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

  void _openPicker() {
    showAvatarPickerSheet(
      context,
      currentAvatar: _currentAvatar,
      googlePhotoUrl: widget.app.auth.googlePhotoUrl,
      facebookPhotoUrl: widget.app.auth.facebookPhotoUrl,
      onSelected: (newAvatar) {
        if (!mounted) return;
        setState(() {
          _currentAvatar = newAvatar;
        });
      },
    );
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
      age: _ageCtrl.text.trim(),
      occupation: _occupationCtrl.text.trim(),
    );
    if (widget.app.auth.isAuthenticated) {
      await widget.app.triggerCloudSync();
    }
    widget.onSaved();
  }

  InputDecoration _fieldDecoration(
    BuildContext context, {
    required String label,
    String? hint,
    IconData? icon,
    bool alignLabel = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InputDecoration(
      labelText: context.tr(label),
      hintText: hint == null ? null : context.tr(hint),
      alignLabelWithHint: alignLabel,
      prefixIcon: icon == null ? null : Icon(icon, size: 20),
      filled: true,
      fillColor: isDark
          ? Colors.white.withValues(alpha: 0.04)
          : Colors.black.withValues(alpha: 0.025),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: isDark ? Colors.white12 : Colors.black12,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: isDark ? Colors.white12 : Colors.black12,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final email = widget.app.auth.currentUser?.email.trim() ?? '';

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
          left: 20,
          right: 20,
          top: 8,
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
                    Expanded(
                      child: AtmaText(
                        'Edit Seeker Profile',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, size: 20),
                      visualDensity: VisualDensity.compact,
                      tooltip: context.tr('Close'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Center(
                  child: Column(
                    children: [
                      SeekerAvatar(
                        avatarUrl: _currentAvatar,
                        displayName: _nameCtrl.text.isNotEmpty
                            ? _nameCtrl.text
                            : (widget.user?.displayName ?? 'Seeker'),
                        gender: _gender,
                        size: 84,
                        showEditBadge: true,
                        fallbackToEmblem: false,
                        onTap: _openPicker,
                      ),
                      const SizedBox(height: 6),
                      TextButton(
                        onPressed: _openPicker,
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        child: const AtmaText('Change Photo or Emblem'),
                      ),
                      if (widget.app.auth.isAuthenticated && email.isNotEmpty)
                        AtmaText(
                          email,
                          translate: false,
                          style: TextStyle(
                            fontSize: 12,
                            color: AtmaColors.muted(context),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: _fieldDecoration(
                    context,
                    label: 'Name',
                    hint: 'e.g. Kapil Rijal',
                    icon: Icons.person_outline_rounded,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return context.tr('Please enter a name.');
                    }
                    return null;
                  },
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 14),
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  style: ButtonStyle(
                    padding: WidgetStateProperty.all(
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                  segments: const [
                    ButtonSegment(
                      value: 'male',
                      label: AtmaText('Male', maxLines: 1),
                    ),
                    ButtonSegment(
                      value: 'female',
                      label: AtmaText('Female', maxLines: 1),
                    ),
                    ButtonSegment(
                      value: 'other',
                      label: AtmaText('Other', maxLines: 1),
                    ),
                  ],
                  selected: {_gender ?? 'other'},
                  onSelectionChanged: (set) {
                    setState(() {
                      _gender = set.first;
                    });
                  },
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        key: const ValueKey('profile_age_field'),
                        controller: _ageCtrl,
                        keyboardType: TextInputType.number,
                        maxLength: 3,
                        buildCounter: (
                          _, {
                          required currentLength,
                          required isFocused,
                          maxLength,
                        }) => null,
                        decoration: _fieldDecoration(
                          context,
                          label: 'Age',
                          hint: '28',
                          icon: Icons.cake_outlined,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _occupationCtrl,
                        textCapitalization: TextCapitalization.words,
                        maxLength: 100,
                        buildCounter: (
                          _, {
                          required currentLength,
                          required isFocused,
                          maxLength,
                        }) => null,
                        decoration: _fieldDecoration(
                          context,
                          label: 'Occupation',
                          hint: 'e.g. Student, Engineer',
                          icon: Icons.work_outline_rounded,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _titleCtrl,
                  textCapitalization: TextCapitalization.words,
                  maxLength: 100,
                  buildCounter: (
                    _, {
                    required currentLength,
                    required isFocused,
                    maxLength,
                  }) => null,
                  onChanged: (_) => setState(() {}),
                  decoration: _fieldDecoration(
                    context,
                    label: 'Spiritual Focus',
                    hint: 'e.g. Advaita Sadhaka',
                    icon: Icons.self_improvement_rounded,
                  ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _suggestedTitles.map((title) {
                      final isSelected = _titleCtrl.text.trim() == title;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: AtmaText(
                            title,
                            style: TextStyle(
                              fontSize: 12,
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
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _intentCtrl,
                  maxLines: 2,
                  maxLength: 300,
                  decoration: _fieldDecoration(
                    context,
                    label: 'Personal Intent (Sankalpa)',
                    hint: 'Your inner goal or contemplative focus...',
                    alignLabel: true,
                  ),
                ),
                const SizedBox(height: 16),
                AtmaFilledButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const AtmaText('Save Profile Changes'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: () async {
                    Navigator.of(context).pop();
                    await widget.app.resetProfileSettings();
                    widget.onSaved();
                  },
                  child: AtmaText(
                    'Reset to Default',
                    style: TextStyle(
                      fontSize: 13,
                      color: AtmaColors.muted(context),
                    ),
                  ),
                ),
              ],
            ),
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
                          'Light Yourself · Version 1.0.0',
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
                      title: 'Light Yourself (आत्मदीपः)',
                      body:
                          'ĀtmaDīpa — Light Yourself — is a serene, distraction-free sanctuary for the study, chanting, and contemplation of classical Advaita Vedānta and Upaniṣadic scriptures in Sanskrit, English, Hindi, and Nepali.',
                    ),
                    _InfoSectionCard(
                      icon: Icons.menu_book_rounded,
                      title:
                          'Authentic Scriptural Canon (प्रस्थानत्रयी एवं प्रकरणग्रन्थाः)',
                      body:
                          'Explore original Devanāgarī verses, IAST transliteration, word-by-word padārtha, Ādi Śaṅkarācārya Bhāṣya insights, and contemplative inquiry across the Bhagavad Gītā, Principal Upaniṣads, Aṣṭāvakra Gītā, Vivekachūḍāmaṇi, Ātmabodha, Dṛg-Dṛśya-Viveka, and Upadeśa Sāhasrī.',
                    ),
                    _InfoSectionCard(
                      icon: Icons.offline_pin_outlined,
                      title: 'Offline-First & Cloud Synchronized',
                      body:
                          'Designed to work seamlessly without an internet connection. Your profile, bookmarks, active reading positions, and downloaded scripture editions remain available offline and synchronize securely when connected.',
                    ),
                    _InfoSectionCard(
                      icon: Icons.auto_awesome_outlined,
                      title: 'AI Ācārya & Sacred Audio',
                      body:
                          'Engage in reflective Śāstra-Vicāra (scriptural inquiry) with the AI Preceptor grounded in authentic verses, supported by natural Sanskrit & multilingual voice recitation.',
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
                      body:
                          'You can use ĀtmaDīpa completely offline as a Guest Seeker without creating an account. Your reading progress, saved verses, and preferences are stored locally on your device.',
                    ),
                    _InfoSectionCard(
                      icon: Icons.account_circle_outlined,
                      title: '2. Account, Google & Facebook Sign-In Data',
                      body:
                          'When you sign in via Google, Facebook, or Email, we receive your basic profile identifiers (name, email address, and profile photo URL). Your profile picture and seeker details are cached locally on your device so your identity remains visible even when offline.',
                    ),
                    _InfoSectionCard(
                      icon: Icons.cloud_done_outlined,
                      title: '3. Cloud Sync & Data Isolation',
                      body:
                          'Signed-in seekers have their bookmarks, reading positions, custom profile details, and Dīpa offerings synchronized via Google Cloud Firestore. Strict security rules isolate your data so no other user can read or modify your personal study records.',
                    ),
                    _InfoSectionCard(
                      icon: Icons.psychology_outlined,
                      title: '4. AI Preceptor & API Key Security',
                      body:
                          'When you ask questions to the Vedānta AI Preceptor, your prompt and the relevant verse context are sent to Google Gemini APIs to generate a response. If you configure a personal API Key, it is stored exclusively on your device and is never uploaded to our servers.',
                    ),
                    _InfoSectionCard(
                      icon: Icons.shield_outlined,
                      title: '5. No Ads, No Tracking, No Data Selling',
                      body:
                          'ĀtmaDīpa contains zero third-party advertising SDKs, zero behavioral trackers, and never sells, rents, or shares your personal or spiritual study data with marketers or data brokers.',
                    ),
                    _InfoSectionCard(
                      icon: Icons.delete_sweep_outlined,
                      title: '6. Your Control & Data Deletion',
                      body:
                          'You may sign out, clear local preferences, or update your profile at any time from the Profile screen. Signing out immediately isolates your cloud data from the active guest session.',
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
                      body:
                          'ĀtmaDīpa is provided for spiritual study, philosophical reflection, and educational exploration of classical Vedānta scriptures. It is not a substitute for professional medical, psychological, or legal advice.',
                    ),
                    _InfoSectionCard(
                      icon: Icons.smart_toy_outlined,
                      title: '2. AI Ācārya Guidance Disclaimer',
                      body:
                          'Responses from the Vedānta AI Preceptor are generated by artificial intelligence grounded in scriptural context. Seekers are encouraged to verify subtle philosophical points directly against original Sanskrit verses and traditional commentaries (Bhāṣyas).',
                    ),
                    _InfoSectionCard(
                      icon: Icons.local_fire_department_outlined,
                      title: '3. Dīpa Offerings & Dīpti Credits',
                      body:
                          'Dīpa flames and Dīpti credits within the app are virtual contemplative tokens earned through daily practice and study to support AI inquiry. They hold no monetary or cash redemption value.',
                    ),
                    _InfoSectionCard(
                      icon: Icons.copyright_rounded,
                      title: '4. Classical Texts & Attribution',
                      body:
                          'Original Sanskrit root texts (Mūla Ślokas) belong to the timeless public heritage of Sanātana Dharma. Curated translations, structural pedagogy, and application design are part of ĀtmaDīpa.',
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
