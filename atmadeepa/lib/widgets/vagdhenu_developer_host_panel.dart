import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../app_theme.dart';
import '../services/sanskrit_speech_service.dart';
import '../ui_components.dart';

/// Developer-only panel for discovering Vāgdhenu TTS hosts on the local
/// network, selecting an active host, or manually testing a custom server URL.
class VagdhenuDeveloperHostPanel extends StatefulWidget {
  const VagdhenuDeveloperHostPanel({
    super.key,
    required this.app,
    this.discoverHosts,
  });

  final AppController app;
  final Future<List<VagdhenuServerStatus>> Function()? discoverHosts;

  @override
  State<VagdhenuDeveloperHostPanel> createState() =>
      _VagdhenuDeveloperHostPanelState();
}

class _VagdhenuDeveloperHostPanelState
    extends State<VagdhenuDeveloperHostPanel> {
  late final TextEditingController _urlController;
  List<VagdhenuServerStatus> _discoveredHosts = const [];
  VagdhenuServerStatus? _manualStatus;
  bool _scanning = false;
  bool _checkingManual = false;
  bool _hasScanned = false;

  AppController get app => widget.app;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: app.vagdhenuBaseUrl);
  }

  @override
  void didUpdateWidget(covariant VagdhenuDeveloperHostPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_urlController.text.trim() != app.vagdhenuBaseUrl.trim() &&
        !FocusScope.of(context).hasFocus) {
      _urlController.text = app.vagdhenuBaseUrl;
    }
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  void _selectHostUrl(String url) {
    final normalized = url.trim().replaceAll(RegExp(r'/+$'), '');
    if (normalized.isEmpty) return;
    _urlController.text = normalized;
    app.vagdhenuBaseUrl = normalized;
    app.changed();
  }

  Future<void> _scanHosts() async {
    setState(() {
      _scanning = true;
      _manualStatus = null;
    });
    final hosts = await (widget.discoverHosts != null
        ? widget.discoverHosts!()
        : app.speechService.discoverVagdhenuHosts(
            configuredUrl: app.vagdhenuBaseUrl,
          ));
    if (!mounted) return;
    setState(() {
      _scanning = false;
      _hasScanned = true;
      _discoveredHosts = hosts;
    });

    // If exactly one host was found and the current URL isn't in the list,
    // keep current unless user picks or auto-select if current is unreachable.
    final currentNormalized = app.vagdhenuBaseUrl.trim().replaceAll(
      RegExp(r'/+$'),
      '',
    );
    final matchesCurrent = hosts.any(
      (h) => h.resolvedBaseUrl == currentNormalized,
    );
    if (!matchesCurrent && hosts.isNotEmpty) {
      _selectHostUrl(hosts.first.resolvedBaseUrl!);
    }
  }

  Future<void> _checkManualServer() async {
    final trimmed = _urlController.text.trim().replaceAll(RegExp(r'/+$'), '');
    final target = trimmed.isEmpty
        ? SanskritSpeechService.defaultVagdhenuBaseUrl
        : trimmed;
    _selectHostUrl(target);

    setState(() => _checkingManual = true);
    final status = await app.speechService.checkVagdhenuStatus(baseUrl: target);
    if (!mounted) return;
    setState(() {
      _checkingManual = false;
      _manualStatus = status;
      if (status.isReachable && status.resolvedBaseUrl != null) {
        final alreadyListed = _discoveredHosts.any(
          (h) => h.resolvedBaseUrl == status.resolvedBaseUrl,
        );
        if (!alreadyListed) {
          _discoveredHosts = [status, ..._discoveredHosts];
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = AtmaColors.muted(context);

    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final selectedUrl = app.vagdhenuBaseUrl.trim().replaceAll(
          RegExp(r'/+$'),
          '',
        );
        final useCloudflare = app.useVagdhenuCloudflareUrl;
        final useOnlineAtmadeep = app.useOnlineAtmadeepAudio;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    useOnlineAtmadeep
                        ? Icons.cloud_queue_rounded
                        : (useCloudflare
                              ? Icons.public_rounded
                              : Icons.lan_rounded),
                    size: 16,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AtmaText(
                      'Active Chanting Source: ${app.activeVagdhenuSourceLabel}',
                      translate: false,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (!app.isVagdhenuSelected)
                    TextButton(
                      key: const ValueKey('vagdhenu_enable_engine_btn'),
                      onPressed: () {
                        app.speechEngine = SanskritSpeechService.engineVagdhenu;
                        app.changed();
                      },
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      child: AtmaText(
                        'Use Vāgdhenu',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Material(
              type: MaterialType.transparency,
              child: CheckboxListTile(
                key: const ValueKey('vagdhenu_online_atmadeep_checkbox'),
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: AtmaText(
                  SanskritSpeechService.sourceOnlineAtmadeep,
                  translate: false,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: AtmaText(
                  'Stream pre-generated Shloka Vaani .ogg directly from cloud storage without downloading onto phone.',
                  style: TextStyle(fontSize: 11.5, color: muted),
                ),
                value: useOnlineAtmadeep,
                onChanged: (value) {
                  app.useOnlineAtmadeepAudio = value ?? false;
                  app.changed();
                },
              ),
            ),
            IgnorePointer(
              ignoring: useOnlineAtmadeep,
              child: Opacity(
                opacity: useOnlineAtmadeep ? 0.45 : 1.0,
                child: Material(
                  type: MaterialType.transparency,
                  child: CheckboxListTile(
                    key: const ValueKey('vagdhenu_cloudflare_checkbox'),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: AtmaText(
                      'Use Cloudflare Tunnel URL (Default)',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: AtmaText(
                      SanskritSpeechService.defaultVagdhenuCloudflareUrl,
                      translate: false,
                      style: TextStyle(fontSize: 11.5, color: muted),
                    ),
                    value: useCloudflare,
                    onChanged: (value) {
                      app.useVagdhenuCloudflareUrl = value ?? true;
                      app.changed();
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            IgnorePointer(
              ignoring: useOnlineAtmadeep || useCloudflare,
              child: Opacity(
                opacity: (useOnlineAtmadeep || useCloudflare) ? 0.45 : 1.0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.graphic_eq_rounded,
                              size: 18,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: AtmaText(
                                'Vāgdhenu TTS Network Hosts',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        OutlinedButton.icon(
                          key: const ValueKey('vagdhenu_scan_hosts_btn'),
                          onPressed: (useOnlineAtmadeep || useCloudflare || _scanning)
                              ? null
                              : _scanHosts,
                          style: OutlinedButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                          ),
                          icon: _scanning
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.radar_rounded, size: 17),
                          label: AtmaText(
                            _scanning ? 'Scanning...' : 'Scan Network',
                          ),
                        ),
                      ],
                    ),
            const SizedBox(height: 6),
            AtmaText(
              'Scan localhost, emulator host (10.0.2.2), and your local Wi-Fi subnet for running Vāgdhenu TTS servers, then select a host to test.',
              style: TextStyle(fontSize: 12, color: muted),
            ),
            const SizedBox(height: 10),
            if (_discoveredHosts.isNotEmpty) ...[
              for (final host in _discoveredHosts)
                _HostTile(
                  host: host,
                  selected: host.resolvedBaseUrl == selectedUrl,
                  onTap: () {
                    if (host.resolvedBaseUrl != null) {
                      _selectHostUrl(host.resolvedBaseUrl!);
                    }
                  },
                ),
            ] else if (_hasScanned && !_scanning) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: AtmaText(
                  'No Vāgdhenu servers responded on port 7860. Start start_vagdhenu.bat on your PC (bind 0.0.0.0 for Wi-Fi, or use adb reverse tcp:7860 tcp:7860 over USB).',
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 4),
            AtmaText(
              'Custom Host URL',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('vagdhenu_server_url_field'),
                    controller: _urlController,
                    enabled: !useCloudflare,
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: SanskritSpeechService.defaultVagdhenuBaseUrl,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onChanged: (value) {
                      final trimmed = value.trim();
                      app.vagdhenuBaseUrl = trimmed.isEmpty
                          ? SanskritSpeechService.defaultVagdhenuBaseUrl
                          : trimmed;
                      app.changed();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  key: const ValueKey('vagdhenu_check_server_btn'),
                  onPressed:
                      (useCloudflare || _checkingManual)
                          ? null
                          : _checkManualServer,
                  icon: _checkingManual
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.wifi_tethering_rounded, size: 17),
                  label: AtmaText(_checkingManual ? 'Checking' : 'Test'),
                ),
              ],
            ),
            if (_manualStatus != null) ...[
              const SizedBox(height: 8),
              _ManualStatusBanner(status: _manualStatus!),
            ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _HostTile extends StatelessWidget {
  const _HostTile({
    required this.host,
    required this.selected,
    required this.onTap,
  });

  final VagdhenuServerStatus host;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final url = host.resolvedBaseUrl ?? '';
    final statusText = host.isReady
        ? 'Ready'
        : host.isLoading
        ? 'Loading'
        : host.status;
    final hwText = host.gpuName?.isNotEmpty == true ? ' · ${host.gpuName}' : '';

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        key: ValueKey('vagdhenu_host_$url'),
        dense: true,
        tileColor: selected
            ? AtmaColors.tint(context)
            : AtmaColors.subtleSurface(context),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        leading: Icon(
          Icons.dns_rounded,
          size: 20,
          color: selected ? theme.colorScheme.primary : null,
        ),
        title: AtmaText(
          host.label ?? url,
          translate: false,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
        subtitle: AtmaText(
          '$url · $statusText$hwText',
          translate: false,
          style: TextStyle(fontSize: 11.5, color: AtmaColors.muted(context)),
        ),
        trailing: Icon(
          selected ? Icons.radio_button_checked : Icons.radio_button_off,
          color: selected ? theme.colorScheme.primary : null,
          size: 20,
        ),
        onTap: onTap,
      ),
    );
  }
}

class _ManualStatusBanner extends StatelessWidget {
  const _ManualStatusBanner({required this.status});

  final VagdhenuServerStatus status;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final Color accent;
    final IconData icon;
    final String message;

    if (status.isReady) {
      accent = const Color(0xFF1B8A5A);
      icon = Icons.check_circle_outline_rounded;
      final hw = status.gpuName?.isNotEmpty == true
          ? ' on ${status.gpuName}'
          : '';
      final url = status.resolvedBaseUrl != null
          ? ' (${status.resolvedBaseUrl})'
          : '';
      message = 'Vāgdhenu ready$hw$url';
    } else if (status.isLoading) {
      accent = colorScheme.primary;
      icon = Icons.hourglass_top_rounded;
      message = 'Vāgdhenu model is loading on server...';
    } else {
      accent = colorScheme.error;
      icon = Icons.error_outline_rounded;
      message =
          'Vāgdhenu server unreachable (${status.error ?? 'start local_app.py'})';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, size: 17, color: accent),
          const SizedBox(width: 8),
          Expanded(
            child: AtmaText(
              message,
              translate: false,
              style: TextStyle(fontSize: 12, color: accent),
            ),
          ),
        ],
      ),
    );
  }
}
