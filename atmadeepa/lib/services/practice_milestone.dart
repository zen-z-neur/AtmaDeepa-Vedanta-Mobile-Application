import 'sankalpa_service.dart';

enum PracticePath {
  shloka('Shlokas', 'Different shlokas opened'),
  parayana('Pārāyaṇa', 'Passages read in this scripture'),
  scripture('Scriptures', 'Scriptures explored'),
  reflection('Reflections', 'Passages with a saved reflection'),
  quiz('Quizzes', 'Daily quizzes completed'),
  sankalpa('Sankalpa', 'Daily Sankalpa triads completed'),
  chanting('Chanting', 'AI chants listened to'),
  acharya('AI Acharya', 'Completed Acharya inquiries'),
  innerGuidance('Inner Guidance', 'Completed Inner Guidance exchanges'),
  sadhana('Sadhana', 'Completed Sadhana practices'),
  streak('Streaks', 'Consecutive days of practice');

  const PracticePath(this.label, this.measure);
  final String label;
  final String measure;
}

enum PracticeMetric { pathTotal, acharyaDialogueDepth, innerGuidancePractices }

class PracticeMilestone {
  const PracticeMilestone(
    this.path,
    this.target,
    this.reward,
    this.name, {
    this.scriptureId,
    this.challengeId,
    this.metric = PracticeMetric.pathTotal,
    this.customId,
  });
  final PracticePath path;
  final int target, reward;
  final String name;
  final String? scriptureId, challengeId;
  final PracticeMetric metric;
  final String? customId;
  String get id => customId ?? challengeId ?? '${path.name}_$target';
  bool get recurring =>
      path == PracticePath.streak && (target == 7 || target == 30);

  static final all = <PracticeMilestone>[
    for (final entry in _paths.entries)
      for (final (target, reward, name) in entry.value)
        PracticeMilestone(entry.key, target, reward, name),
    ..._depthMilestones,
    for (final text in SankalpaChallenge.parayanaPool)
      if (const {
        'nirvana_shatkam',
        'mandukya',
        'aitareya',
        'mundaka',
        'atmabodha',
        'katha',
        'vivekachudamani',
        'gita',
      }.contains(text.requirements.first.targetId))
        PracticeMilestone(
          PracticePath.parayana,
          text.requirements.first.target,
          text.reward,
          text.title,
          scriptureId: text.requirements.first.targetId,
          challengeId: text.id,
        ),
  ];
  static final byId = {for (final badge in all) badge.id: badge};

