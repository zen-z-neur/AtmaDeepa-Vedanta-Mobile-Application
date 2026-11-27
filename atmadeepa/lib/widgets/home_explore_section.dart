import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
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
      AtmaFilledButton(
        key: const ValueKey('home-open-explore'),
        onPressed: () => app.go(Destination.explore),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              const Icon(Icons.explore_outlined, size: 30),
              const SizedBox(width: 16),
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
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    AtmaText(
                      switch (context.appLanguage) {
                        AppLanguage.english => 'Study, practise & connect',
                        AppLanguage.hindi => 'अध्ययन, साधना और सत्संग',
                        AppLanguage.nepali => 'अध्ययन, साधना र सत्सङ्ग',
                      },
                      translate: false,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.arrow_forward_rounded, size: 22),
            ],
          ),
        ),
      ),
    ],
  );
}
