import 'package:flutter/material.dart';

import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/sadhana_practices_data.dart';
import '../ui_components.dart';
import 'sadhana_atmosphere.dart';

/// Plain-language entrances for seekers choosing a practice by inner state.
Future<SadhanaPractice?> showSadhanaPathPicker(
  BuildContext context,
) => showModalBottomSheet<SadhanaPractice>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  backgroundColor: SadhanaPalette.sheetSurface,
  builder: (context) => SadhanaSanctuaryScope(
    child: SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .84,
        ),
        child: SingleChildScrollView(
          physics: AtmaScrollPhysics.elastic,
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const SadhanaLotusEmblem(size: 24, showAura: false),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: AtmaText(
                      'What would serve you now?',
                      style: TextStyle(
                        fontSize: 23,
                        height: 1.28,
                        fontWeight: FontWeight.w600,
                        color: SadhanaPalette.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    tooltip: context.tr('Close'),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: SadhanaPalette.muted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const AtmaText(
                'Choose an invitation. You can read about it before beginning.',
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.6,
                  color: SadhanaPalette.muted,
                ),
              ),
              const SizedBox(height: 20),
              for (final (index, entry) in const [
                (
                  'one_quiet_interval',
                  Icons.self_improvement_rounded,
                  'A little stillness',
                  'Settle into a simple pause, without forcing the mind.',
                ),
                (
                  'drik_drishya',
                  Icons.visibility_outlined,
                  'A clearer understanding',
                  'Explore the difference between experience and the one who knows it.',
                ),
                (
                  'ordinary_offering',
                  Icons.volunteer_activism_outlined,
                  'More care in daily life',
                  'Bring a spirit of offering to something ordinary.',
                ),
                (
                  'rajju_sarpa',
                  Icons.wb_incandescent_outlined,
                  'Release an anxious story',
                  'Shine calm inquiry onto worry and see what remains untouched.',
                ),
                (
                  'ayam_atma_brahma',
                  Icons.auto_awesome_outlined,
                  'Rest in a Mahāvākya',
                  'Contemplate the immediate fullness of This Self right now.',
                ),
              ].indexed) ...[
                const Divider(
                  height: 1,
                  thickness: .6,
                  color: SadhanaPalette.hairline,
                ),
                SadhanaStagger(
                  index: index,
                  offsetY: 10,
                  child: ListTile(
                    key: ValueKey('sadhana-path-${entry.$1}'),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    leading: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: SadhanaPalette.gold.withValues(alpha: 0.12),
                        border: Border.all(
                          color: SadhanaPalette.gold.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Icon(
                        entry.$2,
                        size: 18,
                        color: SadhanaPalette.gold,
                      ),
                    ),
                    title: AtmaText(
                      entry.$3,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                        color: SadhanaPalette.ink,
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: AtmaText(
                        entry.$4,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.55,
                          color: SadhanaPalette.muted,
                        ),
                      ),
                    ),
                    trailing: const Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                      color: SadhanaPalette.gold,
                    ),
                    onTap: () => Navigator.pop(
                      context,
                      SadhanaPracticesData.findById(entry.$1),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  ),
);
