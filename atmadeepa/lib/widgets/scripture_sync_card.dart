import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/content_release_service.dart';
import '../ui_components.dart';

/// The same observable scripture status appears on Home and in Settings.
/// Public content delivery is independent of private account backup.
class ScriptureSyncCard extends StatelessWidget {
  const ScriptureSyncCard({
    super.key,
    required this.app,
    this.detailed = false,
  });
  final AppController app;
  final bool detailed;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([app.contentSync, app.connectivity]),
    builder: (context, _) {
      final sync = app.contentSync;
      final effectiveStatus = app.isOffline && !sync.isBusy
          ? ScriptureSyncStatus.offline
          : sync.status;
      final ready = sync.pendingCatalog != null && !sync.isBusy;
      final title = sync.isBusy
          ? sync.status == ScriptureSyncStatus.downloading
                ? 'Downloading scriptures'
                : 'Checking scripture updates'
          : ready
          ? 'Scripture update ready'
          : switch (effectiveStatus) {
              ScriptureSyncStatus.upToDate => 'Scriptures are up to date',
              ScriptureSyncStatus.offline => 'Reading offline',
              ScriptureSyncStatus.error => 'Scripture sync needs attention',
              ScriptureSyncStatus.unavailable => 'Scripture sync unavailable',
              _ => 'Scriptures available offline',
            };
      final message = sync.isBusy
          ? 'You can keep reading while scriptures sync.'
          : ready
          ? 'Apply the downloaded edition, or it will open next launch.'
          : sync.failureMessage ??
                switch (effectiveStatus) {
                  ScriptureSyncStatus.upToDate =>
                    'The latest published edition is saved on this device.',
                  ScriptureSyncStatus.offline => 'Offline mode active. All bundled and cached scriptures are ready to read.',
                  ScriptureSyncStatus.noRelease =>
                    'No published update yet. Reading the bundled edition.',
                  ScriptureSyncStatus.unavailable => 'Automatic updates are unavailable. Reading the saved edition.',
                  _ => 'The bundled edition is ready. Check for published updates.',
                };
      final color = effectiveStatus == ScriptureSyncStatus.error
          ? Theme.of(context).colorScheme.error
          : Theme.of(context).colorScheme.primary;
      return Panel(
        padding: const EdgeInsets.all(16),
        onTap: detailed ? null : () => app.openSettings(section: 'sync'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  ready
                      ? Icons.download_done_rounded
                      : sync.isBusy
                      ? Icons.sync_rounded
                      : Icons.menu_book_outlined,
                  color: color,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        liveRegion: true,
                        child: AtmaText(
                          title,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 4),
                      AtmaText(
                        message,
                        style: TextStyle(
                          fontSize: 12,
                          color: AtmaColors.muted(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (sync.isBusy) ...[
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: sync.status == ScriptureSyncStatus.downloading
                    ? sync.progress
                    : null,
                semanticsLabel: context.tr('Scripture sync'),
              ),
              if (sync.totalRecords > 0 &&
                  sync.status == ScriptureSyncStatus.downloading)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '${sync.downloadedRecords} / ${sync.totalRecords}',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
            ],
            if (detailed) ...[
              const SizedBox(height: 12),
              Text(
                '${context.tr('Current edition')}: ${sync.installedVersion ?? context.tr('Bundled edition')}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (ready)
                Text(
                  '${context.tr('Downloaded edition')}: ${sync.downloadedVersion}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              if (sync.lastSyncedAt != null)
                _time(context, 'Last download', sync.lastSyncedAt!),
              if (sync.lastCheckedAt != null)
                _time(context, 'Last checked', sync.lastCheckedAt!),
              const SizedBox(height: 8),
              AtmaText(
                'Only published scripture updates are downloaded. No sign-in is needed.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (!sync.isBusy)
              Align(
                alignment: Alignment.centerRight,
                child: InkWell(
                  onTap: ready
                      ? app.applyScriptureUpdate
                      : () async {
                          final online = await app.connectivity
                              .checkConnection();
                          if (online) {
                            await sync.checkForUpdates();
                          }
                        },
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          ready
                              ? Icons.download_done_rounded
                              : Icons.refresh_rounded,
                          size: 16,
                          color: AtmaColors.headingContrast(context)
                              .withValues(alpha: 0.85),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: AtmaText(
                            ready
                                ? 'Apply update'
                                : ([
                                        ScriptureSyncStatus.error,
                                        ScriptureSyncStatus.offline,
                                      ].contains(effectiveStatus)
                                      ? 'Retry sync'
                                      : 'Check for updates'),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AtmaColors.headingContrast(context)
                                  .withValues(alpha: 0.9),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );

  Widget _time(BuildContext context, String label, DateTime date) {
    final local = date.toLocal();
    final locale = MaterialLocalizations.of(context);
    return Text(
      '${context.tr(label)}: ${locale.formatShortDate(local)} · '
      '${locale.formatTimeOfDay(TimeOfDay.fromDateTime(local))}',
      style: Theme.of(context).textTheme.bodySmall,
    );
  }
}
