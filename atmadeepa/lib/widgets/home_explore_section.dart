import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../ui_components.dart';

class HomeExploreSection extends StatelessWidget {
  const HomeExploreSection({super.key, required this.app});
  final AppController app;
  @override
  Widget build(BuildContext context) => Column(
    key: const ValueKey('home-explore-section'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SectionLabel('EXPLORE'),
      Panel(
        key: const ValueKey('home-open-explore'),
        padding: const EdgeInsets.all(16),
        onTap: () => app.go(Destination.explore),
        child: Row(
          children: [
            Icon(
              Icons.explore_outlined,
              size: 24,
              color: AtmaColors.accent(context),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AtmaText(
                    switch (context.appLanguage) {
                      AppLanguage.english => 'Explore Atmadeepa',
                      AppLanguage.hindi => 'आत्मदीप की सुविधाएँ',
                      AppLanguage.nepali => 'आत्मदीपका सुविधाहरू',
                    },
                    translate: false,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  AtmaText(
                    switch (context.appLanguage) {
                      AppLanguage.english => 'Study, practise & connect',
                      AppLanguage.hindi => 'अध्ययन, साधना और सत्संग',
                      AppLanguage.nepali => 'अध्ययन, साधना र सत्सङ्ग',
                    },
                    translate: false,
                    style: TextStyle(
                      fontSize: 13,
                      color: AtmaColors.muted(context),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Icon(
              Icons.chevron_right_rounded,
              size: 22,
              color: AtmaColors.muted(context),
            ),
          ],
        ),
      ),
    ],
  );
}
