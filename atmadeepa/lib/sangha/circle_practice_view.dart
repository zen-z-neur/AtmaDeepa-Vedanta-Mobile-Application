import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/practice_milestone.dart';
import '../ui_components.dart';
import '../widgets/atma_skeletons.dart';
import '../widgets/practice_badges.dart';
import 'circle_practice.dart';
import 'sangha_service.dart';
import 'sangha_widgets.dart';

class CirclePracticeView extends StatefulWidget {
  const CirclePracticeView(this.app, this.circle, {super.key});
  final AppController app;
  final String circle;
  @override
  State<CirclePracticeView> createState() => _CirclePracticeViewState();
}

class _CirclePracticeViewState extends State<CirclePracticeView> {
  late Stream<List<CirclePractice>> stream;
  void connect() {
    stream = widget.app.sangha.repository.watchCirclePractice(widget.circle);
  }

  @override
  void initState() {
    super.initState();
    connect();
  }

  @override
  void didUpdateWidget(CirclePracticeView old) {
    super.didUpdateWidget(old);
    if (old.circle != widget.circle || old.app != widget.app) connect();
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return StreamBuilder<List<CirclePractice>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ListTile(
            title: AtmaText(SanghaService.message(snapshot.error!)),
            trailing: TextButton(
              onPressed: () => setState(connect),
              child: const AtmaText('Retry'),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const AtmaListSkeleton(
            itemCount: 3,
            padding: EdgeInsets.symmetric(vertical: 8),
          );
        }
        final now = app.dipti.streak.now;
        final members =
            snapshot.requireData
                .where((m) => app.sangha.visible(m.uid))
                .toList()
              ..sort((a, b) {
                final c = b.current(now).compareTo(a.current(now));
                return c == 0 ? a.uid.compareTo(b.uid) : c;
              });
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AtmaText(
              'Circle practice',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (members.isEmpty)
              const AtmaText(
                'Circle streaks appear as members return to practice.',
              ),
            for (final m in members)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GlassCard(
                  dense: true,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: SanghaAuthor(
                                app: app,
                                uid: m.uid,
                                fallback: 'Seeker',
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              Icons.local_fire_department_outlined,
                              color: AtmaColors.accent(context),
                              size: 18,
                            ),
                            Text(
                              context.localizeNumbers('${m.current(now)}'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${context.tr('Personal best')} · ${context.localizeNumbers('${m.best}')}   ·   ${context.tr('Badges')} · ${context.localizeNumbers('${m.badges}')}',
                        ),
                        if (PracticeMilestone.byId[m.latest] case final badge?)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Row(
                              children: [
                                PracticeMedallion(
                                  badge,
                                  earned: true,
                                  size: 36,
                                ),
                                const SizedBox(width: 8),
                                Expanded(child: AtmaText(badge.name)),
                              ],
                            ),
                          ),
                        if (m.shared.isNotEmpty)
                          ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            title: const AtmaText('Shared achievements'),
                            children: [
                              for (final card in m.shared)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: AchievementCard(card.badge, card.date),
                                ),
                            ],
                          ),
                      ],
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
