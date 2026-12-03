import 'dart:async';

import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/content_release_service.dart';
import '../ui_components.dart';

/// The same observable scripture status appears on Home and in Settings.
/// Public content delivery is independent of private account backup.
class ScriptureSyncCard extends StatefulWidget {
  const ScriptureSyncCard({
    super.key,
    required this.app,
    this.detailed = false,
  });
  final AppController app;
  final bool detailed;

  @override
  State<ScriptureSyncCard> createState() => _ScriptureSyncCardState();
}

class _ScriptureSyncCardState extends State<ScriptureSyncCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinController;
  bool _checkingConnection = false;
  bool _applyingUpdate = false;
  String? _transientMessage;
  Timer? _noticeTimer;

  AppController get app => widget.app;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
  }

  @override
  void dispose() {
    _noticeTimer?.cancel();
    _spinController.dispose();
    super.dispose();
  }

  void _showTransientMessage(String msg) {
    _noticeTimer?.cancel();
    if (!mounted) return;
    setState(() => _transientMessage = msg);
    _noticeTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _transientMessage = null);
    });
  }

  void _syncSpinner(bool active) {
    if (active) {
      if (!_spinController.isAnimating) {
        _spinController.repeat();
      }
    } else if (_spinController.isAnimating) {
      _spinController.stop();
      _spinController.reset();
    }
  }

  Future<void> _handleCheckUpdates() async {
    if (_checkingConnection || _applyingUpdate || app.contentSync.isBusy) {
      return;
    }
    _noticeTimer?.cancel();
    setState(() {
      _checkingConnection = true;
      _transientMessage = null;
    });
    try {
      final online = await app.connectivity.checkConnection();
      if (!mounted) return;
      if (!online) {
        _showTransientMessage(
          'Could not connect. Check your internet and try again.',
        );
        return;
      }
      await app.contentSync.checkForUpdates();
      if (!mounted) return;
      final sync = app.contentSync;
      if (sync.pendingCatalog == null &&
          sync.status == ScriptureSyncStatus.upToDate) {
        _showTransientMessage('Already on the latest edition.');
      }
    } finally {
      if (mounted) {
        setState(() => _checkingConnection = false);
      }
    }
  }

  Future<void> _handleApplyUpdate() async {
    if (_applyingUpdate || _checkingConnection || app.contentSync.isBusy) {
      return;
    }
    _noticeTimer?.cancel();
    setState(() {
      _applyingUpdate = true;
      _transientMessage = null;
    });
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    app.applyScriptureUpdate();
    setState(() => _applyingUpdate = false);
    if (app.contentSync.pendingCatalog == null) {
      _showTransientMessage('Scripture edition updated and ready.');
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([app.contentSync, app.connectivity]),
    builder: (context, _) {
      final sync = app.contentSync;
      final effectiveStatus = app.isOffline && !sync.isBusy
          ? ScriptureSyncStatus.offline
          : sync.status;
      final ready = sync.pendingCatalog != null && !sync.isBusy;
      final isProcessing = _checkingConnection || _applyingUpdate || sync.isBusy;
      _syncSpinner(isProcessing);

      final title = _applyingUpdate
          ? 'Applying scripture update'
          : _checkingConnection || sync.status == ScriptureSyncStatus.checking
          ? 'Checking scripture updates'
          : sync.status == ScriptureSyncStatus.downloading
          ? 'Downloading scriptures'
          : ready
          ? 'Scripture update ready'
          : switch (effectiveStatus) {
              ScriptureSyncStatus.upToDate => 'Scriptures are up to date',
              ScriptureSyncStatus.offline => 'Reading offline',
              ScriptureSyncStatus.error => 'Scripture sync needs attention',
              ScriptureSyncStatus.unavailable => 'Scripture sync unavailable',
              _ => 'Scriptures available offline',
            };

      final message = _applyingUpdate
          ? 'Updating your offline library...'
          : _checkingConnection
          ? 'Verifying connection and checking for updates...'
          : sync.status == ScriptureSyncStatus.checking
          ? 'Verifying connection and checking for updates...'
          : sync.status == ScriptureSyncStatus.downloading
          ? 'Updating your offline library. You can keep reading.'
          : _transientMessage ??
                (ready
                    ? 'Apply the downloaded edition, or it will open next launch.'
                    : sync.failureMessage ??
                          switch (effectiveStatus) {
                            ScriptureSyncStatus.upToDate =>
                              'The latest published edition is saved on this device.',
                            ScriptureSyncStatus.offline =>
                              'Offline mode active. All bundled and cached scriptures are ready to read.',
                            ScriptureSyncStatus.noRelease =>
                              'No published update yet. Reading the bundled edition.',
                            ScriptureSyncStatus.unavailable =>
                              'Automatic updates are unavailable. Reading the saved edition.',
                            _ =>
                              'The bundled edition is ready. Check for published updates.',
                          });

      final color = effectiveStatus == ScriptureSyncStatus.error && !isProcessing
          ? Theme.of(context).colorScheme.error
          : Theme.of(context).colorScheme.primary;
      final percent = sync.progress != null
          ? (sync.progress! * 100).round()
          : null;

      return Panel(
        padding: const EdgeInsets.all(16),
        onTap: widget.detailed ? null : () => app.openSettings(section: 'sync'),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isProcessing)
                    RotationTransition(
                      turns: _spinController,
                      child: Icon(Icons.sync_rounded, color: color, size: 22),
                    )
                  else
                    Icon(
                      ready
                          ? Icons.download_done_rounded
                          : effectiveStatus == ScriptureSyncStatus.upToDate
                          ? Icons.check_circle_outline_rounded
                          : effectiveStatus == ScriptureSyncStatus.error
                          ? Icons.error_outline_rounded
                          : Icons.menu_book_outlined,
                      color: color,
                      size: 22,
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
                            fontSize: 12.5,
                            color: AtmaColors.muted(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (isProcessing) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    minHeight: 4,
                    value:
                        !_applyingUpdate &&
                            !_checkingConnection &&
                            sync.status == ScriptureSyncStatus.downloading
                        ? sync.progress
                        : null,
                    semanticsLabel: context.tr('Scripture sync'),
                  ),
                ),
                if (!_applyingUpdate &&
                    !_checkingConnection &&
                    sync.totalRecords > 0 &&
                    sync.status == ScriptureSyncStatus.downloading)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${sync.downloadedRecords} / ${sync.totalRecords}',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                        if (percent != null)
                          Text(
                            '$percent%',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                      ],
                    ),
                  ),
              ],
              if (widget.detailed) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${context.tr('Current edition')}: ${sync.installedVersion ?? context.tr('Bundled edition')}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (ready) ...[
                        const SizedBox(height: 2),
                        Text(
                          '${context.tr('Downloaded edition')}: ${sync.downloadedVersion}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ],
                      if (sync.lastSyncedAt != null) ...[
                        const SizedBox(height: 2),
                        _time(context, 'Last download', sync.lastSyncedAt!),
                      ],
                      if (sync.lastCheckedAt != null) ...[
                        const SizedBox(height: 2),
                        _time(context, 'Last checked', sync.lastCheckedAt!),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                AtmaText(
                  'Only published scripture updates are downloaded. No sign-in is needed.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AtmaColors.muted(context),
                  ),
                ),
              ],
              if (!isProcessing) ...[
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: Material(
                    color: ready
                        ? AtmaColors.primaryCta
                        : color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      onTap: ready ? _handleApplyUpdate : _handleCheckUpdates,
                      borderRadius: BorderRadius.circular(999),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              ready
                                  ? Icons.download_done_rounded
                                  : Icons.refresh_rounded,
                              size: 16,
                              color: ready ? Colors.white : color,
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
                                  color: ready ? Colors.white : color,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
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
