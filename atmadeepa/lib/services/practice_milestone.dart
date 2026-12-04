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
      (1, 2, 'First shloka'),
      (3, 3, 'Three petals'),
      (5, 4, 'Opening verses'),
      (10, 6, 'A little anthology'),
      (18, 8, 'Eighteen lamps'),
      (27, 10, 'First garland'),
      (54, 15, 'Half a mala'),
      (108, 22, 'Shloka mala'),
      (216, 32, 'Two malas'),
      (500, 45, 'River of verse'),
      (700, 65, 'Seven hundred lights'),
      (1008, 90, 'Sahasra reader'),
      (2000, 140, 'Ocean of verses'),
    ],
    PracticePath.scripture: [
      (2, 4, 'Between two texts'),
      (3, 6, 'Three streams'),
      (5, 10, 'Five doorways'),
      (8, 16, 'Scripture grove'),
      (12, 24, 'Twelve teachers'),
      (18, 40, 'Library pilgrim'),
    ],
    PracticePath.reflection: [
      (1, 2, 'First reflection'),
      (3, 4, 'Margin notes'),
      (7, 7, 'Seven insights'),
      (18, 12, 'Contemplation journal'),
      (36, 18, 'Inner dialogue'),
      (54, 25, 'Pages of inquiry'),
      (108, 40, 'Mirror of the Self'),
      (250, 75, 'Living commentary'),
    ],
    PracticePath.quiz: [
      (3, 4, 'Curious mind'),
      (7, 8, 'Seven inquiries'),
      (15, 14, 'Discernment'),
      (30, 20, 'Manana'),
      (60, 30, 'Practice of inquiry'),
      (108, 48, 'Viveka'),
      (180, 75, 'Seasoned student'),
      (365, 120, 'Year of inquiry'),
    ],
    PracticePath.sankalpa: [
      (1, 4, 'First resolve'),
      (3, 6, 'Seeds of resolve'),
      (7, 10, 'Steady intention'),
      (18, 18, 'Rooted practice'),
      (30, 25, 'Firm resolve'),
      (54, 35, 'Daily dedication'),
      (108, 55, 'Sankalpa mala'),
      (365, 140, 'Year of resolve'),
    ],
    PracticePath.chanting: [
      (1, 2, 'First sacred sound'),
      (3, 4, 'Three echoes'),
      (7, 6, 'Week of listening'),
      (18, 10, 'Resonant heart'),
      (36, 16, 'River of sound'),
      (54, 24, 'Half mala of sound'),
      (108, 40, 'Nāda mala'),
      (216, 65, 'Two malas of listening'),
      (500, 110, 'Ocean of sacred sound'),
    ],
    PracticePath.acharya: [
      (1, 3, 'First inquiry'),
      (3, 5, 'Three questions'),
      (7, 8, 'Seven contemplations'),
      (18, 14, 'Lamp of inquiry'),
      (36, 22, 'Dialogue of discernment'),
      (54, 30, 'Student of wisdom'),
      (108, 48, 'Jijñāsā mala'),
      (216, 80, 'Living satsang'),
    ],
    PracticePath.innerGuidance: [
      (1, 3, 'First inward step'),
      (3, 5, 'Three moments within'),
      (7, 8, 'Listening inwardly'),
      (18, 14, 'Steady self-inquiry'),
      (36, 22, 'Inner companion'),
      (54, 32, 'Quiet discernment'),
      (108, 55, 'Sanctuary within'),
    ],
    PracticePath.sadhana: [
      (1, 3, 'First sitting'),
      (3, 5, 'Three sittings'),
      (7, 8, 'Week of stillness'),
      (18, 14, 'Steady seat'),
      (36, 22, 'Deepening silence'),
      (54, 30, 'Half mala of practice'),
      (108, 48, 'Sadhana mala'),
      (216, 80, 'Abiding presence'),
      (365, 120, 'Year of sadhana'),
    ],
    PracticePath.streak: [
      (7, 20, 'Week of light'),
      (10, 24, 'Steady flame'),
      (18, 36, 'Unbroken thread'),
      (30, 60, 'Month of light'),
      (60, 85, 'Two moons'),
      (90, 105, 'Season of practice'),
      (108, 125, 'Unbroken mala'),
      (180, 160, 'Half a solar year'),
      (365, 240, 'Year of light'),
      (730, 320, 'Perennial flame'),
      (1000, 400, 'Thousand dawns'),
    ],
  };

  static const _depthMilestones = <PracticeMilestone>[
    PracticeMilestone(
      PracticePath.acharya,
      3,
      6,
      'A question deepens',
      metric: PracticeMetric.acharyaDialogueDepth,
      customId: 'acharya_depth_3',
    ),
    PracticeMilestone(
      PracticePath.acharya,
      5,
      12,
      'Sustained contemplation',
      metric: PracticeMetric.acharyaDialogueDepth,
      customId: 'acharya_depth_5',
    ),
    PracticeMilestone(
      PracticePath.acharya,
      8,
      20,
      'Deep dialogue',
      metric: PracticeMetric.acharyaDialogueDepth,
      customId: 'acharya_depth_8',
    ),
    PracticeMilestone(
      PracticePath.acharya,
      12,
      32,
      'Unbroken inquiry',
      metric: PracticeMetric.acharyaDialogueDepth,
      customId: 'acharya_depth_12',
    ),
    PracticeMilestone(
      PracticePath.innerGuidance,
      1,
      4,
      'First guided practice',
      metric: PracticeMetric.innerGuidancePractices,
      customId: 'inner_practice_1',
    ),
    PracticeMilestone(
      PracticePath.innerGuidance,
      3,
      10,
      'Three inner states',
      metric: PracticeMetric.innerGuidancePractices,
      customId: 'inner_practice_3',
    ),
    PracticeMilestone(
      PracticePath.innerGuidance,
      5,
      18,
      'Five inner doorways',
      metric: PracticeMetric.innerGuidancePractices,
      customId: 'inner_practice_5',
    ),
    PracticeMilestone(
      PracticePath.innerGuidance,
      9,
      32,
      'Navabhāva journey',
      metric: PracticeMetric.innerGuidancePractices,
      customId: 'inner_practice_9',
    ),
  ];
}
