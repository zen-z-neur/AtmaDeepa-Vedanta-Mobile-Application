import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../content_catalog.dart';
import '../ui_components.dart';

/// Shared frosted bottom navigation dock used across Verse Reading and Book
/// Chapter Reading so navigation controls look and feel identical.
class ReaderBottomNavDock extends StatelessWidget {
  const ReaderBottomNavDock({
    super.key,
    required this.hasPrev,
    required this.hasNext,
    required this.prevTooltip,
    required this.nextTooltip,
    required this.onPrev,
    required this.onNext,
    required this.onCenterTap,
    required this.topLabel,
    required this.mainLabel,
    this.translateMainLabel = true,
  });

  final bool hasPrev;
  final bool hasNext;
  final String prevTooltip;
  final String nextTooltip;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onCenterTap;
  final String topLabel;
  final String mainLabel;
  final bool translateMainLabel;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: dark ? AtmaColors.navDark : AtmaColors.navLight,
        borderRadius: BorderRadius.circular(28),
      ),
          child: Row(
            children: [
              _ReaderNavCircleButton(
                enabled: hasPrev,
                tooltip: prevTooltip,
                icon: Icons.arrow_back_rounded,
                onPressed: onPrev,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: onCenterTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (topLabel.trim().isNotEmpty) ...[
                          AtmaText(
                            topLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              height: 1.2,
                              color: AtmaColors.muted(context),
                            ),
                          ),
                          const SizedBox(height: 2),
                        ],
                        AtmaText(
                          mainLabel,
                          translate: translateMainLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _ReaderNavCircleButton(
                enabled: hasNext,
                tooltip: nextTooltip,
                icon: Icons.arrow_forward_rounded,
                onPressed: onNext,
              ),
            ],
          ),
        );
  }
}

class _ReaderNavCircleButton extends StatelessWidget {
  const _ReaderNavCircleButton({
    required this.enabled,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final bool enabled;
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fill = AtmaColors.actionColors[Theme.of(context).brightness]!.first;
    return Container(
      decoration: ShapeDecoration(
        color: enabled ? fill : AtmaColors.subtleSurface(context),
        shape: const CircleBorder(),
      ),
      child: IconButton(
        style: IconButton.styleFrom(
          foregroundColor: AtmaColors.onAction,
          disabledForegroundColor: (dark ? Colors.white : Colors.black)
              .withValues(alpha: 0.25),
          shape: const CircleBorder(),
          padding: const EdgeInsets.all(10),
        ),
        tooltip: tooltip,
        onPressed: enabled ? onPressed : null,
        icon: Icon(icon, size: 20),
      ),
    );
  }
}

/// Pinned sliver header holding the floating reading-language pill switcher.
class PinnedLanguageSwitcherDelegate extends SliverPersistentHeaderDelegate {
  PinnedLanguageSwitcherDelegate({
    required this.child,
    required this.topGap,
    required this.height,
  });

  final Widget child;
  final double topGap;
  final double height;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return SizedBox(
      height: height,
      child: Padding(
        padding: EdgeInsets.only(top: topGap, bottom: 6),
        child: Center(child: child),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant PinnedLanguageSwitcherDelegate oldDelegate) {
    return oldDelegate.height != height ||
        oldDelegate.topGap != topGap ||
        oldDelegate.child != child;
  }
}

/// Shared floating `EN | HI | NE` language pill switcher used across both
/// canonical verse study and book chapter reading.
class StudyLanguagePill extends StatelessWidget {
  const StudyLanguagePill({
    super.key,
    required this.app,
    required this.scripture,
    this.pillKey,
    this.itemKeyPrefix = 'study_lang',
  });

  final AppController app;
  final Scripture scripture;
  final Key? pillKey;
  final String itemKeyPrefix;

  static List<(AppLanguage, String, String)> optionsFor(Scripture scripture) {
    const allOptions = [
      (AppLanguage.english, 'EN', 'English'),
      (AppLanguage.hindi, 'HI', 'Hindi · हिन्दी'),
      (AppLanguage.nepali, 'NE', 'Nepali · नेपाली'),
    ];
    if (scripture.isCoreVedanta) return allOptions;
    final filtered = allOptions
        .where((opt) => scripture.availableLanguages.contains(opt.$1.code))
        .toList();
    return filtered.isEmpty ? allOptions : filtered;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final options = optionsFor(scripture);
        if (!scripture.isCoreVedanta && options.length <= 1) {
          return const SizedBox.shrink();
        }
        final current = options.any((o) => o.$1 == app.readingLanguage)
            ? app.readingLanguage
            : options.first.$1;

        final selectedBg =
            AtmaColors.actionColors[Theme.of(context).brightness]!.first;
        return Center(
          child: Container(
            key: pillKey,
            padding: const EdgeInsets.all(3.5),
            decoration: BoxDecoration(
              color: AtmaColors.subtleSurface(context),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (lang, label, tooltip) in options)
                  Tooltip(
                    message: tooltip,
                    child: InkWell(
                      key: ValueKey('${itemKeyPrefix}_${lang.code}'),
                      borderRadius: BorderRadius.circular(AtmaTokens.radiusSm),
                      onTap: () {
                        if (current != lang) {
                          HapticFeedback.selectionClick();
                          app.setReadingLanguage(lang);
                        }
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeInOut,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: current == lang ? selectedBg : null,
                          borderRadius: BorderRadius.circular(
                            AtmaTokens.radiusSm,
                          ),
                        ),
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: current == lang
                                ? FontWeight.w600
                                : FontWeight.w500,
                            letterSpacing: 0.5,
                            color: current == lang
                                ? AtmaColors.onAction
                                : AtmaColors.muted(context),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Shared bottom sheet for switching to another scripture from either the
/// Verse Reader or Book Chapter Reader.
class ReaderScripturePickerSheet extends StatefulWidget {
  const ReaderScripturePickerSheet({
    super.key,
    required this.app,
    required this.currentScriptureId,
  });

  final AppController app;
  final String currentScriptureId;

  @override
  State<ReaderScripturePickerSheet> createState() =>
      _ReaderScripturePickerSheetState();
}

class _ReaderScripturePickerSheetState
    extends State<ReaderScripturePickerSheet> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: sheetHeight(context),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: AtmaText(
                      'Choose scripture',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: context.tr('Close'),
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                onChanged: (v) => setState(() => query = v),
                decoration: InputDecoration(
                  hintText: context.tr('Search scriptures'),
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                children: [
                  for (final s in widget.app.catalog.scriptures.where(
                    (s) => s.matchesSearch(query),
                  ))
                    ListTile(
                      leading: BookThumbnail(
                        assetPath: s.coverAssetPath,
                        width: 34,
                        height: 48,
                        elevation: 2.5,
                        fallbackSymbol: s.symbol,
                        fallbackTitle: s.latinMonogram,
                      ),
                      title: AtmaText(
                        s.titleFor(
                          widget.app.uiLanguage != AppLanguage.english
                              ? widget.app.uiLanguage
                              : widget.app.readingLanguage,
                        ),
                        translate: false,
                      ),
                      subtitle:
                          (widget.app.uiLanguage != AppLanguage.english ||
                              widget.app.readingLanguage != AppLanguage.english)
                          ? AtmaText(s.title, translate: false)
                          : (s.sanskrit.isNotEmpty
                                ? AtmaText(s.sanskrit, translate: false)
                                : null),
                      trailing: s.id == widget.currentScriptureId
                          ? const Icon(Icons.check_rounded)
                          : null,
                      onTap: () {
                        Navigator.pop(context);
                        widget.app.openScripture(s.id);
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
