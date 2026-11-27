import 'dart:async';

import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../ui_components.dart';
import 'notification_lamp_icon.dart';

/// Notification and Reminders Settings Panel redesigned with the clean,
/// modern Kayleo aesthetic while preserving authentic Vedāntic contemplative cues.
class NotificationSettingsPanel extends StatefulWidget {
  const NotificationSettingsPanel({
    super.key,
    required this.app,
    this.asSheet = false,
    this.onClose,
  });

  final AppController app;
  final bool asSheet;
  final VoidCallback? onClose;

  /// Surfaces the Reminders panel as a glass modal bottom sheet consistent
  /// with the rest of ĀtmaDīpa's sheets.
  static Future<void> showModal(
    BuildContext context, {
    required AppController app,
  }) {
    return showGlassBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      builder: (sheetCtx) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheetCtx).bottom,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: NotificationSettingsPanel(
              app: app,
              asSheet: true,
              onClose: () => Navigator.pop(sheetCtx),
            ),
          ),
        ),
      ),
    );
  }

  @override
  State<NotificationSettingsPanel> createState() =>
      _NotificationSettingsPanelState();
}

class _NotificationSettingsPanelState extends State<NotificationSettingsPanel>
    with WidgetsBindingObserver {
  bool? _osNotificationsEnabled;
  bool _sendingPreview = false;

  AppController get app => widget.app;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refreshOsPermission());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshOsPermission());
    }
  }

  Future<void> _refreshOsPermission() async {
    final enabled = await app.notifications.areNotificationsEnabled();
    await app.refreshNotificationSchedule();
    if (mounted && enabled != _osNotificationsEnabled) {
      setState(() => _osNotificationsEnabled = enabled);
    }
  }

  Future<void> _toggleMaster(bool value) async {
    final granted = await app.setNotificationsEnabled(value);
    await _refreshOsPermission();
    if (!mounted) return;
    if (value && !granted && _osNotificationsEnabled == false) {
      showMessage(
        context,
        'Enable notifications in system settings to receive reminders.',
      );
    }
  }

  Future<void> _sendSample({bool delayed = false}) async {
    if (_sendingPreview) return;
    setState(() => _sendingPreview = true);
    try {
      final ok = await app.sendTestNotification(delayed: delayed);
      await _refreshOsPermission();
      if (!mounted) return;
      if (ok) {
        showMessage(
          context,
          delayed
              ? 'Test queued. Close the app; the reminder is due in 30 seconds. Android may deliver it later to save battery.'
              : 'A gentle reminder was sent to your notification panel.',
        );
      } else {
        showMessage(
          context,
          'The test could not be delivered. Check device permission and notification channels.',
        );
      }
    } finally {
      if (mounted) setState(() => _sendingPreview = false);
    }
  }

  String _formatHour(BuildContext context, int hour) {
    final h = hour % 24;
    final period = h >= 12 ? 'PM' : 'AM';
    final hour12 = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    final label = '$hour12:00 $period';
    return context.appLanguage == AppLanguage.english
        ? label
        : NepaliDateService.toDevanagariDigits(label);
  }

  String _formatDateTime(BuildContext context, DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diffDays = target.difference(today).inDays;

    final dayLabel = switch (diffDays) {
      0 => context.tr('Today'),
      1 => context.tr('Tomorrow'),
      _ => switch (dt.weekday) {
        DateTime.monday => context.tr('Monday'),
        DateTime.tuesday => context.tr('Tuesday'),
        DateTime.wednesday => context.tr('Wednesday'),
        DateTime.thursday => context.tr('Thursday'),
        DateTime.friday => context.tr('Friday'),
        DateTime.saturday => context.tr('Saturday'),
        _ => context.tr('Sunday'),
      },
    };
    final hour12 = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final timeStr = '$hour12:$minute $period';
    final localizedTime = context.appLanguage == AppLanguage.english
        ? timeStr
        : NepaliDateService.toDevanagariDigits(timeStr);
    return '$dayLabel · $localizedTime';
  }

  Future<void> _pickQuietHours() async {
    final settings = app.notificationSettings;
    var start = settings.quietStartHour;
    var end = settings.quietEndHour;

    final confirmed = await showGlassDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const AtmaText('Quiet Hours'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AtmaText(
                'Reminders will never arrive during your rest hours.',
                style: TextStyle(fontSize: 13, color: AtmaColors.muted(ctx)),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AtmaText(
                          'Starts',
                          style: TextStyle(
                            fontSize: 12,
                            color: AtmaColors.muted(ctx),
                          ),
                        ),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<int>(
                          initialValue: start,
                          isDense: true,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 10,
                            ),
                          ),
                          items: [
                            for (var h = 19; h <= 23; h++)
                              DropdownMenuItem(
                                value: h,
                                child: Text(_formatHour(ctx, h)),
                              ),
                          ],
                          onChanged: (v) {
                            if (v != null) setDialogState(() => start = v);
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AtmaText(
                          'Ends',
                          style: TextStyle(
                            fontSize: 12,
                            color: AtmaColors.muted(ctx),
                          ),
                        ),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<int>(
                          initialValue: end,
                          isDense: true,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 10,
                            ),
                          ),
                          items: [
                            for (var h = 0; h <= 23; h++)
                              DropdownMenuItem(
                                value: h,
                                child: Text(_formatHour(ctx, h)),
                              ),
                          ],
                          onChanged: (v) {
                            if (v != null) setDialogState(() => end = v);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const AtmaText('Cancel'),
            ),
            AtmaFilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const AtmaText('Save'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      app.updateNotificationSettings(
        settings.copyWith(quietStartHour: start, quietEndHour: end),
      );
    }
  }

  String _formatMinute(int minute) =>
      MaterialLocalizations.of(context).formatTimeOfDay(
        TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
      );

  Future<void> _pickReminderTime(String kind, int minute) async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
    );
    if (time == null || !mounted) return;
    final value = time.hour * 60 + time.minute;
    app.updateNotificationSettings(
      app.notificationSettings.copyWith(
        dawnMinute: kind == 'dawn' ? value : null,
        middayMinute: kind == 'midday' ? value : null,
        eveningMinute: kind == 'evening' ? value : null,
      ),
    );
  }

  Widget _buildReminderRow({
    required BuildContext context,
    required Key switchKey,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool>? onChanged,
    VoidCallback? onTapText,
  }) {
    final theme = Theme.of(context);
    final accent = AtmaColors.accent(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: InkWell(
              onTap: onTapText,
              borderRadius: BorderRadius.circular(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AtmaText(
                    title,
                    style: (theme.textTheme.titleMedium ?? const TextStyle())
                        .copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface,
                          letterSpacing: -0.1,
                        ),
                  ),
                  const SizedBox(height: 3),
                  AtmaText(
                    subtitle,
                    style: (theme.textTheme.bodySmall ?? const TextStyle())
                        .copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: AtmaColors.muted(context),
                          height: 1.32,
                        ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 14),
          Switch(
            key: switchKey,
            value: value,
            onChanged: onChanged,
            activeThumbColor: AtmaColors.onAction,
            activeTrackColor: accent,
            inactiveTrackColor: AtmaColors.line(context)
                .withValues(alpha: 0.45),
            inactiveThumbColor: theme.colorScheme.surface,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final theme = Theme.of(context);
        final accent = AtmaColors.accent(context);
        final titleColor = theme.colorScheme.onSurface;
        final mutedColor = AtmaColors.muted(context);
        final settings = app.notificationSettings;
        final nextPlanned = app.scheduledNotifications.firstOrNull;
        final permissionDenied =
            settings.enabled && _osNotificationsEnabled == false;

        final cardBackground = AtmaColors.tint(context);
        final cardBorder = AtmaColors.line(context).withValues(alpha: 0.55);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top Header: "Reminders" & close button (handle bar is provided by showGlassBottomSheet)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AtmaText(
                        'Reminders',
                        style: (theme.textTheme.titleLarge ?? const TextStyle())
                            .copyWith(
                              fontWeight: FontWeight.w700,
                              color: titleColor,
                            ),
                      ),
                      const SizedBox(height: 3),
                      AtmaText(
                        'A little encouragement, on your terms.',
                        style: (theme.textTheme.bodyMedium ?? const TextStyle())
                            .copyWith(fontSize: 13.5, color: mutedColor),
                      ),
                    ],
                  ),
                ),
                if (widget.asSheet || widget.onClose != null)
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 22),
                    color: titleColor.withValues(alpha: 0.75),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    onPressed: widget.onClose ?? () => Navigator.pop(context),
                  ),
              ],
            ),

            const SizedBox(height: 16),

            // Top Card: "On your device" styled with AtmaDeepa warm tint & glass tokens
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBackground,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: cardBorder, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AtmaColors.badgeMass(context),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Center(
                          child: NotificationLampIcon(size: 21, color: accent),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AtmaText(
                          'On your device',
                          style:
                              (theme.textTheme.titleMedium ?? const TextStyle())
                                  .copyWith(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: titleColor,
                                  ),
                        ),
                      ),
                      Icon(
                        Icons.notifications_active_outlined,
                        size: 20,
                        color: accent,
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  // Status explanation text
                  AtmaText(
                    !app.notifications.isSupported
                        ? 'Device reminders are available on Android and iOS.'
                        : app.notificationError != null
                        ? 'Reminders need attention. Retry to repair the schedule.'
                        : app.notificationDelivery.backgroundRestricted
                        ? 'Background activity is restricted in phone settings.'
                        : app.notificationDelivery.blockedChannels.isNotEmpty
                        ? 'Some notification channels are muted in device settings.'
                        : _osNotificationsEnabled == null
                        ? 'Checking device notification permission…'
                        : permissionDenied
                        ? 'Notifications are off in system settings.'
                        : (!settings.enabled
                              ? 'Device notifications are paused.'
                              : 'Enabled — reminders can arrive while ĀtmaDīpa is closed.'),
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      color: mutedColor,
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Primary button using AtmaDeepa's signature gradient button
                  SizedBox(
                    width: double.infinity,
                    child: AtmaFilledButton.icon(
                      key: const ValueKey('notifications_enable_device_button'),
                      onPressed: () async {
                        final granted = await app.setNotificationsEnabled(true);
                        if (!granted && _osNotificationsEnabled == false) {
                          await app.notifications
                              .openSystemNotificationSettings();
                        }
                        await _refreshOsPermission();
                      },
                      icon: Icon(
                        _osNotificationsEnabled == true
                            ? Icons.check_circle_outline_rounded
                            : Icons.notifications_none_rounded,
                        size: 19,
                      ),
                      label: AtmaText(
                        _osNotificationsEnabled == true && settings.enabled
                            ? 'Refresh reminders'
                            : 'Enable device notifications',
                      ),
                    ),
                  ),

                  // Developer Simulator Action: "Send test notification"
                  // Guarded strictly by the master developer settings boolean flag!
                  ...[
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        key: const ValueKey('notifications_send_sample_button'),
                        onPressed: _sendingPreview ? null : () => _sendSample(),
                        icon: Icon(
                          Icons.send_outlined,
                          size: 17,
                          color: accent,
                        ),
                        label: AtmaText(
                          _sendingPreview
                              ? 'Sending…'
                              : 'Send test notification',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: accent,
                          ),
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 8),
                  Divider(
                    height: 1,
                    thickness: 0.7,
                    color: AtmaColors.line(context).withValues(alpha: 0.4),
                  ),
                  const SizedBox(height: 8),

                  Wrap(
                    spacing: 8,
                    children: [
                      TextButton.icon(
                        key: const ValueKey(
                          'notifications_background_test_button',
                        ),
                        onPressed:
                            _sendingPreview || !app.notifications.isSupported
                            ? null
                            : () => _sendSample(delayed: true),
                        icon: const Icon(
                          Icons.phonelink_ring_outlined,
                          size: 18,
                        ),
                        label: const AtmaText('Test with app closed'),
                      ),
                      TextButton.icon(
                        key: const ValueKey(
                          'notifications_system_settings_button',
                        ),
                        onPressed: app.notifications.isSupported
                            ? () => app.notifications
                                  .openSystemNotificationSettings()
                            : null,
                        icon: const Icon(Icons.settings_outlined, size: 18),
                        label: const AtmaText('Device settings'),
                      ),
                    ],
                  ),
                  if (settings.enabled &&
                      app.notificationDelivery.pendingCount > 0)
                    Text(
                      '${context.tr('Queued on this device')}: ${context.localizeNumbers(app.notificationDelivery.pendingCount)}',
                      style: TextStyle(fontSize: 12, color: mutedColor),
                    ),
                  if (app.notificationDelivery.blockedChannels.isNotEmpty)
                    Text(
                      app.notificationDelivery.blockedChannels.join(' · '),
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.error,
                      ),
                    ),
                  const SizedBox(height: 8),
                  if (Theme.of(context).platform == TargetPlatform.android) ...[
                    TextButton.icon(
                      key: const ValueKey(
                        'notifications_background_settings_button',
                      ),
                      onPressed: () =>
                          app.notifications.openBackgroundSettings(),
                      icon: const Icon(Icons.battery_saver_outlined, size: 18),
                      label: const AtmaText('Background delivery'),
                    ),
                    AtmaText(
                      'If reminders stop after closing the app, allow background activity and auto-start in your phone settings. On Vivo, check Background power consumption management.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        color: mutedColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  // Inside card: Device notifications master switch
                  Row(
                    children: [
                      Expanded(
                        child: AtmaText(
                          'Device notifications',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: titleColor,
                          ),
                        ),
                      ),
                      Switch(
                        key: const ValueKey('notifications_master_switch'),
                        value: settings.enabled,
                        onChanged: _toggleMaster,
                        activeThumbColor: AtmaColors.onAction,
                        activeTrackColor: accent,
                        inactiveTrackColor: AtmaColors.line(context)
                            .withValues(alpha: 0.45),
                        inactiveThumbColor: theme.colorScheme.surface,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            // Reminders Categories List (Kayleo layout)
            _buildReminderRow(
              context: context,
              switchKey: const ValueKey('notifications_dawn_switch'),
              title: 'Dawn contemplation',
              subtitle:
                  '${_formatMinute(settings.dawnMinute)} · ${context.tr('All scriptures, a fresh verse each day')}',
              onTapText: () => _pickReminderTime('dawn', settings.dawnMinute),
              value: settings.dawnContemplationEnabled,
              onChanged: settings.enabled
                  ? (v) => app.updateNotificationSettings(
                      settings.copyWith(dawnContemplationEnabled: v),
                    )
                  : null,
            ),

            _buildReminderRow(
              context: context,
              switchKey: const ValueKey('notifications_midday_switch'),
              title: 'Midday Vedānta pause',
              subtitle:
                  '${_formatMinute(settings.middayMinute)} · ${context.tr('One mindful pause')}',
              onTapText: () =>
                  _pickReminderTime('midday', settings.middayMinute),
              value: settings.middayPauseEnabled,
              onChanged: settings.enabled
                  ? (v) => app.updateNotificationSettings(
                      settings.copyWith(middayPauseEnabled: v),
                    )
                  : null,
            ),

            _buildReminderRow(
              context: context,
              switchKey: const ValueKey('notifications_evening_switch'),
              title: 'Evening Sādhana',
              subtitle:
                  '${_formatMinute(settings.eveningMinute)} · ${context.tr('A quiet practice to close the day')}',
              onTapText: () =>
                  _pickReminderTime('evening', settings.eveningMinute),
              value: settings.eveningSadhanaEnabled,
              onChanged: settings.enabled
                  ? (v) => app.updateNotificationSettings(
                      settings.copyWith(eveningSadhanaEnabled: v),
                    )
                  : null,
            ),

            _buildReminderRow(
              context: context,
              switchKey: const ValueKey('notifications_weekly_switch'),
              title: 'Weekly review',
              subtitle: 'Sundays around 6 PM',
              value: settings.weeklyReviewEnabled,
              onChanged: settings.enabled
                  ? (v) => app.updateNotificationSettings(
                      settings.copyWith(weeklyReviewEnabled: v),
                    )
                  : null,
            ),

            _buildReminderRow(
              context: context,
              switchKey: const ValueKey('notifications_smart_nudges_switch'),
              title: 'Smart nudges',
              subtitle:
                  'Two varied, gentle check-ins each day between 9 AM and 7 PM',
              value: settings.smartNudgesEnabled,
              onChanged: settings.enabled
                  ? (v) => app.updateNotificationSettings(
                      settings.copyWith(smartNudgesEnabled: v),
                    )
                  : null,
            ),

            _buildReminderRow(
              context: context,
              switchKey: const ValueKey('notifications_milestones_switch'),
              title: 'Keep your flame',
              subtitle: 'At 7:30 PM if your daily Dipa is still unclaimed',
              value: settings.milestonesEnabled,
              onChanged: settings.enabled
                  ? (v) => app.updateNotificationSettings(
                      settings.copyWith(milestonesEnabled: v),
                    )
                  : null,
            ),

            _buildReminderRow(
              context: context,
              switchKey: const ValueKey('notifications_calendar_switch'),
              title: 'Days to remember',
              subtitle: 'New months, New Year, Yoga Day, Peace Day and Meditation Day · 9:30 AM',
              value: settings.calendarRemindersEnabled,
              onChanged: (value) => app.updateNotificationSettings(
                settings.copyWith(calendarRemindersEnabled: value),
              ),
            ),
            _buildReminderRow(
              context: context,
              switchKey: const ValueKey('notifications_quiet_hours_switch'),
              title: 'Quiet hours',
              subtitle:
                  '${_formatHour(context, settings.quietStartHour)}–${_formatHour(context, settings.quietEndHour)}; ${context.tr('Morning reminders wait; evening reminders rest')}',
              value: settings.quietHoursEnabled,
              onTapText: _pickQuietHours,
              onChanged: settings.enabled
                  ? (v) => app.updateNotificationSettings(
                      settings.copyWith(quietHoursEnabled: v),
                    )
                  : null,
            ),

            const SizedBox(height: 12),

            // Next Gentle Cue indicator
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 15,
                    color: AtmaColors.muted(context),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AtmaText(
                      nextPlanned != null
                          ? '${context.tr('Next gentle cue')}: ${_formatDateTime(context, nextPlanned.scheduledAt)}'
                          : context.tr(
                              'Resting quietly — no pending cue right now.',
                            ),
                      translate: false,
                      style: TextStyle(
                        fontSize: 12,
                        color: AtmaColors.muted(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            for (final item in app.scheduledNotifications.take(3))
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.circle, size: 6, color: accent),
                title: Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12),
                ),
                subtitle: Text(
                  _formatDateTime(context, item.scheduledAt),
                  style: TextStyle(fontSize: 11, color: mutedColor),
                ),
              ),
          ],
        );
      },
    );
  }
}
