import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../ui_components.dart';
import 'notification_settings_panel.dart';

/// Simple, borderless, background-free notification bell icon for top header bars.
/// Shows unseen notification count as a minimal numeric badge and opens the
/// minimal recent notifications bottom panel when tapped.
class TopNotificationBellButton extends StatelessWidget {
  const TopNotificationBellButton({super.key, required this.app});

  final AppController app;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final unseenCount = app.unseenNotificationCount;
        final hasUnseen = unseenCount > 0;
        final accent = AtmaColors.accent(context);
        final iconColor = AtmaColors.headingContrast(context)
            .withValues(alpha: hasUnseen ? 0.94 : 0.78);

        return Semantics(
          button: true,
          label: context.tr('Notifications'),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: const ValueKey('home_top_notification_bell'),
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                app.markNotificationsAsSeen();
                NotificationInboxPopup.show(context, app: app);
              },
              child: SizedBox(
                width: 44,
                height: 44,
                child: Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    Icon(
                      Icons.notifications_none_rounded,
                      size: 25,
                      color: iconColor,
                    ),
                    if (hasUnseen)
                      Positioned(
                        top: 3,
                        right: 2,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 1,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          decoration: BoxDecoration(
                            color: accent,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Theme.of(context).scaffoldBackgroundColor,
                              width: 1.4,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              unseenCount > 9 ? '9+' : '$unseenCount',
                              style: const TextStyle(
                                color: AtmaColors.onAction,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                height: 1.0,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Ultra-minimal bottom panel popup listing recent genuine notifications,
/// matching the glass bottom sheet pattern used by Dipa offerings.
/// Supports tapping an item to navigate to its page, swiping left/right or
/// tapping the small cross to dismiss, and opening notification settings.
class NotificationInboxPopup extends StatelessWidget {
  const NotificationInboxPopup({
    super.key,
    required this.app,
    required this.hostContext,
  });

  final AppController app;
  final BuildContext hostContext;

  static Future<void> show(BuildContext context, {required AppController app}) {
    final hostContext = context;
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: .48),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.78,
      ),
      builder: (_) =>
          NotificationInboxPopup(app: app, hostContext: hostContext),
    );
  }

  String _formatTime(DateTime timestamp) {
    final now = DateTime.now();
    final diff = now.difference(timestamp);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24 && timestamp.day == now.day) {
      final h = timestamp.hour % 12 == 0 ? 12 : timestamp.hour % 12;
      final m = timestamp.minute.toString().padLeft(2, '0');
      final period = timestamp.hour >= 12 ? 'PM' : 'AM';
      return '$h:$m $period';
    }
    return '${diff.inDays}d';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final titleColor = theme.colorScheme.onSurface;
    final mutedColor = AtmaColors.muted(context);
    final dividerColor = AtmaColors.line(context).withValues(alpha: 0.4);

    final isDark = theme.brightness == Brightness.dark;
    final glassTint = isDark
        ? AtmaColors.elevatedDark
        : AtmaColors.elevatedLight;

    return ListenableBuilder(
      key: const ValueKey('notification_inbox_popup'),
      listenable: app,
      builder: (context, _) {
        final items = app.recentNotifications;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (items.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Tooltip(
                  message: context.tr('Clear all notifications'),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      key: const ValueKey('notification_clear_all_button'),
                      onTap: app.clearAllNotifications,
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: glassTint.withValues(alpha: 0.94),
                          border: Border.all(
                            color: AtmaColors.line(context).withValues(
                              alpha: 0.45,
                            ),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.16),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: titleColor.withValues(alpha: 0.85),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            Flexible(
              child: AtmaGlass(
                radius: 28,
                dense: true,
                includeGradient: false,
                tint: glassTint,
                fillOpacity: 0.90,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 12, bottom: 10),
                            child: Container(
                              width: 36,
                              height: 4,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.onSurfaceVariant
                                    .withValues(alpha: .55),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                        ),
                        // Minimal Header matching Dipa Offering bottom sheet
                        Row(
                          children: [
                            Expanded(
                              child: AtmaText(
                                'Notifications',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: titleColor,
                                ),
                              ),
                            ),
                            IconButton(
                              key: const ValueKey(
                                'notification_popup_settings_button',
                              ),
                              icon: Icon(
                                Icons.tune_rounded,
                                size: 20,
                                color: mutedColor,
                              ),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 36,
                                minHeight: 36,
                              ),
                              tooltip: context.tr('Notification settings'),
                              onPressed: () {
                                Navigator.of(context).pop();
                                if (hostContext.mounted) {
                                  NotificationSettingsPanel.showModal(
                                    hostContext,
                                    app: app,
                                  );
                                }
                              },
                            ),
                            IconButton(
                              icon: Icon(
                                Icons.close_rounded,
                                size: 22,
                                color: titleColor.withValues(alpha: 0.75),
                              ),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 36,
                                minHeight: 36,
                              ),
                              tooltip: context.tr('Close'),
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Divider(height: 1, thickness: 0.8, color: dividerColor),

                        // Recent notifications list
                        if (items.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 32,
                            ),
                            child: AtmaText(
                              'No recent notifications',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: mutedColor,
                              ),
                            ),
                          )
                        else
                          Flexible(
                            child: ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.only(top: 4),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        thickness: 0.7,
                        color: dividerColor,
                      ),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return Dismissible(
                          key: ValueKey('notif_dismissible_${item.id}'),
                          direction: DismissDirection.horizontal,
                          onDismissed: (_) => app.dismissNotification(item.id),
                          background: Container(
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.only(left: 12),
                            color: Colors.transparent,
                            child: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: mutedColor.withValues(alpha: 0.65),
                            ),
                          ),
                          secondaryBackground: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 12),
                            color: Colors.transparent,
                            child: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: mutedColor.withValues(alpha: 0.65),
                            ),
                          ),
                          child: InkWell(
                            key: ValueKey('notif_item_${item.id}'),
                            borderRadius: BorderRadius.circular(10),
                            onTap: () {
                              Navigator.of(context).pop();
                              app.handleNotificationTap(item.payload);
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 2,
                                vertical: 12,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                item.title,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                  color: titleColor,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              _formatTime(item.timestamp),
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                color: mutedColor.withValues(
                                                  alpha: 0.8,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          item.body,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 13,
                                            height: 1.35,
                                            color: mutedColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  InkWell(
                                    key: ValueKey('notif_dismiss_${item.id}'),
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: () =>
                                        app.dismissNotification(item.id),
                                    child: SizedBox(
                                      width: 28,
                                      height: 28,
                                      child: Icon(
                                        Icons.close_rounded,
                                        size: 16,
                                        color: mutedColor.withValues(
                                          alpha: 0.65,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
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
    );
  }
}
