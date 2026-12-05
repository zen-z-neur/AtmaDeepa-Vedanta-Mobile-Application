import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../ui_components.dart';
import 'ai_settings_panel.dart';
import 'scripture_sync_card.dart';
import 'voice_engine_settings.dart';

/// Indicates whether a settings sheet applies to the signed-in Profile
/// (synced across devices), this Device only, or Developer options.
enum SettingsScope { profile, device, developer }

/// Shared bottom-up glass overlay frame for all settings sheets.
/// Ensures consistent header, scope badge, drag/scroll handling, SafeArea,
/// and keyboard inset padding so overlays never overflow on small screens.
Future<void> _showSettingsSheet({
  required BuildContext context,
  required AppController app,
  required IconData icon,
  required String title,
  required SettingsScope scope,
  required Widget Function(BuildContext sheetContext) builder,
  double maxHeightFactor = 0.88,
}) {
  return showGlassBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * maxHeightFactor,
    ),
    builder: (sheetCtx) => SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetCtx).bottom,
        ),
        child: ListenableBuilder(
          listenable: Listenable.merge([app, app.auth, app.syncService]),
          builder: (ctx, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 12, 10),
                child: Row(
                  children: [
                    _SheetIconBadge(icon: icon, scope: scope),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AtmaText(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(ctx).textTheme.titleMedium
                                ?.copyWith(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: 2),
                          _ScopePill(scope: scope),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded, size: 20),
                      tooltip: ctx.tr('Close'),
                    ),
                  ],
                ),
              ),
              Divider(
                height: 1,
                color: AtmaColors.line(ctx).withValues(alpha: 0.14),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  child: builder(ctx),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _SheetIconBadge extends StatelessWidget {
  const _SheetIconBadge({required this.icon, required this.scope});

  final IconData icon;
  final SettingsScope scope;

  @override
  Widget build(BuildContext context) {
    final accent = scope == SettingsScope.developer
        ? AtmaColors.touchUp(context)
        : AtmaColors.accent(context);
    return Icon(icon, size: AtmaTokens.iconLg, color: accent);
  }
}

class _ScopePill extends StatelessWidget {
  const _ScopePill({required this.scope});

  final SettingsScope scope;

  @override
  Widget build(BuildContext context) {
    final (label, icon, color) = switch (scope) {
      SettingsScope.profile => (
        'Synced with your account',
        Icons.cloud_done_outlined,
        AtmaColors.accent(context),
      ),
      SettingsScope.device => (
        'Native to this device',
        Icons.smartphone_rounded,
        AtmaColors.muted(context),
      ),
      SettingsScope.developer => (
        'Developer · This device only',
        Icons.code_rounded,
        AtmaColors.touchUp(context),
      ),
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: AtmaText(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

Widget _sheetCard(BuildContext context, {required Widget child}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return Container(
    decoration: BoxDecoration(
      color: isDark ? AtmaColors.surfaceDark : AtmaColors.surfaceLight,
      borderRadius: BorderRadius.circular(AtmaTokens.radiusLg),
    ),
    child: Material(
      color: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AtmaTokens.radiusLg),
      ),
      child: child,
    ),
  );
}

Future<void> _confirmAction(
  BuildContext context,
  AppController app, {
  required String title,
  required String message,
  required VoidCallback onConfirm,
  String confirmLabel = 'Proceed',
}) {
  return showGlassDialog<void>(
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
            showMessage(context, 'Preferences updated');
          },
          child: AtmaText(confirmLabel),
        ),
      ],
    ),
  );
}

// =============================================================================
// 1. PROFILE SETTINGS SHEETS (Carried across logins via Cloud Sync)
// =============================================================================

