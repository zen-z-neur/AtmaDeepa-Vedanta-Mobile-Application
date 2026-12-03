import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../content_catalog.dart';
import '../ui_components.dart';
import 'sangha_models.dart';
import 'sangha_widgets.dart';

Color sanghaChatCanvas(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFF171411)
    : const Color(0xFFF4EEE7);

Color sanghaIncomingBubble(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFF29241F)
    : const Color(0xFFFFFBF7);

Color sanghaOutgoingBubble(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFF66351F)
    : const Color(0xFFFFDCCB);

String sanghaFormatTime(BuildContext context, DateTime date) =>
    TimeOfDay.fromDateTime(date.toLocal()).format(context);

String sanghaFormatShortDate(BuildContext context, DateTime date) =>
    MaterialLocalizations.of(context).formatShortDate(date.toLocal());

String sanghaDateDividerLabel(BuildContext context, DateTime date) {
  final local = date.toLocal();
  final now = DateTime.now();
  if (DateUtils.isSameDay(local, now)) return context.tr('Today');
  if (DateUtils.isSameDay(local, now.subtract(const Duration(days: 1)))) {
    return context.tr('Yesterday');
  }
  return sanghaFormatShortDate(context, date);
}

class SanghaChatDatePill extends StatelessWidget {
  const SanghaChatDatePill({super.key, required this.date});
  final DateTime date;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: sanghaIncomingBubble(context).withValues(alpha: .9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: AtmaText(
          sanghaDateDividerLabel(context, date),
          translate: false,
          style: TextStyle(fontSize: 12, color: AtmaColors.muted(context)),
        ),
      ),
    ),
  );
}

class SanghaChatBubble extends StatelessWidget {
  const SanghaChatBubble({
    super.key,
    required this.app,
    required this.message,
    this.showAuthor = true,
    this.canDelete = false,
    this.onReply,
    this.onDelete,
    this.onReport,
    this.onBlock,
    this.onRetry,
  });

  final AppController app;
  final SanghaChatMessage message;
  final bool showAuthor;
  final bool canDelete;
  final VoidCallback? onReply;
  final Future<void> Function()? onDelete;
  final Future<void> Function()? onReport;
  final Future<void> Function()? onBlock;
  final VoidCallback? onRetry;

  Future<void> _openVerse(BuildContext context) async {
    if (message.verseId.isEmpty) return;
    var verse = app.catalog.findPassage(message.verseId);
    if (verse == null) {
      await app.fetchVerseForLanguage(
        message.verseId,
        app.readingLanguage.code,
      );
      verse = app.findLoadedPassage(message.verseId);
    }
    if (!context.mounted) return;
    if (verse == null) {
      showMessage(
        context,
        'This verse is not available in your current edition.',
      );
      return;
    }
    app.openPassage(message.verseId);
  }

  Future<void> _handleOption(BuildContext context, String value) async {
    if (value == 'retry' && onRetry != null) {
      onRetry!();
    } else if (value == 'copy') {
      await Clipboard.setData(ClipboardData(text: message.body));
      if (context.mounted) showMessage(context, 'Copied');
    } else if (value == 'delete' && onDelete != null) {
      await onDelete!();
    } else if (value == 'report' && onReport != null) {
      await onReport!();
    } else if (value == 'block' && onBlock != null) {
      await onBlock!();
    }
  }

