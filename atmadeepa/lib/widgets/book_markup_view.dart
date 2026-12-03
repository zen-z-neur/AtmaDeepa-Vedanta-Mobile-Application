import 'package:flutter/material.dart';

import '../app_localizations.dart';
import '../app_theme.dart';
import '../content_catalog.dart';
import '../ui_components.dart';

export '../content_catalog.dart'
    show
        BookContentSegment,
        BookSegmentKind,
        extractBookShlokas,
        parseBookMarkup;

final RegExp _boldItalicBookPattern = RegExp(r'\*\*(.+?)\*\*|\*(.+?)\*');
final RegExp _dialogueSpeakerPattern = RegExp(r'^([^:\n—]{2,40})(:|—)\s+');
final RegExp _numberedListPattern = RegExp(r'^(\d+[.)])\s+(.*)$');
final RegExp _bulletListPattern = RegExp(r'^[-•*]\s+(.*)$');

/// Builds an [InlineSpan] supporting lightweight `**bold**` and `*italic*`
/// emphasis inside book prose, dialogues, quotes, and notes.
TextSpan buildFormattedBookSpan(String text, TextStyle baseStyle) {
  final children = <InlineSpan>[];
  var cursor = 0;

  for (final m in _boldItalicBookPattern.allMatches(text)) {
    if (m.start > cursor) {
      children.add(
        TextSpan(text: text.substring(cursor, m.start), style: baseStyle),
      );
    }
    final boldText = m.group(1);
    final italicText = m.group(2);
    if (boldText != null) {
      children.add(
        TextSpan(
          text: boldText,
          style: baseStyle.copyWith(fontWeight: FontWeight.w700),
        ),
      );
    } else if (italicText != null) {
      children.add(
        TextSpan(
          text: italicText,
          style: baseStyle.copyWith(fontStyle: FontStyle.italic),
        ),
      );
    }
    cursor = m.end;
  }

  if (cursor < text.length) {
    children.add(TextSpan(text: text.substring(cursor), style: baseStyle));
  }
  if (children.isEmpty) {
    return TextSpan(text: text, style: baseStyle);
  }
  return TextSpan(children: children, style: baseStyle);
}

/// Renders a list of [BookContentSegment]s in clean book-style formatting.
class BookMarkupView extends StatelessWidget {
  const BookMarkupView({
    super.key,
    required this.rawText,
    required this.fontScale,
    this.sanskritFont = 'NotoSerifDevanagari',
    this.spacing = 16,
  });

  final String rawText;
  final double fontScale;
  final String sanskritFont;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final segments = parseBookMarkup(rawText);
    if (segments.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < segments.length; i++) ...[
          BookSegmentWidget(
            segment: segments[i],
            fontScale: fontScale,
            sanskritFont: sanskritFont,
          ),
          if (i < segments.length - 1)
            SizedBox(
              height:
                  (segments[i].kind == BookSegmentKind.shloka ||
                      segments[i].kind == BookSegmentKind.mantra)
                  ? spacing + 4
                  : spacing,
            ),
        ],
      ],
    );
  }
}

/// Renders a single [BookContentSegment] according to its semantic kind.
class BookSegmentWidget extends StatelessWidget {
  const BookSegmentWidget({
    super.key,
    required this.segment,
    required this.fontScale,
    this.sanskritFont = 'NotoSerifDevanagari',
    this.transliteration = '',
    this.meaning = '',
    this.onPlay,
    this.isPlaying = false,
    this.isProcessing = false,
  });

  final BookContentSegment segment;
  final double fontScale;
  final String sanskritFont;
  final String transliteration;
  final String meaning;
  final VoidCallback? onPlay;
  final bool isPlaying;
  final bool isProcessing;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = AtmaColors.accent(context);
    final isEnglish = context.appLanguage == AppLanguage.english;