/// Reading & Study Preferences (Verse Study Language, Sanskrit Font, Size, Layout).
Future<void> showReadingSettingsSheet(
  BuildContext context,
  AppController app,
) {
  return _showSettingsSheet(
    context: context,
    app: app,
    icon: Icons.auto_stories_outlined,
    title: 'Reading & Study',
    scope: SettingsScope.profile,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      final titleStyle = theme.textTheme.titleSmall?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
      );
      final subtitleStyle = TextStyle(
        fontSize: 12,
        color: AtmaColors.muted(ctx),
      );
      final sizeLabel = app.fontScale < .95
          ? 'Small · लघु'
          : app.fontScale > 1.1
          ? 'Large · दीर्घ'
          : 'Medium · मध्यम';

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sheetCard(
            ctx,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.font_download_outlined, size: 20),
                  title: AtmaText('Sanskrit Verse Font', style: titleStyle),
                  subtitle: AtmaText(
                    app.sanskritFont,
                    translate: false,
                    style: subtitleStyle,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                  onTap: () => showSanskritFontPicker(ctx, app),
                ),
                Divider(
                  height: 1,
                  indent: 52,
                  endIndent: 16,
                  color: AtmaColors.line(ctx).withValues(alpha: 0.14),
                ),
                ListTile(
                  leading: const Icon(Icons.format_size_rounded, size: 20),
                  title: AtmaText('Sanskrit Verse Font Size', style: titleStyle),
                  subtitle: AtmaText(sizeLabel, style: subtitleStyle),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                  onTap: () => showSizePicker(ctx, app),
                ),
                Divider(
                  height: 1,
                  indent: 52,
                  endIndent: 16,
                  color: AtmaColors.line(ctx).withValues(alpha: 0.14),
                ),
                ListTile(
                  leading: const Icon(Icons.tune_rounded, size: 20),
                  title: AtmaText('Verse Layout', style: titleStyle),
                  subtitle: AtmaText(
                    'Reorder and toggle verse sections',
                    style: subtitleStyle,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                  onTap: () => showLayerEditor(ctx, app),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

/// Chanting Voice & Audio Preferences (Voice Engine, Reciter, Pace, Tanpura).
Future<void> showChantingSettingsSheet(
  BuildContext context,
  AppController app,
) {
  return _showSettingsSheet(
    context: context,
    app: app,
    icon: Icons.record_voice_over_outlined,
    title: 'Chanting & Audio',
    scope: SettingsScope.profile,
    builder: (ctx) => VoiceEngineSettingsPanel(app: app, compact: true),
  );
}

/// Personal Study Data, Privacy & Profile Resets.
Future<void> showStudyDataPrivacySheet(
  BuildContext context,
  AppController app,
) {
  return _showSettingsSheet(
    context: context,
    app: app,
    icon: Icons.verified_user_outlined,
    title: 'Study Data & Privacy',
    scope: SettingsScope.profile,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      final titleStyle = theme.textTheme.titleSmall?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
      );
      final subtitleStyle = TextStyle(
        fontSize: 12,
        color: AtmaColors.muted(ctx),
      );
      final divider = Divider(
        height: 1,
        indent: 52,
        endIndent: 16,
        color: AtmaColors.line(ctx).withValues(alpha: 0.14),
      );

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sheetCard(
            ctx,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.bookmark_added_outlined, size: 20),
                  title: AtmaText('Saved Verses', style: titleStyle),
                  subtitle: AtmaText(
                    '${app.savedIds.length} saved verses',
                    style: subtitleStyle,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (app.savedIds.isNotEmpty)
                        TextButton(
                          onPressed: () => _confirmAction(
                            ctx,
                            app,
                            title: 'Clear saved verses?',
                            message:
                                'Remove all saved verses from your account? Scripture content and reading preferences are kept.',
                            onConfirm: () => app.savedIds.clear(),
                          ),
                          child: const AtmaText('Clear'),
                        ),
                      const Icon(Icons.chevron_right_rounded, size: 20),
                    ],
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    app.go(Destination.saved);
                  },
                ),
                divider,
                ListTile(
                  leading: const Icon(Icons.menu_book_outlined, size: 20),
                  title: AtmaText('Active Reading Places', style: titleStyle),
                  subtitle: AtmaText(
                    '${app.positions.length} scriptures · ${app.verseNotes.length} notes',
                    style: subtitleStyle,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    app.resumeReading();
                  },
                ),
                divider,
                ListTile(
                  leading: const Icon(Icons.lock_outline_rounded, size: 20),
                  title: AtmaText(
                    'Zero-Knowledge Personal Study',
                    style: titleStyle,
                  ),
                  subtitle: AtmaText(
                    'Bookmarks, notes, and profile data are private to your account and never shared.',
                    style: subtitleStyle,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _sheetCard(
            ctx,
            child: Column(
              children: [
                ListTile(
                  key: const ValueKey('profile_reset_profile_settings_button'),
                  leading: const Icon(Icons.person_off_outlined, size: 20),
                  title: AtmaText(
                    'Reset Profile Details',
                    style: titleStyle,
                  ),
                  subtitle: AtmaText(
                    'Reset seeker title, intent, avatar, age, and occupation.',
                    style: subtitleStyle,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                  onTap: () => _confirmAction(
                    ctx,
                    app,
                    title: 'Reset Profile Settings to Default?',
                    message:
                        'This resets your custom seeker title, spiritual intent, avatar, age, and occupation to default values. Your saved verses and notes are kept.',
                    onConfirm: () => unawaited(app.resetProfileSettings()),
                  ),
                ),
                divider,
                ListTile(
                  leading: const Icon(
                    Icons.cleaning_services_outlined,
                    size: 20,
                  ),
                  title: AtmaText(
                    'Clear Reading Progress & Notes',
                    style: titleStyle,
                  ),
                  subtitle: AtmaText(
                    'Remove active reading positions and personal verse notes.',
                    style: subtitleStyle,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                  onTap: () => _confirmAction(
                    ctx,
                    app,
                    title: 'Clear Reading Progress & Notes?',
                    message:
                        'Clear active scripture reading places and personal verse notes?',
                    onConfirm: app.clearReadingProgressAndNotes,
                  ),
                ),
              ],
            ),
          ),
          if (app.auth.isAuthenticated) ...[
            const SizedBox(height: 12),
            _sheetCard(
              ctx,
              child: Theme(
                data: theme.copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  key: const ValueKey('account_session_disclosure'),
                  initiallyExpanded: false,
                  tilePadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 2,
                  ),
                  childrenPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.manage_accounts_outlined,
                    size: 19,
                    color: AtmaColors.muted(ctx),
                  ),
                  title: AtmaText(
                    'Account & Session',
                    style: titleStyle?.copyWith(
                      fontSize: 13.5,
                      color: AtmaColors.muted(ctx),
                    ),
                  ),
                  subtitle: AtmaText(
                    'Session & permanent account deletion',
                    style: subtitleStyle.copyWith(fontSize: 11.5),
                  ),
                  iconColor: AtmaColors.muted(ctx),
                  collapsedIconColor: AtmaColors.muted(ctx),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                      child: Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.06,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.spa_outlined,
                              size: 17,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: AtmaText(
                                'Staying signed in keeps your daily Sadhana streak, Dipa offerings, personal verse notes, and Sangha circles synced automatically.',
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.4,
                                  color: theme.colorScheme.onSurface.withValues(
                                    alpha: 0.82,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    ListTile(
                      key: const ValueKey('profile_sign_out_button'),
                      dense: true,
                      leading: Icon(
                        Icons.logout_rounded,
                        size: 18,
                        color: AtmaColors.muted(ctx),
                      ),
                      title: AtmaText(
                        'Sign out of this device',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AtmaColors.muted(ctx),
                        ),
                      ),
                      onTap: () => _confirmSignOutWithRetention(ctx, app),
                    ),
                    divider,
                    ListTile(
                      key: const ValueKey('delete_account_permanently_button'),
                      leading: Icon(
                        Icons.delete_forever_outlined,
                        size: 20,
                        color: theme.colorScheme.error,
                      ),
                      title: AtmaText(
                        'Delete Account Permanently',
                        style: titleStyle?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                      subtitle: AtmaText(
                        'Permanently erase your account, cloud data, and Sangha profile.',
                        style: subtitleStyle,
                      ),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: theme.colorScheme.error,
                      ),
                      onTap: () => _confirmDeleteAccountPermanently(ctx, app),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      );
    },
  );
}

Future<void> _confirmSignOutWithRetention(
  BuildContext sheetContext,
  AppController app,
) async {
  final signOutConfirmed = await showGlassDialog<bool>(
    context: sheetContext,
    builder: (dialogCtx) => AlertDialog(
      title: const AtmaText('Stay in your sanctuary?'),
      content: const AtmaText(
        'Signing out pauses cloud sync on this device. Your Sadhana streak, Dipa offerings, and personal notes remain safe—staying signed in keeps your daily practice seamless.',
      ),
      actions: [
        TextButton(
          key: const ValueKey('confirm_sign_out_button'),
          onPressed: () => Navigator.of(dialogCtx).pop(true),
          child: AtmaText(
            'Sign Out Anyway',
            style: TextStyle(
              color: AtmaColors.muted(dialogCtx),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        AtmaFilledButton(
          key: const ValueKey('stay_signed_in_button'),
          onPressed: () => Navigator.of(dialogCtx).pop(false),
          child: const AtmaText('Stay Signed In'),
        ),
      ],
    ),
  );

  if (signOutConfirmed != true || !sheetContext.mounted) return;

  showGlassDialog<void>(
    context: sheetContext,
    barrierDismissible: false,
    builder: (_) => const PopScope(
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
      Future<void>.delayed(const Duration(milliseconds: 500)),
    ]);
  } finally {
    if (sheetContext.mounted) {
      final rootNav = Navigator.of(sheetContext, rootNavigator: true);
      if (rootNav.canPop()) {
        rootNav.pop();
      }
      final sheetNav = Navigator.of(sheetContext);
      if (sheetNav.canPop()) {
        sheetNav.pop();
      }
    }
  }
}

Future<void> _confirmDeleteAccountPermanently(
  BuildContext sheetContext,
  AppController app,
) async {
  final confirmController = TextEditingController();
  var busy = false;
  String? errorText;

  try {
    final deleted = await showGlassDialog<bool>(
      context: sheetContext,
      barrierDismissible: false,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final typedDelete =
              confirmController.text.trim().toUpperCase() == 'DELETE';
          final errorColor = Theme.of(ctx).colorScheme.error;

          Future<void> handleDelete() async {
            if (!typedDelete || busy) return;
            setDialogState(() {
              busy = true;
              errorText = null;
            });
            try {
              await app.deleteAccount();
              if (ctx.mounted) Navigator.of(ctx).pop(true);
            } on FirebaseAuthException catch (e) {
              if (e.code == 'requires-recent-login' && ctx.mounted) {
                final password = await _promptReauthPasswordDialog(ctx);
                if (password == null || password.isEmpty) {
                  if (ctx.mounted) {
                    setDialogState(() {
                      busy = false;
                      errorText =
                          'Re-authentication is required before deleting your account.';
                    });
                  }
                  return;
                }
                try {
                  await app.deleteAccount(password: password);
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (innerError) {
                  if (ctx.mounted) {
                    setDialogState(() {
                      busy = false;
                      errorText =
                          'Could not verify credentials ($innerError). Try again.';
                    });
                  }
                }
              } else if (ctx.mounted) {
                setDialogState(() {
                  busy = false;
                  errorText =
                      e.message ??
                      'Could not delete account right now. Please try again.';
                });
              }
            } catch (e) {
              if (ctx.mounted) {
                setDialogState(() {
                  busy = false;
                  errorText = 'Could not delete account: $e';
                });
              }
            }
          }

          return AlertDialog(
            key: const ValueKey('delete_account_dialog'),
            title: Row(
              children: [
                Icon(Icons.delete_forever_outlined, color: errorColor),
                const SizedBox(width: 8),
                const Expanded(
                  child: AtmaText('Delete Account Permanently?'),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AtmaText(
                    'This permanently erases your AtmaDeepa account, synced bookmarks, verse notes, Dipa balance, and Sangha profile. This action cannot be undone.',
                    style: TextStyle(height: 1.45),
                  ),
                  const SizedBox(height: 12),
                  const AtmaText(
                    'Type DELETE to confirm permanent deletion:',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    key: const ValueKey('delete_account_confirm_input'),
                    controller: confirmController,
                    enabled: !busy,
                    autocorrect: false,
                    textCapitalization: TextCapitalization.characters,
                    onChanged: (_) => setDialogState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'DELETE',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (errorText != null) ...[
                    const SizedBox(height: 8),
                    AtmaText(
                      errorText!,
                      style: TextStyle(fontSize: 12, color: errorColor),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: busy ? null : () => Navigator.of(ctx).pop(false),
                child: const AtmaText('Cancel'),
              ),
              FilledButton(
                key: const ValueKey('confirm_delete_account_button'),
                style: FilledButton.styleFrom(
                  backgroundColor: errorColor,
                  foregroundColor: Theme.of(ctx).colorScheme.onError,
                ),
                onPressed: (!typedDelete || busy) ? null : handleDelete,
                child: AtmaText(busy ? 'Deleting…' : 'Delete Permanently'),
              ),
            ],
          );
        },
      ),
    );

    if (deleted == true && sheetContext.mounted) {
      final nav = Navigator.of(sheetContext);
      if (nav.canPop()) {
        nav.pop();
      }
      showMessage(
        sheetContext,
        'Your account and synced data have been permanently deleted.',
      );
    }
  } finally {
    // Controller intentionally not disposed: the dialog's exit animation still
    // references it after the route future completes.
  }
}

Future<String?> _promptReauthPasswordDialog(BuildContext context) async {
  final controller = TextEditingController();
  try {
    return await showGlassDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const AtmaText('Confirm Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AtmaText(
              'For your security, enter your account password to complete permanent deletion.',
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey('delete_account_password_input'),
              controller: controller,
              obscureText: true,
              decoration: const InputDecoration(
                hintText: 'Password',
                isDense: true,
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(null),
            child: const AtmaText('Cancel'),
          ),
          AtmaFilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: const AtmaText('Continue'),
          ),
        ],
      ),
    );
  } finally {
    // See note above: avoid disposing while the exit animation runs.
  }
}

// =============================================================================
// 2. APP & DEVICE SETTINGS SHEETS (Native to this device)
// =============================================================================

/// Device Appearance, Interface Language, Calendar System, Keep Awake, and Device Resets.
Future<void> showDeviceAppearanceSheet(
  BuildContext context,
  AppController app,
) {
  return _showSettingsSheet(
    context: context,
    app: app,
    icon: Icons.palette_outlined,
    title: 'Appearance & Language',
    scope: SettingsScope.device,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      final titleStyle = theme.textTheme.titleSmall?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
      );
      final subtitleStyle = TextStyle(
        fontSize: 12,
        color: AtmaColors.muted(ctx),
      );
      final divider = Divider(
        height: 1,
        color: AtmaColors.line(ctx).withValues(alpha: 0.14),
      );

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sheetCard(
            ctx,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AtmaText('Color Theme', style: titleStyle),
                  const SizedBox(height: 3),
                  AtmaText(
                    'Sacred Parchment, Temple Night, or your device theme.',
                    style: subtitleStyle,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      for (final (mode, titleKey, iconData) in const [
                        (ThemeMode.light, 'Light', Icons.light_mode_rounded),
                        (ThemeMode.dark, 'Dark', Icons.dark_mode_rounded),
                        (
                          ThemeMode.system,
                          'System',
                          Icons.brightness_auto_rounded,
                        ),
                      ]) ...[
                        Expanded(
                          child: _ThemeSelectionChip(
                            label: ctx.tr(titleKey),
                            icon: iconData,
                            isSelected: app.themeMode == mode,
                            onTap: () => app.setTheme(mode),
                          ),
                        ),
                        if (mode != ThemeMode.system) const SizedBox(width: 8),
                      ],
                    ],
                  ),
                  const SizedBox(height: 14),
                  divider,
                  const SizedBox(height: 14),
                  AtmaText('App language', style: titleStyle),
                  const SizedBox(height: 3),
                  AtmaText(
                    'Interface display language on this device.',
                    style: subtitleStyle,
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<AppLanguage>(
                      showSelectedIcon: false,
                      segments: [
                        for (final lang in AppLanguage.values)
                          ButtonSegment(
                            value: lang,
                            label: AtmaText(
                              lang.labelFor(app.uiLanguage),
                              translate: false,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      selected: {app.uiLanguage},
                      onSelectionChanged: (v) => app.setUiLanguage(v.single),
                    ),
                  ),
                  const SizedBox(height: 14),
                  divider,
                  const SizedBox(height: 14),
                  AtmaText('Date & Calendar System', style: titleStyle),
                  const SizedBox(height: 3),
                  AtmaText(
                    'Bikram Sambat (Nepali) or Gregorian (English) dates.',
                    style: subtitleStyle,
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<AppDateScript>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: AppDateScript.nepali,
                          label: AtmaText(
                            'नेपाली (वि.सं.)',
                            translate: false,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        ButtonSegment(
                          value: AppDateScript.english,
                          label: AtmaText(
                            'English (A.D.)',
                            translate: false,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      selected: {app.dateScript},
                      onSelectionChanged: (v) => app.setDateScript(v.single),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          _sheetCard(
            ctx,
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  secondary: const Icon(
                    Icons.screen_lock_portrait_outlined,
                    size: 20,
                  ),
                  title: AtmaText('Keep Screen Awake', style: titleStyle),
                  subtitle: AtmaText(
                    'Prevent display sleep while reading on this device.',
                    style: subtitleStyle,
                  ),
                  value: app.keepAwake,
                  onChanged: app.setKeepAwake,
                ),
                Divider(
                  height: 1,
                  indent: 52,
                  endIndent: 16,
                  color: AtmaColors.line(ctx).withValues(alpha: 0.14),
                ),
                ListTile(
                  leading: const Icon(Icons.restart_alt_rounded, size: 20),
                  title: AtmaText(
                    'Restore Appearance & Audio Defaults',
                    style: titleStyle,
                  ),
                  subtitle: AtmaText(
                    'Reset theme, font, verse layout, and chanting defaults.',
                    style: subtitleStyle,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                  onTap: () => _confirmAction(
                    ctx,
                    app,
                    title: 'Restore default preferences?',
                    message:
                        'Reset theme, verse size, text layers, voice and screen-awake settings?',
                    onConfirm: app.resetAppearance,
                  ),
                ),
                Divider(
                  height: 1,
                  indent: 52,
                  endIndent: 16,
                  color: AtmaColors.line(ctx).withValues(alpha: 0.14),
                ),
                ListTile(
                  leading: const Icon(Icons.explore_outlined, size: 20),
                  title: AtmaText(
                    'Replay Spiritual Journey',
                    style: titleStyle,
                  ),
                  subtitle: AtmaText(
                    'Revisit the welcome introduction on this device.',
                    style: subtitleStyle,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    app.replayJourney();
                  },
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

/// Offline Scriptures & Local Storage Manager (properly scrollable & bounded).
Future<void> showOfflineScripturesSheet(
  BuildContext context,
  AppController app,
) {
  return _showSettingsSheet(
    context: context,
    app: app,
    icon: Icons.download_for_offline_outlined,
    title: 'Offline Scriptures',
    scope: SettingsScope.device,
    builder: (ctx) => ScriptureSyncCard(app: app, detailed: true),
  );
}

// =============================================================================
// 3. DEVELOPER OPTIONS SHEET (Clearly separated, gated by enableDeveloperSettings)
// =============================================================================

/// Developer Options & AI Configuration (Providers, API Keys, Vāgdhenu Host, Dev Tools).
Future<void> showDeveloperOptionsSheet(
  BuildContext context,
  AppController app,
) {
  return _showSettingsSheet(
    context: context,
    app: app,
    icon: Icons.developer_mode_rounded,
    title: 'Developer Options & AI',
    scope: SettingsScope.developer,
    maxHeightFactor: 0.92,
    builder: (ctx) => AiSettingsPanel(app: app),
  );
}

class _ThemeSelectionChip extends StatelessWidget {
  const _ThemeSelectionChip({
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
    final selectedBg = AtmaColors.actionColors[theme.brightness]!.first;

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$label theme',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        constraints: const BoxConstraints(minHeight: 46),
        decoration: BoxDecoration(
          color: isSelected ? selectedBg : AtmaColors.subtleSurface(context),
          borderRadius: BorderRadius.circular(AtmaTokens.radiusMd),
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
                    size: 17,
                    color: isSelected
                        ? AtmaColors.onAction
                        : AtmaColors.muted(context),
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected
                            ? AtmaColors.onAction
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