  Widget _buildDeliveryMark(BuildContext context, Color accent, Color muted) {
    final sending = message.isSending;
    final label = context.tr(sending ? 'Sending' : 'Sent');
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Tooltip(
        message: label,
        child: Semantics(
          label: label,
          child: Icon(
            sending
                ? Icons.radio_button_unchecked_rounded
                : Icons.check_circle_rounded,
            key: ValueKey(
              sending
                  ? 'chat-status-sending-${message.id}'
                  : 'chat-status-sent-${message.id}',
            ),
            size: 14,
            color: sending
                ? muted.withValues(alpha: .78)
                : accent.withValues(alpha: .88),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mine = message.uid == app.sangha.uid && app.sangha.uid != null;
    final accent = AtmaColors.accent(context);
    final foreground = Theme.of(context).colorScheme.onSurface;
    final muted = AtmaColors.muted(context);
    final errorColor = Theme.of(context).colorScheme.error;
    final showFailedNotice = mine && message.isFailed;
    final showDeliveryMark = mine && !message.isFailed;
    final effectiveOnReply = (message.isSending || message.isFailed)
        ? null
        : onReply;

    final bubbleWidget = Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: mine
              ? sanghaOutgoingBubble(context)
              : sanghaIncomingBubble(context),
          border: showFailedNotice
              ? Border.all(color: errorColor.withValues(alpha: .48), width: 1)
              : null,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(mine ? 18 : 5),
            bottomRight: Radius.circular(mine ? 5 : 18),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .045),
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: InkWell(
          key: ValueKey('chat-bubble-${message.id}'),
          onTap: showFailedNotice ? onRetry : null,
          onLongPress: effectiveOnReply,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 9, 12, 7),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!mine && showAuthor) ...[
                  SanghaAuthor(
                    app: app,
                    uid: message.uid,
                    fallback: message.nickname,
                  ),
                  const SizedBox(height: 6),
                ],
                if (message.quote.isNotEmpty)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 7),
                    padding: const EdgeInsets.fromLTRB(9, 6, 8, 6),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: .09),
                      border: Border(left: BorderSide(color: accent, width: 3)),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: AtmaText(
                      message.quote,
                      translate: false,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                  ),
                AtmaText(
                  message.body,
                  translate: false,
                  style: AtmaType.forText(
                    message.body,
                    TextStyle(color: foreground, fontSize: 15, height: 1.38),
                  ),
                ),
                if (message.verseId.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  InkWell(
                    borderRadius: BorderRadius.circular(9),
                    onTap: () => _openVerse(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: .09),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.menu_book_outlined,
                            size: 15,
                            color: accent,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: AtmaText(
                              message.verseReference.isEmpty
                                  ? message.verseId
                                  : message.verseReference,
                              translate: false,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: accent,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 15,
                            color: accent,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    AtmaText(
                      sanghaFormatTime(context, message.createdAt),
                      translate: false,
                      style: TextStyle(fontSize: 10.5, color: muted),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: .84,
          child: Column(
            crossAxisAlignment: mine
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Flexible(child: bubbleWidget),
                  if (showDeliveryMark) ...[
                    const SizedBox(width: 4),
                    _buildDeliveryMark(context, accent, muted),
                  ],
                ],
              ),
              if (showFailedNotice)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Semantics(
                    liveRegion: true,
                    button: onRetry != null,
                    label:
                        '${context.tr('Not sent')}. ${context.tr('Retry sending')}',
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        key: ValueKey('chat-retry-${message.id}'),
                        borderRadius: BorderRadius.circular(10),
                        onTap: onRetry,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          child: Wrap(
                            alignment: WrapAlignment.end,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 5,
                            runSpacing: 2,
                            children: [
                              Icon(
                                Icons.error_rounded,
                                key: ValueKey('chat-failed-icon-${message.id}'),
                                size: 14,
                                color: errorColor,
                              ),
                              AtmaText(
                                'Not sent',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: errorColor,
                                ),
                              ),
                              if (onRetry != null) ...[
                                Text(
                                  '·',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: errorColor,
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.refresh_rounded,
                                      size: 13,
                                      color: errorColor,
                                    ),
                                    const SizedBox(width: 2),
                                    Flexible(
                                      child: AtmaText(
                                        'Retry',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: errorColor,
                                          decoration: TextDecoration.underline,
                                          decorationColor: errorColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              SizedBox(
                height: 32,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (effectiveOnReply != null)
                      IconButton(
                        key: ValueKey('quote-${message.id}'),
                        tooltip: context.tr('Reply'),
                        onPressed: effectiveOnReply,
                        style: IconButton.styleFrom(
                          minimumSize: const Size(32, 32),
                          padding: const EdgeInsets.all(5),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        icon: const Icon(Icons.reply_rounded, size: 17),
                      ),
                    PopupMenuButton<String>(
                      key: ValueKey('sangha-msg-options-${message.id}'),
                      tooltip: context.tr('Message options'),
                      icon: const Icon(Icons.more_horiz_rounded, size: 17),
                      padding: EdgeInsets.zero,
                      onSelected: (value) => _handleOption(context, value),
                      itemBuilder: (_) => [
                        if (showFailedNotice && onRetry != null)
                          const PopupMenuItem(
                            value: 'retry',
                            child: AtmaText('Retry sending'),
                          ),
                        const PopupMenuItem(
                          value: 'copy',
                          child: AtmaText('Copy'),
                        ),
                        if (canDelete && onDelete != null)
                          PopupMenuItem(
                            value: 'delete',
                            child: Text(
                              context.tr('Delete message'),
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        if (!mine && onReport != null)
                          const PopupMenuItem(
                            value: 'report',
                            child: AtmaText('Report message'),
                          ),
                        if (!mine && onBlock != null)
                          PopupMenuItem(
                            value: 'block',
                            child: Text(
                              context.tr('Block seeker'),
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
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
}

class SanghaChatComposerBar extends StatelessWidget {
  const SanghaChatComposerBar({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.sending,
    required this.onSend,
    required this.onPickVerse,
    required this.onClearVerse,
    this.verse,
    this.quotedSender = '',
    this.quotedBody = '',
    this.onClearQuote,
    this.onCheckIn,
    this.error,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool sending;
  final VoidCallback onSend;
  final VoidCallback onPickVerse;
  final VoidCallback onClearVerse;
  final Passage? verse;
  final String quotedSender;
  final String quotedBody;
  final VoidCallback? onClearQuote;
  final VoidCallback? onCheckIn;
  final String? error;

  void _openShareSheet(BuildContext context) {
    showGlassBottomSheet<void>(
      context: context,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                key: const ValueKey('sangha-chat-attach-verse'),
                leading: const Icon(Icons.menu_book_outlined),
                title: const AtmaText('Attach a verse'),
                onTap: () {
                  Navigator.pop(sheet);
                  onPickVerse();
                },
              ),
              if (onCheckIn != null)
                ListTile(
                  leading: const Icon(Icons.today_outlined),
                  title: const AtmaText('Weekly check-in'),
                  onTap: () {
                    Navigator.pop(sheet);
                    onCheckIn!();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Container(
      padding: const EdgeInsets.fromLTRB(8, 7, 8, 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: Theme.of(context).dividerColor.withValues(alpha: 0.2),
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (quotedSender.isNotEmpty)
            Container(
              margin: const EdgeInsets.fromLTRB(44, 0, 42, 6),
              padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
              decoration: BoxDecoration(
                color: sanghaChatCanvas(context),
                border: Border(
                  left: BorderSide(color: AtmaColors.accent(context), width: 3),
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AtmaText(
                          quotedSender,
                          translate: false,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AtmaColors.accent(context),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        AtmaText(
                          quotedBody,
                          translate: false,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AtmaColors.muted(context),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: MaterialLocalizations.of(context)
                        .cancelButtonLabel,
                    onPressed: sending ? null : onClearQuote,
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
                ],
              ),
            ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: Semantics(
                liveRegion: true,
                child: AtmaText(
                  error!,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ),
            ),
          if (verse != null)
            Row(
              children: [
                const SizedBox(width: 10),
                Icon(
                  Icons.menu_book_outlined,
                  size: 18,
                  color: AtmaColors.accent(context),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AtmaText(
                    verse!.reference,
                    translate: false,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: context.tr('Remove verse'),
                  onPressed: sending ? null : onClearVerse,
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
              ],
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              IconButton(
                key: const ValueKey('sangha-share-options'),
                tooltip: context.tr('Share with Sangha'),
                onPressed: sending ? null : () => _openShareSheet(context),
                style: IconButton.styleFrom(
                  backgroundColor: sanghaChatCanvas(context),
                  minimumSize: const Size(42, 42),
                ),
                icon: const Icon(Icons.add_rounded, size: 22),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: TextField(
                  key: const ValueKey('sangha-chat-input'),
                  focusNode: focusNode,
                  controller: controller,
                  enabled: !sending,
                  minLines: 1,
                  maxLines: 5,
                  keyboardType: TextInputType.multiline,
                  maxLength: 4000,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.newline,
                  decoration: InputDecoration(
                    hintText: context.tr('Message…'),
                    hintMaxLines: 1,
                    counterText: '',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    filled: true,
                    fillColor: sanghaChatCanvas(context),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: BorderSide(
                        color: AtmaColors.accent(context)
                            .withValues(alpha: .45),
                      ),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (context, value, _) => AtmaFilledIconButton(
                  key: const ValueKey('sangha-chat-send'),
                  tooltip: context.tr('Send'),
                  onPressed:
                      sending || (value.text.trim().isEmpty && verse == null)
                      ? null
                      : onSend,
                  icon: sending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AtmaColors.onAction,
                          ),
                        )
                      : const Icon(Icons.send_rounded, size: 19),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
