import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../content_catalog.dart';
import '../screens/login_screen.dart';
import '../ui_components.dart';
import '../widgets/access_notice.dart';
import '../widgets/atma_loading_indicator.dart';
import '../widgets/atma_skeletons.dart';
import 'sangha_models.dart';
import 'sangha_service.dart';

Future<bool> ensureSanghaMember(BuildContext context, AppController app) async {
  if (app.isOffline) {
    await showFeatureUnavailableSheet(
      context: context,
      app: app,
      feature: RestrictedFeature.sangha,
    );
    return false;
  }
  app.sangha.start();
  if (!app.auth.isAuthenticated) {
    final proceed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const AtmaText('Join Sangha'),
        content: const AtmaText('Sign in to join and discuss.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const AtmaText('Cancel'),
          ),
          AtmaFilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const AtmaText('Sign in'),
          ),
        ],
      ),
    );
    if (proceed != true || !context.mounted) return false;
    await Navigator.of(context).push(
      AtmaPageRoute<void>(
        builder: (_) =>
            LoginScreen(app: app, isPushed: true, preserveRoute: true),
      ),
    );
    if (!context.mounted || !app.auth.isAuthenticated) return false;
  }
  if (app.sangha.loading) {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _MemberWait(service: app.sangha),
    );
  }
  if (!context.mounted || app.sangha.loading) return false;
  if (!app.sangha.ready) {
    final accepted = await showSanghaGuidelinesAcceptanceSheet(context);
    if (accepted != true || !context.mounted) return false;
    try {
      await app.sangha.acceptGuidelinesAndJoin();
    } catch (e) {
      if (context.mounted) showMessage(context, SanghaService.message(e));
      return false;
    }
  }
  if (app.sangha.error != null && !app.sangha.ready) {
    if (context.mounted) showMessage(context, app.sangha.error!);
    return false;
  }
  return context.mounted && app.sangha.ready;
}

class _MemberWait extends StatefulWidget {
  const _MemberWait({required this.service});
  final SanghaService service;
  @override
  State<_MemberWait> createState() => _MemberWaitState();
}

class _MemberWaitState extends State<_MemberWait> {
  bool closing = false;
  @override
  void initState() {
    super.initState();
    widget.service.addListener(_check);
    _check();
  }

  void _check() {
    if (!widget.service.loading && !closing) {
      closing = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context);
      });
    }
  }

  @override
  void dispose() {
    widget.service.removeListener(_check);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AtmaText('Opening Sangha…'),
        const SizedBox(height: 14),
        const AtmaTextSkeleton(lines: 2, lineHeight: 11, lastLineFraction: 0.55),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const AtmaText('Cancel'),
      ),
    ],
  );
}

/// Shared Community Guidelines & Terms items displayed in Sangha gates and info sheets.
const List<(String, String)> kSanghaGuidelineItems = [
  (
    'Speak with care',
    'Be kind and respectful to all seekers. Harassment, hate speech, abuse, or explicit content is strictly prohibited.',
  ),
  (
    'Keep the source clear',
    'Name the scripture when quoting. Community reflections are not personal medical, psychological, or legal advice.',
  ),
  (
    'Protect privacy',
    'Do not share private contact details, passwords, or spam and commercial promotions.',
  ),
  (
    'Moderation & safety',
    'You can report objectionable messages or block any seeker to immediately hide their content. Moderators review reports and may remove content or suspend access.',
  ),
];

void showSanghaGuidelines(BuildContext context) => showGlassBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (sheet) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AtmaText(
            'Community guidelines',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          for (final item in kSanghaGuidelineItems) ...[
            AtmaText(
              item.$1,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            AtmaText(item.$2),
            const SizedBox(height: 14),
          ],
          AtmaFilledButton(
            onPressed: () => Navigator.pop(sheet),
            child: const AtmaText('Done'),
          ),
        ],
      ),
    ),
  ),
);