  static const _paths = <PracticePath, List<(int, int, String)>>{
    PracticePath.shloka: [
      (1, 5, 'First shloka'),
      (3, 8, 'Three petals'),
      (5, 10, 'Opening verses'),
      (10, 15, 'A little anthology'),
      (18, 20, 'Eighteen lamps'),
      (27, 25, 'First garland'),
      (54, 35, 'Half a mala'),
      (108, 55, 'Shloka mala'),
      (216, 85, 'Two malas'),
      (500, 120, 'River of verse'),
      (700, 180, 'Seven hundred lights'),
      (1008, 250, 'Sahasra reader'),
      (2000, 400, 'Ocean of verses'),
    ],
    PracticePath.scripture: [
      (2, 10, 'Between two texts'),
      (3, 15, 'Three streams'),
      (5, 25, 'Five doorways'),
      (8, 40, 'Scripture grove'),
      (12, 65, 'Twelve teachers'),
      (18, 108, 'Library pilgrim'),
    ],
    PracticePath.reflection: [
      (1, 5, 'First reflection'),
      (3, 10, 'Margin notes'),
      (7, 18, 'Seven insights'),
      (18, 30, 'Contemplation journal'),
      (36, 45, 'Inner dialogue'),
      (54, 65, 'Pages of inquiry'),
      (108, 108, 'Mirror of the Self'),
      (250, 200, 'Living commentary'),
    ],
    PracticePath.quiz: [
      (3, 10, 'Curious mind'),
      (7, 20, 'Seven inquiries'),
      (15, 35, 'Discernment'),
      (30, 50, 'Manana'),
      (60, 80, 'Practice of inquiry'),
      (108, 130, 'Viveka'),
      (180, 200, 'Seasoned student'),
      (365, 365, 'Year of inquiry'),
    ],
    PracticePath.sankalpa: [
      (1, 10, 'First resolve'),
      (3, 15, 'Seeds of resolve'),
      (7, 25, 'Steady intention'),
      (18, 45, 'Rooted practice'),
      (30, 65, 'Firm resolve'),
      (54, 90, 'Daily dedication'),
      (108, 150, 'Sankalpa mala'),
      (365, 400, 'Year of resolve'),
    ],
    PracticePath.chanting: [
      (1, 5, 'First sacred sound'),
      (3, 8, 'Three echoes'),
      (7, 15, 'Week of listening'),
      (18, 25, 'Resonant heart'),
      (36, 40, 'River of sound'),
      (54, 60, 'Half mala of sound'),
      (108, 108, 'Nāda mala'),
      (216, 180, 'Two malas of listening'),
      (500, 300, 'Ocean of sacred sound'),
    ],
    PracticePath.acharya: [
      (1, 8, 'First inquiry'),
      (3, 12, 'Three questions'),
      (7, 20, 'Seven contemplations'),
      (18, 35, 'Lamp of inquiry'),
      (36, 55, 'Dialogue of discernment'),
      (54, 80, 'Student of wisdom'),
      (108, 130, 'Jijñāsā mala'),
      (216, 220, 'Living satsang'),
    ],
    PracticePath.innerGuidance: [
      (1, 8, 'First inward step'),
      (3, 12, 'Three moments within'),
      (7, 20, 'Listening inwardly'),
      (18, 35, 'Steady self-inquiry'),
      (36, 55, 'Inner companion'),
      (54, 90, 'Quiet discernment'),
      (108, 150, 'Sanctuary within'),
    ],
    PracticePath.sadhana: [
      (1, 8, 'First sitting'),
      (3, 12, 'Three sittings'),
      (7, 20, 'Week of stillness'),
      (18, 35, 'Steady seat'),
      (36, 55, 'Deepening silence'),
      (54, 80, 'Half mala of practice'),
      (108, 130, 'Sadhana mala'),
      (216, 220, 'Abiding presence'),
      (365, 365, 'Year of sadhana'),
    ],
    PracticePath.streak: [
      (7, 50, 'Week of light'),
      (10, 65, 'Steady flame'),
      (18, 100, 'Unbroken thread'),
      (30, 200, 'Month of light'),
      (60, 250, 'Two moons'),
      (90, 300, 'Season of practice'),
      (108, 350, 'Unbroken mala'),
      (180, 450, 'Half a solar year'),
      (365, 700, 'Year of light'),
      (730, 1080, 'Perennial flame'),
      (1000, 1500, 'Thousand dawns'),
    ],
  };

  static const _depthMilestones = <PracticeMilestone>[
    PracticeMilestone(
      PracticePath.acharya,
      3,
      15,
      'A question deepens',
      metric: PracticeMetric.acharyaDialogueDepth,
      customId: 'acharya_depth_3',
    ),
    PracticeMilestone(
      PracticePath.acharya,
      5,
      30,
      'Sustained contemplation',
      metric: PracticeMetric.acharyaDialogueDepth,
      customId: 'acharya_depth_5',
    ),
    PracticeMilestone(
      PracticePath.acharya,
      8,
      55,
      'Deep dialogue',
      metric: PracticeMetric.acharyaDialogueDepth,
      customId: 'acharya_depth_8',
    ),
    PracticeMilestone(
      PracticePath.acharya,
      12,
      90,
      'Unbroken inquiry',
      metric: PracticeMetric.acharyaDialogueDepth,
      customId: 'acharya_depth_12',
    ),
    PracticeMilestone(
      PracticePath.innerGuidance,
      1,
      10,
      'First guided practice',
      metric: PracticeMetric.innerGuidancePractices,
      customId: 'inner_practice_1',
    ),
    PracticeMilestone(
      PracticePath.innerGuidance,
      3,
      25,
      'Three inner states',
      metric: PracticeMetric.innerGuidancePractices,
      customId: 'inner_practice_3',
    ),
    PracticeMilestone(
      PracticePath.innerGuidance,
      5,
      45,
      'Five inner doorways',
      metric: PracticeMetric.innerGuidancePractices,
      customId: 'inner_practice_5',
    ),
    PracticeMilestone(
      PracticePath.innerGuidance,
      9,
      90,
      'Navabhāva journey',
      metric: PracticeMetric.innerGuidancePractices,
      customId: 'inner_practice_9',
    ),
  ];
}
