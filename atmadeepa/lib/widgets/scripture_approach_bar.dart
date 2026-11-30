import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';

/// Minimal floating pill switcher at the bottom of verse-based scripture views
/// to shift seamlessly between Verse Reading, Grantha Vaani, and Quick Read.
class ScriptureApproachBar extends StatelessWidget {
  const ScriptureApproachBar({
    super.key,
    required this.current,
    required this.onSelect,
  });

  final ScriptureReadingMode current;
  final ValueChanged<ScriptureReadingMode> onSelect;

  static const _options = [
    _ApproachOption(
      value: ScriptureReadingMode.verseReading,
      label: 'Verse Reading',
      itemKey: ValueKey('approach_mode_verse_reading'),
    ),
    _ApproachOption(
      value: ScriptureReadingMode.granthaVaani,
      label: 'Grantha Vaani',
      itemKey: ValueKey('approach_mode_grantha_vaani'),
    ),
    _ApproachOption(
      value: ScriptureReadingMode.quickRead,
      label: 'Quick Read',
      itemKey: ValueKey('approach_mode_quick_read'),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return _FloatingApproachPillBar<ScriptureReadingMode>(
      barKey: const ValueKey('scripture_approach_bar'),
      current: current,
      options: _options,
      onSelect: onSelect,
    );
  }
}

/// Matching 2-option floating pill switcher for Book-type chapters that contain
/// embedded shlokas: toggles between Book Reading and Grantha Vaani chanting.
class BookApproachBar extends StatelessWidget {
  const BookApproachBar({
    super.key,
    required this.isGranthaVaani,
    required this.onSelectBookReading,
    required this.onSelectGranthaVaani,
  });

  final bool isGranthaVaani;
  final VoidCallback onSelectBookReading;
  final VoidCallback onSelectGranthaVaani;

  @override
  Widget build(BuildContext context) {
    final current = isGranthaVaani
        ? ScriptureReadingMode.granthaVaani
        : ScriptureReadingMode.verseReading;
    return _FloatingApproachPillBar<ScriptureReadingMode>(
      barKey: const ValueKey('book_approach_bar'),
      current: current,
      options: const [
        _ApproachOption(
          value: ScriptureReadingMode.verseReading,
          label: 'Book Reading',
          itemKey: ValueKey('book_approach_mode_reading'),
        ),
        _ApproachOption(
          value: ScriptureReadingMode.granthaVaani,
          label: 'Grantha Vaani',
          itemKey: ValueKey('book_approach_mode_grantha_vaani'),
        ),
      ],
      onSelect: (mode) {
        if (mode == ScriptureReadingMode.granthaVaani) {
          onSelectGranthaVaani();
        } else {
          onSelectBookReading();
        }
      },
    );
  }
}

class _ApproachOption<T> {
  const _ApproachOption({
    required this.value,
    required this.label,
    required this.itemKey,
  });

  final T value;
  final String label;
  final Key itemKey;
}

class _FloatingApproachPillBar<T> extends StatelessWidget {
  const _FloatingApproachPillBar({
    required this.barKey,
    required this.current,
    required this.options,
    required this.onSelect,
  });

  final Key barKey;
  final T current;
  final List<_ApproachOption<T>> options;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final maxWidth = math.max(0.0, MediaQuery.sizeOf(context).width - 32);

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Container(
          key: barKey,
          padding: const EdgeInsets.all(3.5),
          decoration: BoxDecoration(
            color: dark
                ? const Color(0xFF261811).withValues(alpha: 0.92)
                : const Color(0xFFF3ECE4).withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: dark ? 0.30 : 0.07),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final option in options)
                  InkWell(
                    key: option.itemKey,
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      if (current != option.value) {
                        HapticFeedback.selectionClick();
                        onSelect(option.value);
                      }
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeInOut,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6.5,
                      ),
                      decoration: BoxDecoration(
                        gradient: current == option.value
                            ? AtmaColors.actionFill(context)
                            : null,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        context.tr(option.label),
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: current == option.value
                              ? FontWeight.w700
                              : FontWeight.w600,
                          letterSpacing: 0.15,
                          color: current == option.value
                              ? AtmaColors.onAction
                              : (dark
                                    ? const Color(0xFFC9B6AA)
                                    : const Color(0xFF6B5548)),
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
  }
}