/// Mandatory acceptance sheet presented before a seeker can create or view Sangha UGC.
Future<bool> showSanghaGuidelinesAcceptanceSheet(BuildContext context) async {
  var accepted = false;
  final result = await showGlassBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => StatefulBuilder(
      builder: (sheetContext, setSheetState) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.85,
          ),
          child: Padding(
            key: const ValueKey('sangha-guidelines-gate-sheet'),
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      color: AtmaColors.accent(sheetContext),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AtmaText(
                        'Community guidelines & terms',
                        style: Theme.of(sheetContext).textTheme.titleLarge,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                AtmaText(
                  'Please review and accept these guidelines before joining or viewing Sangha discussions.',
                  style: TextStyle(color: AtmaColors.muted(sheetContext)),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final item in kSanghaGuidelineItems) ...[
                          AtmaText(
                            item.$1,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          AtmaText(item.$2),
                          const SizedBox(height: 10),
                        ],
                      ],
                    ),
                  ),
                ),
                const Divider(height: 16),
                CheckboxListTile(
                  key: const ValueKey('sangha-guidelines-checkbox'),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: accepted,
                  onChanged: (v) => setSheetState(() => accepted = v == true),
                  title: const AtmaText(
                    'I have read and agree to the Sangha Community Guidelines and Terms of Use.',
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(sheet, false),
                        child: const AtmaText('Decline'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AtmaFilledButton(
                        key: const ValueKey('sangha-guidelines-accept'),
                        onPressed: accepted
                            ? () => Navigator.pop(sheet, true)
                            : null,
                        child: const AtmaText('Accept & Join'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  return result == true;
}

/// Full-screen Community Guidelines gate shown before a signed-in user views Sangha UGC.
class SanghaGuidelinesGateView extends StatefulWidget {
  const SanghaGuidelinesGateView({
    super.key,
    required this.app,
    this.onBack,
  });

  final AppController app;
  final VoidCallback? onBack;

  @override
  State<SanghaGuidelinesGateView> createState() =>
      _SanghaGuidelinesGateViewState();
}

class _SanghaGuidelinesGateViewState extends State<SanghaGuidelinesGateView> {
  bool _accepted = false;
  bool _busy = false;

  Future<void> _submit() async {
    if (!_accepted || _busy) return;
    setState(() => _busy = true);
    try {
      await widget.app.sangha.acceptGuidelinesAndJoin();
    } catch (e) {
      if (mounted) showMessage(context, SanghaService.message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    key: const ValueKey('sangha-guidelines-gate'),
    appBar: PageHeader(
      title: 'Sangha',
      onBack: widget.onBack,
      logo: widget.onBack == null,
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
            child: GlassCard(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.shield_outlined,
                          color: AtmaColors.accent(context),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: AtmaText(
                            'Community guidelines & terms',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    AtmaText(
                      'Before viewing or sharing in Sangha, please agree to uphold a respectful, safe space for all seekers.',
                      style: TextStyle(color: AtmaColors.muted(context)),
                    ),
                    const SizedBox(height: 12),
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final item in kSanghaGuidelineItems) ...[
                              AtmaText(
                                item.$1,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              AtmaText(item.$2),
                              const SizedBox(height: 10),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const Divider(height: 16),
                    CheckboxListTile(
                      key: const ValueKey('sangha-gate-checkbox'),
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _accepted,
                      onChanged: _busy
                          ? null
                          : (v) => setState(() => _accepted = v == true),
                      title: const AtmaText(
                        'I have read and agree to the Sangha Community Guidelines and Terms of Use.',
                      ),
                    ),
                    const SizedBox(height: 8),
                    AtmaFilledButton(
                      key: const ValueKey('sangha-gate-accept'),
                      onPressed: (_accepted && !_busy) ? _submit : null,
                      child: AtmaText(
                        _busy ? 'Joining…' : 'Accept & Enter Sangha',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Shared report sheet for discussions, replies, seekers, circle chats, and private rooms.
Future<void> showSanghaReportSheet(
  BuildContext context,
  AppController app, {
  required String authorId,
  String postId = '',
  String replyId = '',
  String circleId = '',
  String roomId = '',
  String messageId = '',
  String messagePreview = '',
  bool user = false,
}) async {
  if (!await ensureSanghaMember(context, app) || !context.mounted) return;
  final isChat = messageId.isNotEmpty;
  final reasons = user
      ? const [
          'User conduct',
          'Unkind or abusive',
          'Harassment or hate',
          'Spam or promotion',
          'Personal information',
        ]
      : const [
          'Unkind or abusive',
          'Harassment or hate',
          'Unsafe advice',
          'Off-topic',
          'Spam or promotion',
          'Misleading attribution',
          'Personal information',
        ];
  final reason = await showGlassBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AtmaText(
              user
                  ? 'Report seeker'
                  : isChat
                  ? 'Report message'
                  : 'Report contribution',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 10),
            for (final item in reasons)
              ListTile(
                key: ValueKey('sangha-report-reason-$item'),
                contentPadding: EdgeInsets.zero,
                title: AtmaText(item),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.pop(sheet, item),
              ),
          ],
        ),
      ),
    ),
  );
  if (reason == null || !context.mounted) return;
  try {
    await app.sangha.repository.report(
      app.sangha.uid!,
      postId,
      replyId,
      authorId,
      reason,
      circleId: circleId,
      roomId: roomId,
      messageId: messageId,
      messagePreview: messagePreview,
    );
    if (context.mounted) showMessage(context, 'Report sent for review');
  } catch (e) {
    if (context.mounted) showMessage(context, SanghaService.message(e));
  }
}

/// Confirms and blocks a seeker so all their discussions, replies, and chat messages are hidden.
Future<bool> confirmAndBlockSanghaSeeker(
  BuildContext context,
  AppController app, {
  required String targetUid,
  String displayName = '',
}) async {
  if (!await ensureSanghaMember(context, app) || !context.mounted) return false;
  if (targetUid == app.sangha.uid) return false;
  final confirmed = await showSanghaConfirmDialog(
    context,
    title: displayName.trim().isEmpty
        ? 'Block this seeker?'
        : 'Block ${displayName.trim()}?',
    message:
        'Their discussions, replies, and chat messages will be hidden for you. You can unblock them from Sangha options.',
    confirmLabel: 'Block',
    destructive: true,
  );
  if (!confirmed || !context.mounted) return false;
  try {
    await app.sangha.changeList('blocked', targetUid, true);
    if (context.mounted) {
      showMessage(context, 'Seeker blocked. Their messages are now hidden.');
    }
    return true;
  } catch (e) {
    if (context.mounted) showMessage(context, SanghaService.message(e));
    return false;
  }
}

Future<bool> showSanghaConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Continue',
  bool destructive = false,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: AtmaText(title),
        content: AtmaText(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const AtmaText('Cancel'),
          ),
          destructive
              ? TextButton(
                  onPressed: () => Navigator.pop(dialog, true),
                  child: Text(
                    context.tr(confirmLabel),
                    style: TextStyle(
                      color: Theme.of(dialog).colorScheme.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              : AtmaFilledButton(
                  onPressed: () => Navigator.pop(dialog, true),
                  child: AtmaText(confirmLabel),
                ),
        ],
      ),
    ) ==
    true;

Future<void> showSanghaInvitePass(
  BuildContext context, {
  required String title,
  required String subtitle,
  required String code,
  required String Function(String code) shareText,
  Future<String> Function()? onRegenerate,
}) async {
  var activeCode = code;
  var renewing = false;
  await showGlassBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => StatefulBuilder(
      builder: (context, setSheetState) {
        final displayCode = formatSanghaInviteCode(activeCode);
        final dark = Theme.of(context).brightness == Brightness.dark;
        final accent = AtmaColors.accent(context);
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(Icons.qr_code_2_rounded, color: accent),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AtmaText(
                            title,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 2),
                          AtmaText(
                            subtitle,
                            translate: false,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AtmaColors.muted(context),
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: MaterialLocalizations.of(context)
                          .closeButtonLabel,
                      onPressed: renewing ? null : () => Navigator.pop(sheet),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                  decoration: BoxDecoration(
                    color: dark
                        ? AtmaColors.accentTintDark
                        : AtmaColors.accentTintLight,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            color: accent,
                            size: 15,
                          ),
                          const SizedBox(width: 6),
                          AtmaText(
                            'PRIVATE INVITE',
                            translate: false,
                            style: TextStyle(
                              color: accent,
                              fontSize: 11,
                              letterSpacing: 1.8,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: .06),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: QrImageView(
                          data: buildSanghaQrPayload(activeCode),
                          version: QrVersions.auto,
                          size: 200,
                          padding: EdgeInsets.zero,
                          backgroundColor: Colors.white,
                          semanticsLabel: context.tr('Invitation QR code'),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const AtmaText(
                        'Scan invitation code',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                        ),
                      ),
                      const SizedBox(height: 3),
                      AtmaText(
                        'or enter the invitation code below',
                        style: TextStyle(
                          color: AtmaColors.muted(context),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 5, 5, 5),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: SelectableText(
                          displayCode,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: context.tr('Copy code'),
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: displayCode),
                          );
                          if (context.mounted) {
                            showMessage(context, 'Invitation code copied.');
                          }
                        },
                        icon: const Icon(Icons.copy_rounded),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                AtmaFilledButton(
                  onPressed: renewing
                      ? null
                      : () => SharePlus.instance.share(
                          ShareParams(text: shareText(displayCode)),
                        ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.ios_share_rounded),
                      SizedBox(width: 8),
                      AtmaText('Share invitation'),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                AtmaText(
                  'Only share this with someone you trust.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AtmaColors.muted(context),
                  ),
                ),
                if (onRegenerate != null)
                  TextButton.icon(
                    onPressed: renewing
                        ? null
                        : () async {
                            setSheetState(() => renewing = true);
                            try {
                              final fresh = await onRegenerate();
                              if (context.mounted) {
                                setSheetState(() => activeCode = fresh);
                                showMessage(
                                  context,
                                  'Code updated. Previous code no longer works.',
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                showMessage(context, SanghaService.message(e));
                              }
                            } finally {
                              if (context.mounted) {
                                setSheetState(() => renewing = false);
                              }
                            }
                          },
                    icon: renewing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh_rounded),
                    label: const AtmaText('Create a new code'),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class SanghaQrScannerScreen extends StatefulWidget {
  const SanghaQrScannerScreen({super.key});

  @override
  State<SanghaQrScannerScreen> createState() => _SanghaQrScannerScreenState();
}

class _SanghaQrScannerScreenState extends State<SanghaQrScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
    formats: const [BarcodeFormat.qrCode],
  );
  bool _handled = false;
  bool _torchOn = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue?.trim() ?? '';
      if (raw.isEmpty) continue;
      final parsed = parseSanghaInviteInput(raw);
      if (parsed.isEmpty) continue;
      _handled = true;
      if (mounted) Navigator.pop(context, parsed);
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = AtmaColors.accent(context);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const AtmaText(
          'Scan QR code',
          style: TextStyle(color: Colors.white),
        ),
        actions: [
          IconButton(
            tooltip: context.tr('Toggle flash'),
            onPressed: () async {
              await _controller.toggleTorch();
              if (mounted) setState(() => _torchOn = !_torchOn);
            },
            icon: Icon(
              _torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
              color: Colors.white,
            ),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.videocam_off_outlined,
                      size: 46,
                      color: Colors.white70,
                    ),
                    const SizedBox(height: 14),
                    const AtmaText(
                      'Camera unavailable. Enter the invitation code below.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 15),
                    ),
                    const SizedBox(height: 18),
                    AtmaFilledButton(
                      onPressed: () => Navigator.pop(context),
                      child: const AtmaText('Enter code manually'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: Center(
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: accent, width: 3),
                ),
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 40,
            child: SafeArea(
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: .68),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const AtmaText(
                    'Point camera at a Sangha QR code',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<Passage?> showSanghaVersePicker(
  BuildContext context,
  AppController app,
) => showGlassBottomSheet<Passage>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _SanghaVersePicker(app: app),
);

enum _VersePickerMenu { none, scriptures, references }

class _SanghaVersePicker extends StatefulWidget {
  const _SanghaVersePicker({required this.app});
  final AppController app;
  @override
  State<_SanghaVersePicker> createState() => _SanghaVersePickerState();
}

class _SanghaVersePickerState extends State<_SanghaVersePicker> {
  final scriptureQuery = TextEditingController();
  final referenceQuery = TextEditingController();
  Scripture? scripture;
  Passage? verse;
  _VersePickerMenu openMenu = _VersePickerMenu.scriptures;

  @override
  void dispose() {
    scriptureQuery.dispose();
    referenceQuery.dispose();
    super.dispose();
  }

  List<Scripture> get _scriptures {
    final query = scriptureQuery.text.trim().toLowerCase();
    return widget.app.catalog.scriptures.where((item) {
      return query.isEmpty ||
          '${item.title} ${item.sanskrit} ${item.id}'.toLowerCase().contains(
            query,
          );
    }).toList();
  }

  List<Passage> get _verses {
    final selected = scripture;
    if (selected == null) return const [];
    final query = referenceQuery.text.trim().toLowerCase();
    return widget.app.catalog
        .versesFor(selected.id)
        .where((item) {
          return query.isEmpty ||
              '${item.location} ${item.reference} ${item.id}'
                  .toLowerCase()
                  .contains(query);
        })
        .take(60)
        .toList();
  }

  void _selectScripture(Scripture selected) {
    setState(() {
      scripture = selected;
      verse = null;
      scriptureQuery.text = selected.titleFor(widget.app.uiLanguage);
      referenceQuery.clear();
      openMenu = _VersePickerMenu.references;
    });
  }

  void _selectVerse(Passage selected) {
    setState(() {
      verse = selected;
      referenceQuery.text = selected.location;
      openMenu = _VersePickerMenu.none;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scriptures = _scriptures;
    final verses = _verses;
    final showScriptures = openMenu == _VersePickerMenu.scriptures;
    final showReferences = openMenu == _VersePickerMenu.references;
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .76,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: AtmaText(
                  'Attach a verse',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: 12),
              _VersePickerCombo(
                fieldKey: const ValueKey('sangha-scripture-combo'),
                controller: scriptureQuery,
                label: 'Scripture',
                hint: 'Search or choose scripture',
                enabled: true,
                open: showScriptures,
                onTap: () =>
                    setState(() => openMenu = _VersePickerMenu.scriptures),
                onMenuToggle: () => setState(
                  () => openMenu = showScriptures
                      ? _VersePickerMenu.none
                      : _VersePickerMenu.scriptures,
                ),
                onChanged: (_) => setState(() {
                  scripture = null;
                  verse = null;
                  referenceQuery.clear();
                  openMenu = _VersePickerMenu.scriptures;
                }),
              ),
              const SizedBox(height: 10),
              _VersePickerCombo(
                fieldKey: const ValueKey('sangha-verse-reference-combo'),
                controller: referenceQuery,
                label: 'Verse reference',
                hint: scripture == null
                    ? 'Choose a scripture first'
                    : 'Type 1.2 or choose a verse',
                enabled: scripture != null,
                open: showReferences,
                onTap: () {
                  if (scripture != null) {
                    setState(() => openMenu = _VersePickerMenu.references);
                  }
                },
                onMenuToggle: () {
                  if (scripture != null) {
                    setState(
                      () => openMenu = showReferences
                          ? _VersePickerMenu.none
                          : _VersePickerMenu.references,
                    );
                  }
                },
                onChanged: (_) => setState(() {
                  verse = null;
                  openMenu = _VersePickerMenu.references;
                }),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: showScriptures
                    ? _VersePickerList<Scripture>(
                        items: scriptures,
                        emptyTitle: 'No matching scriptures',
                        emptyBody: 'Try a different word.',
                        itemBuilder: (item) => ListTile(
                          key: ValueKey('sangha-scripture-option-${item.id}'),
                          leading: const Icon(Icons.menu_book_outlined),
                          title: AtmaText(
                            item.titleFor(widget.app.uiLanguage),
                            translate: false,
                          ),
                          trailing: item.id == scripture?.id
                              ? const Icon(Icons.check_rounded)
                              : null,
                          onTap: () => _selectScripture(item),
                        ),
                      )
                    : showReferences && scripture == null
                    ? const _PickerEmpty(
                        'Choose a scripture first',
                        'Select or search for the scripture above.',
                      )
                    : showReferences
                    ? _VersePickerList<Passage>(
                        items: verses,
                        emptyTitle: 'No matching verses',
                        emptyBody: 'Try 1.2 or another reference.',
                        itemBuilder: (item) => ListTile(
                          key: ValueKey('sangha-verse-option-${item.id}'),
                          title: AtmaText(item.location, translate: false),
                          subtitle: AtmaText(
                            item.reference,
                            translate: false,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: item.id == verse?.id
                              ? const Icon(Icons.check_rounded)
                              : null,
                          onTap: () => _selectVerse(item),
                        ),
                      )
                    : verse == null
                    ? const _PickerEmpty(
                        'Choose a verse reference',
                        'Type 1.2 or open the reference list.',
                      )
                    : ListView(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.menu_book_outlined),
                            title: AtmaText(verse!.reference, translate: false),
                            subtitle: AtmaText(
                              verse!.original,
                              translate: false,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 12),
              AtmaFilledButton(
                key: const ValueKey('sangha-attach-selected-verse'),
                onPressed: verse == null
                    ? null
                    : () => Navigator.pop(context, verse),
                child: const AtmaText('Attach selected verse'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VersePickerCombo extends StatelessWidget {
  const _VersePickerCombo({
    required this.fieldKey,
    required this.controller,
    required this.label,
    required this.hint,
    required this.enabled,
    required this.open,
    required this.onTap,
    required this.onMenuToggle,
    required this.onChanged,
  });
  final Key fieldKey;
  final TextEditingController controller;
  final String label;
  final String hint;
  final bool enabled;
  final bool open;
  final VoidCallback onTap;
  final VoidCallback onMenuToggle;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => TextField(
    key: fieldKey,
    controller: controller,
    enabled: enabled,
    onTap: onTap,
    onChanged: onChanged,
    textInputAction: TextInputAction.done,
    decoration: InputDecoration(
      labelText: context.tr(label),
      hintText: context.tr(hint),
      prefixIcon: const Icon(Icons.search_rounded),
      isDense: true,
      suffixIcon: IconButton(
        tooltip: context.tr(open ? 'Close' : 'Open'),
        onPressed: enabled ? onMenuToggle : null,
        icon: Icon(
          open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
        ),
      ),
    ),
  );
}

class _VersePickerList<T> extends StatelessWidget {
  const _VersePickerList({
    required this.items,
    required this.emptyTitle,
    required this.emptyBody,
    required this.itemBuilder,
  });
  final List<T> items;
  final String emptyTitle;
  final String emptyBody;
  final Widget Function(T item) itemBuilder;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return _PickerEmpty(emptyTitle, emptyBody);
    return ListView.builder(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: items.length,
      itemBuilder: (context, index) => itemBuilder(items[index]),
    );
  }
}

class _PickerEmpty extends StatelessWidget {
  const _PickerEmpty(this.title, this.message);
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

class SanghaAuthor extends StatefulWidget {
  const SanghaAuthor({
    super.key,
    required this.app,
    required this.uid,
    required this.fallback,
    this.alignRight = false,
  });
  final AppController app;
  final String uid, fallback;
  final bool alignRight;
  @override
  State<SanghaAuthor> createState() => _SanghaAuthorState();
}

class _SanghaAuthorState extends State<SanghaAuthor> {
  Stream<SanghaPublicProfile?>? stream;
  @override
  void initState() {
    super.initState();
    _connect();
  }

  @override
  void didUpdateWidget(covariant SanghaAuthor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uid != widget.uid) _connect();
  }

  void _connect() {
    try {
      stream = widget.app.sangha.repository.watchProfile(widget.uid);
    } catch (_) {
      stream = null;
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<SanghaPublicProfile?>(
    stream: stream,
    builder: (context, snapshot) {
      final profile = snapshot.data;
      if (snapshot.connectionState == ConnectionState.waiting &&
          profile == null) {
        return AtmaShimmerScope(
          child: Row(
            textDirection: widget.alignRight ? TextDirection.rtl : null,
            children: const [
              AtmaAvatarSkeleton(size: 30),
              SizedBox(width: 10),
              AtmaSkeletonBlock(width: 92, height: 12, radius: 6),
            ],
          ),
        );
      }
      final displayName = profile?.displayName.trim().isNotEmpty == true
          ? profile!.displayName
          : widget.fallback;
      return Row(
        textDirection: widget.alignRight ? TextDirection.rtl : null,
        children: [
          SeekerAvatar(
            avatarUrl: profile?.avatarUrl,
            displayName: displayName,
            size: 30,
            fallbackToEmblem: false,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: widget.alignRight
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                AtmaText(
                  displayName,
                  translate: false,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}