    switch (segment.kind) {
      case BookSegmentKind.heading:
        return Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 3.5,
                height: 20 * fontScale,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  segment.text,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: 19 * fontScale,
                    fontWeight: FontWeight.w800,
                    height: 1.35,
                    color: AtmaColors.headingContrast(context),
                  ),
                ),
              ),
            ],
          ),
        );

      case BookSegmentKind.shloka:
      case BookSegmentKind.mantra:
        final isMantra = segment.kind == BookSegmentKind.mantra;
        final badgeText = isMantra
            ? (isEnglish ? 'SACRED MANTRA' : 'मन्त्रः')
            : (isEnglish ? 'SHLOKA' : 'श्लोकः');
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: dark
                  ? const [Color(0xFF381F15), Color(0xFF26130B)]
                  : const [Color(0xFFFFF1E5), Color(0xFFF9D8C2)],
            ),
            border: Border.all(
              color: accent.withValues(alpha: dark ? 0.28 : 0.18),
              width: 1,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'ॐ',
                      style: TextStyle(
                        fontFamily: AtmaType.scriptureFamily,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        height: 1,
                        color: AtmaColors.headingContrast(context),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      badgeText,
                      style: TextStyle(
                        fontFamily: isEnglish
                            ? AtmaType.uiFamily
                            : AtmaType.devanagariFamily,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: isEnglish ? 1.8 : 0.6,
                        color: accent,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SelectableText(
                segment.text,
                textAlign: TextAlign.center,
                scrollPhysics: const NeverScrollableScrollPhysics(),
                style: AtmaType.scripture(
                  fontName: sanskritFont,
                  size: 19 * fontScale,
                  weight: FontWeight.w600,
                  height: 1.58,
                  color: dark
                      ? const Color(0xFFFFF6EE)
                      : const Color(0xFF1E1008),
                ),
              ),
              if (onPlay != null) ...[
                const SizedBox(height: 18),
                Center(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(24),
                      onTap: onPlay,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          decoration: ShapeDecoration(
                            gradient: isPlaying
                                ? LinearGradient(
                                    colors: dark
                                        ? const [
                                            Color(0xFFE65100),
                                            Color(0xFFC2410C),
                                          ]
                                        : const [
                                            Color(0xFFF97316),
                                            Color(0xFFEA580C),
                                          ],
                                  )
                                : AtmaColors.actionFill(context),
                            shape: const StadiumBorder(),
                            shadows: [
                              BoxShadow(
                                color:
                                    (isPlaying
                                            ? const Color(0xFFF97316)
                                            : AtmaColors.accent(context))
                                        .withValues(
                                          alpha: dark ? 0.45 : 0.32,
                                        ),
                                blurRadius: isPlaying ? 16 : 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isProcessing)
                                const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AtmaColors.onAction,
                                  ),
                                )
                              else if (isPlaying)
                                const Icon(
                                  Icons.graphic_eq_rounded,
                                  size: 20,
                                  color: AtmaColors.onAction,
                                )
                              else
                                const Icon(
                                  Icons.play_arrow_rounded,
                                  size: 20,
                                  color: AtmaColors.onAction,
                                ),
                              const SizedBox(width: 8),
                              Text(
                                isProcessing
                                    ? context.tr('Processing...')
                                    : isPlaying
                                    ? context.tr('Chanting... · Stop')
                                    : context.tr('Play chant'),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AtmaColors.onAction,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              if (transliteration.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  transliteration.trim(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5 * fontScale,
                    fontStyle: FontStyle.italic,
                    height: 1.5,
                    color: AtmaColors.muted(context),
                  ),
                ),
              ],
              if (meaning.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Divider(
                  height: 1,
                  color: accent.withValues(alpha: dark ? 0.22 : 0.16),
                ),
                const SizedBox(height: 10),
                Text(
                  meaning.trim(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15 * fontScale,
                    height: 1.65,
                    color: dark
                        ? const Color(0xFFEDE0D6)
                        : const Color(0xFF2B1A10),
                  ),
                ),
              ],
            ],
          ),
        );

      case BookSegmentKind.dialogue:
        final baseDialogueStyle = TextStyle(
          fontSize: 16.5 * fontScale,
          height: 1.78,
          fontStyle: FontStyle.italic,
          color: dark ? const Color(0xFFE6D6CA) : const Color(0xFF332117),
        );
        return Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          decoration: BoxDecoration(
            color: dark
                ? const Color(0xFF241711).withValues(alpha: 0.45)
                : const Color(0xFFFFF8F1).withValues(alpha: 0.72),
            borderRadius: const BorderRadius.only(
              topRight: Radius.circular(14),
              bottomRight: Radius.circular(14),
            ),
            border: Border(
              left: BorderSide(color: accent.withValues(alpha: 0.75), width: 3),
            ),
          ),
          child: SelectableText.rich(
            _buildDialogueSpan(segment.text, baseDialogueStyle, accent),
            scrollPhysics: const NeverScrollableScrollPhysics(),
          ),
        );

      case BookSegmentKind.quote:
        final baseQuoteStyle = TextStyle(
          fontSize: 16 * fontScale,
          height: 1.75,
          fontStyle: FontStyle.italic,
          color: dark ? const Color(0xFFF3E4D7) : const Color(0xFF2E1B11),
        );
        return Panel(
          tinted: true,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.format_quote_rounded,
                size: 20,
                color: accent.withValues(alpha: 0.85),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SelectableText.rich(
                  buildFormattedBookSpan(segment.text, baseQuoteStyle),
                  scrollPhysics: const NeverScrollableScrollPhysics(),
                ),
              ),
            ],
          ),
        );

      case BookSegmentKind.note:
        final isMoral = segment.label == 'MORAL';
        final isPhala = segment.label == 'PHALASHRUTI';
        final noteHeader = isMoral
            ? context.tr('Moral & Takeaway')
            : isPhala
            ? context.tr('Phalaśruti')
            : null;
        final noteStyle = TextStyle(
          fontSize: 15.5 * fontScale,
          height: 1.7,
          fontWeight: FontWeight.w500,
          color: dark ? const Color(0xFFF3E4D7) : const Color(0xFF2E1B11),
        );
        return Panel(
          tinted: true,
          padding: const EdgeInsets.all(15),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: dark ? 0.22 : 0.12),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  isMoral
                      ? Icons.lightbulb_outline_rounded
                      : Icons.auto_awesome_outlined,
                  size: 16,
                  color: accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (noteHeader != null) ...[
                      Text(
                        noteHeader.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                          color: accent,
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                    SelectableText.rich(
                      buildFormattedBookSpan(segment.text, noteStyle),
                      scrollPhysics: const NeverScrollableScrollPhysics(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

      case BookSegmentKind.list:
        final items = segment.text
            .split('\n')
            .map((l) => l.trim())
            .where((l) => l.isNotEmpty)
            .toList();
        final itemStyle = TextStyle(
          fontSize: 16.5 * fontScale,
          height: 1.78,
          color: dark ? const Color(0xFFEDE0D6) : const Color(0xFF23160F),
        );
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final line in items) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _buildListLine(line, itemStyle, accent),
                ),
              ],
            ],
          ),
        );

      case BookSegmentKind.paragraph:
        final paraStyle = TextStyle(
          fontSize: 17 * fontScale,
          height: 1.85,
          letterSpacing: 0.1,
          color: dark ? const Color(0xFFEDE0D6) : const Color(0xFF23160F),
        );
        return SelectableText.rich(
          buildFormattedBookSpan(segment.text, paraStyle),
          textAlign: TextAlign.justify,
          scrollPhysics: const NeverScrollableScrollPhysics(),
        );
    }
  }

  TextSpan _buildDialogueSpan(String raw, TextStyle baseStyle, Color accent) {
    final speakerMatch = _dialogueSpeakerPattern.firstMatch(raw);
    if (speakerMatch == null) {
      return buildFormattedBookSpan(raw, baseStyle);
    }
    final prefix = speakerMatch.group(0)!;
    final rest = raw.substring(prefix.length);
    return TextSpan(
      children: [
        TextSpan(
          text: prefix,
          style: baseStyle.copyWith(
            fontWeight: FontWeight.w700,
            fontStyle: FontStyle.normal,
            color: accent,
          ),
        ),
        buildFormattedBookSpan(rest, baseStyle),
      ],
    );
  }

  Widget _buildListLine(String line, TextStyle baseStyle, Color accent) {
    final numberedMatch = _numberedListPattern.firstMatch(line);
    final bulletMatch = _bulletListPattern.firstMatch(line);
    final marker = numberedMatch != null ? numberedMatch.group(1)! : '•';
    final body = numberedMatch != null
        ? numberedMatch.group(2)!
        : (bulletMatch?.group(1) ?? line);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: numberedMatch != null ? 28 : 18,
          child: Text(
            marker,
            style: baseStyle.copyWith(
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
        ),
        Expanded(
          child: SelectableText.rich(
            buildFormattedBookSpan(body, baseStyle),
            scrollPhysics: const NeverScrollableScrollPhysics(),
          ),
        ),
      ],
    );
  }
}
