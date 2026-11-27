import 'package:flutter/foundation.dart';

/// Categories of automatically tracked spiritual disciplines (Sankalpas).
enum SankalpaMetricType {
  /// Opening any verse page in the reader today.
  versesReadAny,

  /// Opening verses of a specific scripture (`targetId = scriptureId`) today.
  versesReadScripture,

  /// Opening verses of a scripture category (`targetId = category.name`) today.
  versesReadCategory,

  /// Playing a verse chant using AI powered TTS (`Gemini AI Voice`) today.
  aiChantsPlayed,

  /// Completing a Nididhyāsana contemplation using AI Acharya today.
  nididhyasanaCompleted,

  /// Completing any AI Acharya verse study or Satsang inquiry today.
  acharyaStudyCompleted,

  /// Creating a new discussion thread in Sangha community today.
  sanghaDiscussionsCreated,

  /// Commenting / replying on a discussion thread in Sangha community today.
  sanghaRepliesCreated,

  /// Participating in Sangha (either creating a discussion or replying) today.
  sanghaInteractionsTotal,

  /// Cumulative whole-scripture completion (all verses of `targetId` opened across all time).
  wholeScriptureCompleted,
}

/// Difficulty tier of a Sankalpa challenge.
/// Each day's 3 active challenges consist of 1 Easy, 1 Medium, and 1 Hard challenge.
enum SankalpaDifficulty {
  easy('Easy'),
  medium('Medium'),
  hard('Hard');

  const SankalpaDifficulty(this.label);
  final String label;
}

/// A single measurable requirement within a [SankalpaChallenge].
/// A challenge can have 1 requirement (single-focus) or multiple requirements (combination).
class SankalpaRequirement {
  const SankalpaRequirement({
    required this.type,
    required this.target,
    this.targetId,
    required this.label,
  });

  final SankalpaMetricType type;
  final int target;
  final String? targetId;
  final String label;
}

/// Live progress snapshot of a [SankalpaRequirement].
class SankalpaRequirementStatus {
  const SankalpaRequirementStatus({
    required this.requirement,
    required this.current,
    required this.target,
  });

  final SankalpaRequirement requirement;
  final int current;
  final int target;

  int get clampedCurrent => current.clamp(0, target);
  bool get isCompleted => current >= target && target > 0;
  double get fraction => target <= 0 ? 0.0 : (current / target).clamp(0.0, 1.0);
}

/// Live progress snapshot of an entire [SankalpaChallenge].
class SankalpaProgress {
  const SankalpaProgress({
    required this.challenge,
    required this.statuses,
    required this.isClaimed,
    this.isLocked = false,
    this.lockReason,
  });

  final SankalpaChallenge challenge;
  final List<SankalpaRequirementStatus> statuses;
  final bool isClaimed;
  final bool isLocked;
  final String? lockReason;

  bool get isCompleted =>
      isClaimed ||
      (statuses.isNotEmpty && statuses.every((s) => s.isCompleted));

  int get current => statuses.fold<int>(0, (sum, s) => sum + s.clampedCurrent);

  int get target => statuses.fold<int>(0, (sum, s) => sum + s.target);

  double get fraction {
    if (isClaimed) return 1.0;
    if (statuses.isEmpty) return 0.0;
    final sum = statuses.fold<double>(0.0, (acc, s) => acc + s.fraction);
    return (sum / statuses.length).clamp(0.0, 1.0);
  }
}

/// Represents a spiritual challenge (Sankalpa / सङ्कल्प) that rewards Dipa offerings.
class SankalpaChallenge {
  const SankalpaChallenge({
    required this.id,
    required this.title,
    required this.devanagari,
    required this.description,
    required this.reward,
    required this.iconName,
    this.difficulty = SankalpaDifficulty.easy,
    this.categoryTag = 'Daily Sankalpa',
    this.requirements = const [],
    this.isParayana = false,
  });

  final String id;
  final String title;
  final String devanagari;
  final String description;
  final int reward;
  final String iconName;
  final SankalpaDifficulty difficulty;
  final String categoryTag;
  final List<SankalpaRequirement> requirements;

  /// True if this is a cumulative whole-scripture Pārāyaṇa challenge.
  final bool isParayana;

  // ===========================================================================
  // 1. READING CHALLENGES (Easy, Medium, Hard)
  // ===========================================================================
  static const List<SankalpaChallenge> readingPool = [
    // --- EASY READING ---
    SankalpaChallenge(
      id: 'read_any_3',
      title: 'Read 3 Verses',
      devanagari: '३ श्लोक पठन',
      description: 'Open 3 verses in the Reader',
      reward: 10,
      iconName: 'auto_stories',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Reading',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 3,
          label: 'Verses',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_any_5',
      title: 'Read 5 Verses',
      devanagari: '५ श्लोक पठन',
      description: 'Open 5 verses in the Reader',
      reward: 12,
      iconName: 'menu_book',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Reading',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 5,
          label: 'Verses',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_gita_3',
      title: '3 Gita Shlokas',
      devanagari: 'गीता ३ श्लोक',
      description: 'Read 3 Bhagavad Gita verses',
      reward: 12,
      iconName: 'menu_book',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Gita',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadScripture,
          target: 3,
          targetId: 'gita',
          label: 'Gita',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_upanishad_3',
      title: '3 Upanishad Mantras',
      devanagari: 'उपनिषद् ३ मन्त्र',
      description: 'Read 3 Upanishad mantras',
      reward: 12,
      iconName: 'wb_sunny',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Upanishad',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadCategory,
          target: 3,
          targetId: 'upanishads',
          label: 'Mantras',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_ashtavakra_3',
      title: '3 Ashtavakra Verses',
      devanagari: 'अष्टावक्र ३ श्लोक',
      description: 'Read 3 Ashtavakra Gita verses',
      reward: 12,
      iconName: 'air',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Gita',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadScripture,
          target: 3,
          targetId: 'ashtavakra',
          label: 'Ashtavakra',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_viveka_3',
      title: '3 Vivekachudamani Verses',
      devanagari: 'विवेकचूडामणि ३ श्लोक',
      description: 'Read 3 Vivekachudamani verses',
      reward: 12,
      iconName: 'diamond',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Prakarana',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadScripture,
          target: 3,
          targetId: 'vivekachudamani',
          label: 'Vivekachudamani',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_atmabodha_5',
      title: '5 Atmabodha Verses',
      devanagari: 'आत्मबोध ५ श्लोक',
      description: 'Read 5 Atmabodha verses',
      reward: 14,
      iconName: 'light_mode',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Prakarana',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadScripture,
          target: 5,
          targetId: 'atmabodha',
          label: 'Atmabodha',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_tattvabodha_5',
      title: '5 Tattvabodha Passages',
      devanagari: 'तत्त्वबोध ५ पठन',
      description: 'Read 5 Tattvabodha passages',
      reward: 14,
      iconName: 'psychology',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Prakarana',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadScripture,
          target: 5,
          targetId: 'tattvabodha',
          label: 'Tattvabodha',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_drik_drishya_5',
      title: '5 Drik-Drishya Verses',
      devanagari: 'दृग्दृश्य ५ श्लोक',
      description: 'Read 5 Drik-Drishya Viveka verses',
      reward: 14,
      iconName: 'visibility',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Prakarana',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadScripture,
          target: 5,
          targetId: 'drik_drishya',
          label: 'Drik-Drishya',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_isha_4',
      title: '4 Isha Mantras',
      devanagari: 'ईशावास्य ४ मन्त्र',
      description: 'Read 4 Ishavasya Upanishad mantras',
      reward: 12,
      iconName: 'wb_twilight',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Upanishad',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadScripture,
          target: 4,
          targetId: 'ishavasya',
          label: 'Ishavasya',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_mandukya_3',
      title: '3 Mandukya Mantras',
      devanagari: 'माण्डूक्य ३ मन्त्र',
      description: 'Read 3 Mandukya Upanishad mantras',
      reward: 12,
      iconName: 'nights_stay',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Upanishad',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadScripture,
          target: 3,
          targetId: 'mandukya',
          label: 'Mandukya',
        ),
      ],
    ),

    // --- MEDIUM READING ---
    SankalpaChallenge(
      id: 'read_any_10',
      title: 'Read 10 Verses',
      devanagari: '१० श्लोक पठन',
      description: 'Read 10 scripture verses today',
      reward: 25,
      iconName: 'menu_book',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Reading',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 10,
          label: 'Verses',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_any_20',
      title: 'Read 20 Verses',
      devanagari: '२० श्लोक पठन',
      description: 'Read 20 scripture verses today',
      reward: 35,
      iconName: 'local_library',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Reading',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 20,
          label: 'Verses',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_gita_7',
      title: '7 Gita Shlokas',
      devanagari: 'गीता ७ श्लोक',
      description: 'Read 7 Bhagavad Gita verses',
      reward: 28,
      iconName: 'menu_book',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Gita',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadScripture,
          target: 7,
          targetId: 'gita',
          label: 'Gita',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_gita_15',
      title: '15 Gita Shlokas',
      devanagari: 'गीता १५ श्लोक',
      description: 'Read 15 Bhagavad Gita verses',
      reward: 38,
      iconName: 'auto_stories',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Gita',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadScripture,
          target: 15,
          targetId: 'gita',
          label: 'Gita',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_upanishad_7',
      title: '7 Upanishad Mantras',
      devanagari: 'उपनिषद् ७ मन्त्र',
      description: 'Read 7 Upanishad mantras',
      reward: 28,
      iconName: 'wb_sunny',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Upanishad',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadCategory,
          target: 7,
          targetId: 'upanishads',
          label: 'Mantras',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_upanishad_15',
      title: '15 Upanishad Mantras',
      devanagari: 'उपनिषद् १५ मन्त्र',
      description: 'Read 15 Upanishad mantras',
      reward: 38,
      iconName: 'flare',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Upanishad',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadCategory,
          target: 15,
          targetId: 'upanishads',
          label: 'Mantras',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_ashtavakra_7',
      title: '7 Ashtavakra Verses',
      devanagari: 'अष्टावक्र ७ श्लोक',
      description: 'Read 7 Ashtavakra Gita verses',
      reward: 28,
      iconName: 'air',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Gita',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadScripture,
          target: 7,
          targetId: 'ashtavakra',
          label: 'Ashtavakra',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_viveka_10',
      title: '10 Vivekachudamani Verses',
      devanagari: 'विवेकचूडामणि १० श्लोक',
      description: 'Read 10 Vivekachudamani verses',
      reward: 34,
      iconName: 'diamond',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Prakarana',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadScripture,
          target: 10,
          targetId: 'vivekachudamani',
          label: 'Vivekachudamani',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_aparoksha_7',
      title: '7 Aparokshanubhuti Verses',
      devanagari: 'अपरोक्षानुभूति ७ श्लोक',
      description: 'Read 7 Aparokshanubhuti verses',
      reward: 30,
      iconName: 'auto_awesome',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Prakarana',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadScripture,
          target: 7,
          targetId: 'aparokshanubhuti',
          label: 'Aparokshanubhuti',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_katha_7',
      title: '7 Katha Mantras',
      devanagari: 'कठोपनिषद् ७ मन्त्र',
      description: 'Read 7 Katha Upanishad mantras',
      reward: 30,
      iconName: 'local_fire_department',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Upanishad',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadScripture,
          target: 7,
          targetId: 'katha',
          label: 'Katha',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_mundaka_7',
      title: '7 Mundaka Mantras',
      devanagari: 'मुण्डकोपनिषद् ७ मन्त्र',
      description: 'Read 7 Mundaka Upanishad mantras',
      reward: 30,
      iconName: 'Adjust',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Upanishad',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadScripture,
          target: 7,
          targetId: 'mundaka',
          label: 'Mundaka',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_prakarana_10',
      title: '10 Prakarana Verses',
      devanagari: 'प्रकरण १० श्लोक',
      description: 'Read 10 Prakarana Grantha verses',
      reward: 34,
      iconName: 'LibraryBooks',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Prakarana',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadCategory,
          target: 10,
          targetId: 'prakarana',
          label: 'Prakarana',
        ),
      ],
    ),

    // --- HARD READING ---
    SankalpaChallenge(
      id: 'read_any_30',
      title: 'Read 30 Verses',
      devanagari: '३० श्लोक पठन',
      description: 'Deep study of 30 verses today',
      reward: 60,
      iconName: 'workspace_premium',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Reading',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 30,
          label: 'Verses',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_any_50',
      title: 'Read 50 Verses',
      devanagari: '५० श्लोक पठन',
      description: 'Maha-Svadhyaya of 50 verses today',
      reward: 80,
      iconName: 'workspace_premium',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Reading',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 50,
          label: 'Verses',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_gita_25',
      title: '25 Gita Shlokas',
      devanagari: 'गीता २५ श्लोक',
      description: 'Read 25 Bhagavad Gita verses today',
      reward: 65,
      iconName: 'auto_stories',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Gita',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadScripture,
          target: 25,
          targetId: 'gita',
          label: 'Gita',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_upanishad_25',
      title: '25 Upanishad Mantras',
      devanagari: 'उपनिषद् २५ मन्त्र',
      description: 'Read 25 Upanishad mantras today',
      reward: 65,
      iconName: 'flare',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Upanishad',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadCategory,
          target: 25,
          targetId: 'upanishads',
          label: 'Mantras',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_viveka_25',
      title: '25 Vivekachudamani Verses',
      devanagari: 'विवेकचूडामणि २५ श्लोक',
      description: 'Read 25 Vivekachudamani verses today',
      reward: 68,
      iconName: 'diamond',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Prakarana',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadScripture,
          target: 25,
          targetId: 'vivekachudamani',
          label: 'Vivekachudamani',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_ashtavakra_25',
      title: '25 Ashtavakra Verses',
      devanagari: 'अष्टावक्र २५ श्लोक',
      description: 'Read 25 Ashtavakra Gita verses today',
      reward: 68,
      iconName: 'air',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Gita',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadScripture,
          target: 25,
          targetId: 'ashtavakra',
          label: 'Ashtavakra',
        ),
      ],
    ),
  ];

  // ===========================================================================
  // 2. AI CHANTING, NIDIDHYASANA, ACHARYA & SANGHA (Easy, Medium, Hard)
  // ===========================================================================
  static const List<SankalpaChallenge> practicePool = [
    // --- EASY PRACTICE ---
    SankalpaChallenge(
      id: 'ai_chant_1',
      title: '1 AI Shloka Chant',
      devanagari: '१ मन्त्र श्रवण',
      description: 'Listen to 1 shloka with AI voice',
      reward: 12,
      iconName: 'graphic_eq',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'AI Chant',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.aiChantsPlayed,
          target: 1,
          label: 'AI Chant',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'ai_chant_3',
      title: '3 AI Shloka Chants',
      devanagari: '३ मन्त्र श्रवण',
      description: 'Listen to 3 shlokas with AI voice',
      reward: 18,
      iconName: 'graphic_eq',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'AI Chant',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.aiChantsPlayed,
          target: 3,
          label: 'AI Chants',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'nididhyasana_1',
      title: '1 Nididhyāsana',
      devanagari: '१ निदिध्यासन',
      description: 'Complete 1 guided contemplation',
      reward: 15,
      iconName: 'self_improvement',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Nididhyāsana',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.nididhyasanaCompleted,
          target: 1,
          label: 'Contemplation',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'acharya_study_1',
      title: '1 Acharya Inquiry',
      devanagari: '१ आचार्य संवाद',
      description: 'Ask AI Acharya 1 spiritual inquiry',
      reward: 15,
      iconName: 'psychology_alt',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Acharya',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.acharyaStudyCompleted,
          target: 1,
          label: 'Inquiry',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'sangha_create_1',
      title: '1 Sangha Post',
      devanagari: '१ सङ्घ चर्चा',
      description: 'Start 1 discussion in Sangha',
      reward: 18,
      iconName: 'forum',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Sangha',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.sanghaDiscussionsCreated,
          target: 1,
          label: 'Post',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'sangha_reply_1',
      title: '1 Sangha Reply',
      devanagari: '१ सङ्घ उत्तर',
      description: 'Reply to 1 Sangha discussion',
      reward: 15,
      iconName: 'chat_bubble_outline',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Sangha',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.sanghaRepliesCreated,
          target: 1,
          label: 'Reply',
        ),
      ],
    ),

    // --- MEDIUM PRACTICE ---
    SankalpaChallenge(
      id: 'ai_chant_5',
      title: '5 AI Shloka Chants',
      devanagari: '५ श्लोक श्रवण',
      description: 'Listen to 5 shlokas with AI voice',
      reward: 32,
      iconName: 'spatial_audio_off',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'AI Chant',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.aiChantsPlayed,
          target: 5,
          label: 'AI Chants',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'ai_chant_7',
      title: '7 AI Shloka Chants',
      devanagari: '७ श्लोक श्रवण',
      description: 'Listen to 7 shlokas with AI voice',
      reward: 38,
      iconName: 'surround_sound',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'AI Chant',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.aiChantsPlayed,
          target: 7,
          label: 'AI Chants',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'nididhyasana_2',
      title: '2 Nididhyāsana Sessions',
      devanagari: '२ निदिध्यासन',
      description: 'Complete 2 guided contemplations',
      reward: 32,
      iconName: 'self_improvement',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Nididhyāsana',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.nididhyasanaCompleted,
          target: 2,
          label: 'Contemplations',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'nididhyasana_3',
      title: '3 Nididhyāsana Sessions',
      devanagari: '३ निदिध्यासन',
      description: 'Complete 3 guided contemplations',
      reward: 40,
      iconName: 'spa',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Nididhyāsana',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.nididhyasanaCompleted,
          target: 3,
          label: 'Contemplations',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'acharya_study_3',
      title: '3 Acharya Inquiries',
      devanagari: '३ आचार्य संवाद',
      description: 'Complete 3 AI Acharya studies',
      reward: 36,
      iconName: 'psychology_alt',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Acharya',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.acharyaStudyCompleted,
          target: 3,
          label: 'Inquiries',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'sangha_reply_2',
      title: '2 Sangha Replies',
      devanagari: '२ सङ्घ उत्तर',
      description: 'Reply to 2 Sangha discussions',
      reward: 30,
      iconName: 'rate_review',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Sangha',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.sanghaRepliesCreated,
          target: 2,
          label: 'Replies',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'sangha_interact_3',
      title: '3 Sangha Contributions',
      devanagari: '३ सङ्घ संवाद',
      description: 'Post or reply 3 times in Sangha',
      reward: 38,
      iconName: 'groups',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Sangha',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.sanghaInteractionsTotal,
          target: 3,
          label: 'Sangha',
        ),
      ],
    ),

    // --- HARD PRACTICE ---
    SankalpaChallenge(
      id: 'ai_chant_10',
      title: '10 AI Shloka Chants',
      devanagari: '१० श्लोक श्रवण',
      description: 'Listen to 10 shlokas with AI voice',
      reward: 60,
      iconName: 'music_note',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'AI Chant',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.aiChantsPlayed,
          target: 10,
          label: 'AI Chants',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'ai_chant_15',
      title: '15 AI Shloka Chants',
      devanagari: '१५ श्लोक श्रवण',
      description: 'Listen to 15 shlokas with AI voice',
      reward: 75,
      iconName: 'music_note',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'AI Chant',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.aiChantsPlayed,
          target: 15,
          label: 'AI Chants',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'nididhyasana_5',
      title: '5 Nididhyāsana Sessions',
      devanagari: '५ निदिध्यासन',
      description: 'Complete 5 deep contemplations',
      reward: 68,
      iconName: 'spa',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Nididhyāsana',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.nididhyasanaCompleted,
          target: 5,
          label: 'Contemplations',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'acharya_study_5',
      title: '5 Acharya Inquiries',
      devanagari: '५ आचार्य संवाद',
      description: 'Complete 5 AI Acharya studies',
      reward: 65,
      iconName: 'record_voice_over',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Acharya',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.acharyaStudyCompleted,
          target: 5,
          label: 'Inquiries',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'sangha_interact_5',
      title: '5 Sangha Contributions',
      devanagari: '५ सङ्घ संवाद',
      description: 'Post or reply 5 times in Sangha',
      reward: 65,
      iconName: 'groups',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Sangha',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.sanghaInteractionsTotal,
          target: 5,
          label: 'Sangha',
        ),
      ],
    ),
  ];

  // ===========================================================================
  // 3. CREATIVE COMBINATIONS (Easy, Medium, Hard)
  // ===========================================================================
  static const List<SankalpaChallenge> combinationPool = [
    // --- EASY COMBINATIONS ---
    SankalpaChallenge(
      id: 'combo_read3_chant1',
      title: '3 Verses & 1 AI Chant',
      devanagari: 'पठन एवं श्रवण',
      description: 'Read 3 verses and play 1 AI chant',
      reward: 18,
      iconName: 'hearing',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Combo',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 3,
          label: 'Verses',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.aiChantsPlayed,
          target: 1,
          label: 'AI Chant',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_read3_acharya1',
      title: '3 Verses & 1 Inquiry',
      devanagari: 'स्वाध्याय एवं विचार',
      description: 'Read 3 verses and 1 Acharya study',
      reward: 18,
      iconName: 'psychology',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Combo',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 3,
          label: 'Verses',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.acharyaStudyCompleted,
          target: 1,
          label: 'Inquiry',
        ),
      ],
    ),

    // --- MEDIUM COMBINATIONS ---
    SankalpaChallenge(
      id: 'combo_sravana_manana',
      title: '5 Verses & 2 AI Chants',
      devanagari: 'श्रवण-मनन',
      description: 'Read 5 verses and play 2 AI chants',
      reward: 32,
      iconName: 'hearing',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Combo',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 5,
          label: 'Verses',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.aiChantsPlayed,
          target: 2,
          label: 'AI Chants',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_gita_nididhyasana',
      title: '5 Gita Verses & 1 Meditation',
      devanagari: 'गीता ध्यान',
      description: 'Read 5 Gita verses and 1 Nididhyāsana',
      reward: 35,
      iconName: 'self_improvement',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Combo',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadScripture,
          target: 5,
          targetId: 'gita',
          label: 'Gita',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.nididhyasanaCompleted,
          target: 1,
          label: 'Meditation',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_upanishad_chant',
      title: '5 Mantras & 3 AI Chants',
      devanagari: 'उपनिषद् नाद',
      description: 'Read 5 Upanishad mantras & 3 AI chants',
      reward: 38,
      iconName: 'graphic_eq',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Combo',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadCategory,
          target: 5,
          targetId: 'upanishads',
          label: 'Mantras',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.aiChantsPlayed,
          target: 3,
          label: 'AI Chants',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_study_sangha',
      title: '7 Verses & 1 Sangha Post',
      devanagari: 'स्वाध्याय-सत्सङ्ग',
      description: 'Read 7 verses and share in Sangha',
      reward: 36,
      iconName: 'groups',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Combo',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 7,
          label: 'Verses',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.sanghaInteractionsTotal,
          target: 1,
          label: 'Sangha',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_chant_nididhyasana',
      title: '3 AI Chants & 2 Meditations',
      devanagari: 'मन्त्र-ध्यान',
      description: 'Play 3 AI chants and 2 Nididhyāsanas',
      reward: 40,
      iconName: 'spa',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Combo',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.aiChantsPlayed,
          target: 3,
          label: 'AI Chants',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.nididhyasanaCompleted,
          target: 2,
          label: 'Meditations',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_acharya_sangha',
      title: '2 Inquiries & 1 Sangha Reply',
      devanagari: 'आचार्य-सङ्घ',
      description: '2 Acharya studies and 1 Sangha reply',
      reward: 36,
      iconName: 'forum',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Combo',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.acharyaStudyCompleted,
          target: 2,
          label: 'Inquiries',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.sanghaRepliesCreated,
          target: 1,
          label: 'Reply',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_prakarana_acharya',
      title: '6 Prakarana & 2 Inquiries',
      devanagari: 'प्रकरण-विचार',
      description: 'Read 6 Prakarana verses & 2 inquiries',
      reward: 38,
      iconName: 'diamond',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Combo',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadCategory,
          target: 6,
          targetId: 'prakarana',
          label: 'Prakarana',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.acharyaStudyCompleted,
          target: 2,
          label: 'Inquiries',
        ),
      ],
    ),

    // --- HARD COMBINATIONS ---
    SankalpaChallenge(
      id: 'combo_prasthana_traya',
      title: '10 Verses, 2 Chants & 1 Meditation',
      devanagari: 'त्रिवेणी साधना',
      description: '10 verses, 2 AI chants & 1 Nididhyāsana',
      reward: 65,
      iconName: 'auto_awesome',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Combo',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 10,
          label: 'Verses',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.aiChantsPlayed,
          target: 2,
          label: 'AI Chants',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.nididhyasanaCompleted,
          target: 1,
          label: 'Meditation',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_ashtavakra_silence',
      title: '8 Ashtavakra, 2 Chants & 1 Meditation',
      devanagari: 'साक्षी भाव',
      description: '8 Ashtavakra verses, 2 AI chants & 1 meditation',
      reward: 65,
      iconName: 'visibility',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Combo',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadScripture,
          target: 8,
          targetId: 'ashtavakra',
          label: 'Ashtavakra',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.aiChantsPlayed,
          target: 2,
          label: 'AI Chants',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.nididhyasanaCompleted,
          target: 1,
          label: 'Meditation',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_pancha_ratna',
      title: '12 Verses, 3 Chants & 1 Sangha',
      devanagari: 'पूर्ण साधना',
      description: '12 verses, 3 AI chants & 1 Sangha post',
      reward: 72,
      iconName: 'workspace_premium',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Combo',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 12,
          label: 'Verses',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.aiChantsPlayed,
          target: 3,
          label: 'AI Chants',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.sanghaInteractionsTotal,
          target: 1,
          label: 'Sangha',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_maha_sadhana',
      title: '25 Verses, 5 Chants & 2 Meditations',
      devanagari: 'महा साधना',
      description: '25 verses, 5 AI chants & 2 Nididhyāsanas',
      reward: 85,
      iconName: 'workspace_premium',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Combo',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 25,
          label: 'Verses',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.aiChantsPlayed,
          target: 5,
          label: 'AI Chants',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.nididhyasanaCompleted,
          target: 2,
          label: 'Meditations',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_purna_jnana',
      title: '20 Gita, 4 Inquiries & 2 Sangha',
      devanagari: 'पूर्ण ज्ञान',
      description: '20 Gita verses, 4 Acharya studies & 2 Sangha',
      reward: 85,
      iconName: 'auto_awesome',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Combo',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadScripture,
          target: 20,
          targetId: 'gita',
          label: 'Gita',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.acharyaStudyCompleted,
          target: 4,
          label: 'Inquiries',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.sanghaInteractionsTotal,
          target: 2,
          label: 'Sangha',
        ),
      ],
    ),
  ];

  // ===========================================================================
  // 4. WHOLE SCRIPTURE PARAYANA CHALLENGES (Locked until unlocked by algorithm)
  // ===========================================================================
  static const List<SankalpaChallenge> parayanaPool = [
    SankalpaChallenge(
      id: 'parayana_nirvana_shatkam',
      title: 'Nirvana Shatkam',
      devanagari: 'निर्वाणषट्कम् पारायण',
      description: 'All 6 verses',
      reward: 30,
      iconName: 'self_improvement',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: '6 Verses',
      isParayana: true,
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.wholeScriptureCompleted,
          target: 6,
          targetId: 'nirvana_shatkam',
          label: 'Verses',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'parayana_dakshinamurti',
      title: 'Dakshinamurti Stotram',
      devanagari: 'दक्षिणामूर्ति पारायण',
      description: 'All 10 verses',
      reward: 40,
      iconName: 'spa',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: '10 Verses',
      isParayana: true,
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.wholeScriptureCompleted,
          target: 10,
          targetId: 'dakshinamurti',
          label: 'Verses',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'parayana_mandukya',
      title: 'Mandukya Upanishad',
      devanagari: 'माण्डूक्य पारायण',
      description: 'All 12 mantras',
      reward: 60,
      iconName: 'nights_stay',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: '12 Mantras',
      isParayana: true,
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.wholeScriptureCompleted,
          target: 12,
          targetId: 'mandukya',
          label: 'Mantras',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'parayana_ishavasya',
      title: 'Ishavasya Upanishad',
      devanagari: 'ईशावास्य पारायण',
      description: 'All 18 mantras',
      reward: 65,
      iconName: 'wb_twilight',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: '18 Mantras',
      isParayana: true,
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.wholeScriptureCompleted,
          target: 18,
          targetId: 'ishavasya',
          label: 'Mantras',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'parayana_kaivalya',
      title: 'Kaivalya Upanishad',
      devanagari: 'कैवल्य पारायण',
      description: 'All 24 mantras',
      reward: 70,
      iconName: 'self_improvement',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: '24 Mantras',
      isParayana: true,
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.wholeScriptureCompleted,
          target: 24,
          targetId: 'kaivalya',
          label: 'Mantras',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'parayana_aitareya',
      title: 'Aitareya Upanishad',
      devanagari: 'ऐतरेय पारायण',
      description: 'All 33 mantras',
      reward: 75,
      iconName: 'psychology',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: '33 Mantras',
      isParayana: true,
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.wholeScriptureCompleted,
          target: 33,
          targetId: 'aitareya',
          label: 'Mantras',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'parayana_kena',
      title: 'Kena Upanishad',
      devanagari: 'केन पारायण',
      description: 'All 35 mantras',
      reward: 80,
      iconName: 'lightbulb',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: '35 Mantras',
      isParayana: true,
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.wholeScriptureCompleted,
          target: 35,
          targetId: 'kena',
          label: 'Mantras',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'parayana_drik_drishya',
      title: 'Drik-Drishya Viveka',
      devanagari: 'दृग्दृश्य पारायण',
      description: 'All 46 verses',
      reward: 85,
      iconName: 'visibility',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: '46 Verses',
      isParayana: true,
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.wholeScriptureCompleted,
          target: 46,
          targetId: 'drik_drishya',
          label: 'Verses',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'parayana_tattvabodha',
      title: 'Tattvabodha',
      devanagari: 'तत्त्वबोध पारायण',
      description: 'All 58 passages',
      reward: 90,
      iconName: 'fact_check',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: '58 Passages',
      isParayana: true,
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.wholeScriptureCompleted,
          target: 58,
          targetId: 'tattvabodha',
          label: 'Passages',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'parayana_mundaka',
      title: 'Mundaka Upanishad',
      devanagari: 'मुण्डक पारायण',
      description: 'All 64 mantras',
      reward: 100,
      iconName: 'flare',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: '64 Mantras',
      isParayana: true,
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.wholeScriptureCompleted,
          target: 64,
          targetId: 'mundaka',
          label: 'Mantras',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'parayana_atmabodha',
      title: 'Atmabodha',
      devanagari: 'आत्मबोध पारायण',
      description: 'All 68 verses',
      reward: 100,
      iconName: 'light_mode',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: '68 Verses',
      isParayana: true,
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.wholeScriptureCompleted,
          target: 68,
          targetId: 'atmabodha',
          label: 'Verses',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'parayana_katha',
      title: 'Katha Upanishad',
      devanagari: 'कठ पारायण',
      description: 'All 119 mantras',
      reward: 130,
      iconName: 'local_fire_department',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: '119 Mantras',
      isParayana: true,
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.wholeScriptureCompleted,
          target: 119,
          targetId: 'katha',
          label: 'Mantras',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'parayana_aparoksha',
      title: 'Aparokshanubhuti',
      devanagari: 'अपरोक्षानुभूति पारायण',
      description: 'All 144 verses',
      reward: 140,
      iconName: 'auto_awesome',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: '144 Verses',
      isParayana: true,
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.wholeScriptureCompleted,
          target: 144,
          targetId: 'aparokshanubhuti',
          label: 'Verses',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'parayana_ashtavakra',
      title: 'Ashtavakra Gita',
      devanagari: 'अष्टावक्र पारायण',
      description: 'All 298 verses',
      reward: 200,
      iconName: 'air',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: '298 Verses',
      isParayana: true,
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.wholeScriptureCompleted,
          target: 298,
          targetId: 'ashtavakra',
          label: 'Verses',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'parayana_vivekachudamani',
      title: 'Vivekachudamani',
      devanagari: 'विवेकचूडामणि पारायण',
      description: 'All 580 verses',
      reward: 250,
      iconName: 'diamond',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: '580 Verses',
      isParayana: true,
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.wholeScriptureCompleted,
          target: 580,
          targetId: 'vivekachudamani',
          label: 'Verses',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'parayana_gita',
      title: 'Bhagavad Gita',
      devanagari: 'भगवद्गीता पारायण',
      description: 'All 700 shlokas',
      reward: 350,
      iconName: 'workspace_premium',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: '700 Shlokas',
      isParayana: true,
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.wholeScriptureCompleted,
          target: 700,
          targetId: 'gita',
          label: 'Shlokas',
        ),
      ],
    ),
  ];

  /// Legacy standard IDs preserved for backward compatibility with existing tests.
  static const List<SankalpaChallenge> legacyStandardChallenges = [
    SankalpaChallenge(
      id: 'gita_contemplation',
      title: 'Gita Contemplation',
      devanagari: 'गीता चिन्तन',
      description: 'Complete 3 Acharya inquiries',
      reward: 35,
      iconName: 'auto_awesome',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Acharya',
    ),
    SankalpaChallenge(
      id: 'sankalpa_first_reflection',
      title: 'First Reflection',
      devanagari: 'प्रथम चिन्तन',
      description: 'Save 1 personal verse note',
      reward: 20,
      iconName: 'edit_note',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Milestone',
    ),
    SankalpaChallenge(
      id: 'sankalpa_sangha_voice',
      title: 'Voice in the Sangha',
      devanagari: 'सत्सङ्ग सहभागिता',
      description: 'Share a thought in Sangha',
      reward: 25,
      iconName: 'groups',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Sangha',
    ),
    SankalpaChallenge(
      id: 'sankalpa_upanishad_explorer',
      title: 'Upanishad Explorer',
      devanagari: 'उपनिषद् अन्वेषक',
      description: 'Bookmark 5 verses',
      reward: 30,
      iconName: 'bookmark_added',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Reading',
    ),
    SankalpaChallenge(
      id: 'sankalpa_gita_devotee',
      title: 'Gita Sadhaka',
      devanagari: 'गीता साधक',
      description: 'Complete 3 Acharya inquiries',
      reward: 35,
      iconName: 'auto_awesome',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Acharya',
    ),
    SankalpaChallenge(
      id: 'sankalpa_mantra_shravana',
      title: 'Mantra Shravana',
      devanagari: 'मन्त्र श्रवण',
      description: 'Listen to 5 AI recitations',
      reward: 25,
      iconName: 'graphic_eq',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'AI Chant',
    ),
  ];

  /// Pool of daily rotating challenges (excludes whole-scripture Pārāyaṇa).
  static final List<SankalpaChallenge> dailyPool = List.unmodifiable([
    ...readingPool,
    ...practicePool,
    ...combinationPool,
  ]);

  static final List<SankalpaChallenge> easyPool = List.unmodifiable(
    dailyPool.where((c) => c.difficulty == SankalpaDifficulty.easy),
  );

  static final List<SankalpaChallenge> mediumPool = List.unmodifiable(
    dailyPool.where((c) => c.difficulty == SankalpaDifficulty.medium),
  );

  static final List<SankalpaChallenge> hardPool = List.unmodifiable(
    dailyPool.where((c) => c.difficulty == SankalpaDifficulty.hard),
  );

  /// Complete catalog of all Sankalpa challenges.
  static final List<SankalpaChallenge> allChallenges = List.unmodifiable([
    ...dailyPool,
    ...parayanaPool,
    ...legacyStandardChallenges,
  ]);

  /// Backwards-compatible alias for `allChallenges`.
  static List<SankalpaChallenge> get standardChallenges => allChallenges;

  static SankalpaChallenge? byId(String id) {
    for (final c in allChallenges) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Navigation destination for the challenge ('scripture', 'acharya', 'sangha', or 'reader').
  String get actionDestination {
    if (requirements.isEmpty) return 'reader';
    final first = requirements.first;
    switch (first.type) {
      case SankalpaMetricType.versesReadScripture:
      case SankalpaMetricType.wholeScriptureCompleted:
        return first.targetId != null ? 'scripture' : 'reader';
      case SankalpaMetricType.nididhyasanaCompleted:
      case SankalpaMetricType.acharyaStudyCompleted:
        return 'acharya';
      case SankalpaMetricType.sanghaDiscussionsCreated:
      case SankalpaMetricType.sanghaRepliesCreated:
      case SankalpaMetricType.sanghaInteractionsTotal:
        return 'sangha';
      case SankalpaMetricType.versesReadAny:
      case SankalpaMetricType.versesReadCategory:
      case SankalpaMetricType.aiChantsPlayed:
        return 'reader';
    }
  }

  /// Optional scripture ID to open when [actionDestination] is `'scripture'`.
  String? get actionTargetId {
    if (requirements.isEmpty) return null;
    final first = requirements.first;
    if (first.type == SankalpaMetricType.versesReadScripture ||
        first.type == SankalpaMetricType.wholeScriptureCompleted) {
      return first.targetId;
    }
    return null;
  }
}

/// Manages daily automatic progress tracking, the 3-challenge daily triad
/// (1 Easy, 1 Medium, 1 Hard), daily cooldown after completing the triad,
/// algorithm-driven unlocking for Pool & Pārāyaṇa, and whole-scripture tracking.
class SankalpaState {
  SankalpaState({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  DateTime get now => _clock();

  static String dateKey(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  String get todayKey => dateKey(now);

  // --- Daily Tracked Counters (keyed by YYYY-MM-DD) ---
  String? _activeCounterDay;
  final Set<String> _todayReadVerses = {};
  final Map<String, Set<String>> _todayReadByScripture = {};
  final Map<String, Set<String>> _todayReadByCategory = {};
  int _todayAiChants = 0;
  int _todayNididhyasana = 0;
  int _todayAcharyaStudies = 0;
  int _todaySanghaDiscussions = 0;
  int _todaySanghaReplies = 0;

  // --- Cooldown dates where all 3 daily challenges were completed & awarded ---
  final Set<String> _cooldownDates = {};

  // --- Cumulative Whole-Scripture Read Verses (scriptureId -> Set<verseId>) ---
  final Map<String, Set<String>> _allTimeReadByScripture = {};
  final Map<String, int> _scriptureCanonicalTotals = {};

  void _ensureTodayBucket() {
    final key = todayKey;
    if (_activeCounterDay == key) return;
    _activeCounterDay = key;
    _todayReadVerses.clear();
    _todayReadByScripture.clear();
    _todayReadByCategory.clear();
    _todayAiChants = 0;
    _todayNididhyasana = 0;
    _todayAcharyaStudies = 0;
    _todaySanghaDiscussions = 0;
    _todaySanghaReplies = 0;
  }

  /// Whether today's 3-challenge Sankalpa triad has been completed and entered cooldown.
  bool get isOnCooldownToday => _cooldownDates.contains(todayKey);

  Set<String> get cooldownDates => Set.unmodifiable(_cooldownDates);

  int get distinctVerses =>
      _allTimeReadByScripture.values.fold(0, (n, verses) => n + verses.length);
  int get exploredScriptures => _allTimeReadByScripture.values
      .where((verses) => verses.isNotEmpty)
      .length;
  int get completedTriads => _cooldownDates.length;

  Map<String, Set<String>> get readVersesByScripture => {
    for (final e in _allTimeReadByScripture.entries)
      e.key: Set.unmodifiable(e.value),
  };

  /// Cumulative number of distinct verses opened for [scriptureId].
  int readVersesCountForScripture(String scriptureId) =>
      _allTimeReadByScripture[scriptureId]?.length ?? 0;

  /// Whether all verses of [scriptureId] have been opened cumulatively.
  bool isScriptureCompleted(String scriptureId) {
    final parayana = SankalpaChallenge.parayanaPool
        .where(
          (c) =>
              c.requirements.isNotEmpty &&
              c.requirements.first.targetId == scriptureId,
        )
        .firstOrNull;
    final canonicalTotal =
        _scriptureCanonicalTotals[scriptureId] ??
        parayana?.requirements.first.target ??
        0;
    if (canonicalTotal <= 0) return false;
    return readVersesCountForScripture(scriptureId) >= canonicalTotal;
  }

  int versesReadTodayCount() {
    _ensureTodayBucket();
    return _todayReadVerses.length;
  }

  int aiChantsTodayCount() {
    _ensureTodayBucket();
    return _todayAiChants;
  }

  int nididhyasanaTodayCount() {
    _ensureTodayBucket();
    return _todayNididhyasana;
  }

  int acharyaStudiesTodayCount() {
    _ensureTodayBucket();
    return _todayAcharyaStudies;
  }

  int sanghaDiscussionsTodayCount() {
    _ensureTodayBucket();
    return _todaySanghaDiscussions;
  }

  int sanghaRepliesTodayCount() {
    _ensureTodayBucket();
    return _todaySanghaReplies;
  }

  /// Deterministic selection of 3 challenges for a given calendar day:
  /// always 1 Easy, 1 Medium, and 1 Hard challenge.
  /// Consecutive days are guaranteed to rotate to a completely distinct triad.
  static List<SankalpaChallenge> triadForDate(DateTime date) {
    final dayEpoch = DateTime.utc(
      date.year,
      date.month,
      date.day,
    ).difference(DateTime.utc(2026, 1, 1)).inDays.abs();

    final easy = SankalpaChallenge.easyPool;
    final medium = SankalpaChallenge.mediumPool;
    final hard = SankalpaChallenge.hardPool;

    final c1 = easy[(dayEpoch * 5 + 1) % easy.length];
    final c2 = medium[(dayEpoch * 7 + 2) % medium.length];
    final c3 = hard[(dayEpoch * 11 + 3) % hard.length];

    return [c1, c2, c3];
  }

  /// The 3 active challenges for today (`[Easy, Medium, Hard]`).
  List<SankalpaChallenge> get todayChallenges => triadForDate(now);

  /// The 3 upcoming challenges for tomorrow (`[Easy, Medium, Hard]`).
  List<SankalpaChallenge> get tomorrowChallenges =>
      triadForDate(now.add(const Duration(days: 1)));

  /// Whether a challenge from the daily pool is unlocked today by the rotation algorithm.
  bool isPoolChallengeUnlockedToday(SankalpaChallenge challenge) {
    return todayChallenges.any((c) => c.id == challenge.id);
  }

  /// Algorithm for progressive Whole-Scripture (Pārāyaṇa) unlocking:
  /// Scriptures are ordered from shortest (12 mantras) to longest (700 shlokas).
  /// Each completed Daily Triad (`_cooldownDates.length`) or completed prior
  /// Pārāyaṇa unlocks the next scripture in sequence, starting from locked until
  /// the seeker completes at least 1 Daily Triad or reads 50% of the prior scripture.
  bool isParayanaUnlocked(
    SankalpaChallenge challenge, {
    required Set<String> completedChallengeIds,
  }) {
    if (completedChallengeIds.contains(challenge.id)) return true;
    final index = SankalpaChallenge.parayanaPool.indexWhere(
      (c) => c.id == challenge.id,
    );
    if (index < 0) return false;
    final completedParayanas = SankalpaChallenge.parayanaPool
        .where((c) => completedChallengeIds.contains(c.id))
        .length;
    final unlockedSlots = _cooldownDates.length + completedParayanas;
    return unlockedSlots > index;
  }

  /// Short label explaining how the algorithm unlocks a locked challenge.
  String lockReasonFor(
    SankalpaChallenge challenge, {
    required Set<String> completedChallengeIds,
  }) {
    if (challenge.isParayana) {
      final index = SankalpaChallenge.parayanaPool.indexWhere(
        (c) => c.id == challenge.id,
      );
      final needed = (index + 1).clamp(1, 99);
      return 'Stage $needed';
    }
    return 'Daily Pool';
  }

  /// Evaluates live progress for a single [SankalpaRequirement].
  SankalpaRequirementStatus evaluateRequirement(SankalpaRequirement req) {
    _ensureTodayBucket();
    switch (req.type) {
      case SankalpaMetricType.versesReadAny:
        return SankalpaRequirementStatus(
          requirement: req,
          current: _todayReadVerses.length,
          target: req.target,
        );
      case SankalpaMetricType.versesReadScripture:
        final count = _todayReadByScripture[req.targetId ?? '']?.length ?? 0;
        return SankalpaRequirementStatus(
          requirement: req,
          current: count,
          target: req.target,
        );
      case SankalpaMetricType.versesReadCategory:
        final count = _todayReadByCategory[req.targetId ?? '']?.length ?? 0;
        return SankalpaRequirementStatus(
          requirement: req,
          current: count,
          target: req.target,
        );
      case SankalpaMetricType.aiChantsPlayed:
        return SankalpaRequirementStatus(
          requirement: req,
          current: _todayAiChants,
          target: req.target,
        );
      case SankalpaMetricType.nididhyasanaCompleted:
        return SankalpaRequirementStatus(
          requirement: req,
          current: _todayNididhyasana,
          target: req.target,
        );
      case SankalpaMetricType.acharyaStudyCompleted:
        return SankalpaRequirementStatus(
          requirement: req,
          current: _todayAcharyaStudies + _todayNididhyasana,
          target: req.target,
        );
      case SankalpaMetricType.sanghaDiscussionsCreated:
        return SankalpaRequirementStatus(
          requirement: req,
          current: _todaySanghaDiscussions,
          target: req.target,
        );
      case SankalpaMetricType.sanghaRepliesCreated:
        return SankalpaRequirementStatus(
          requirement: req,
          current: _todaySanghaReplies,
          target: req.target,
        );
      case SankalpaMetricType.sanghaInteractionsTotal:
        return SankalpaRequirementStatus(
          requirement: req,
          current: _todaySanghaDiscussions + _todaySanghaReplies,
          target: req.target,
        );
      case SankalpaMetricType.wholeScriptureCompleted:
        final sid = req.targetId ?? '';
        final opened = _allTimeReadByScripture[sid]?.length ?? 0;
        final total = _scriptureCanonicalTotals[sid] ?? req.target;
        return SankalpaRequirementStatus(
          requirement: req,
          current: opened,
          target: total > 0 ? total : req.target,
        );
    }
  }

  /// Evaluates live progress for a [SankalpaChallenge].
  SankalpaProgress progressFor(
    SankalpaChallenge challenge, {
    required Set<String> completedChallengeIds,
  }) {
    final isDailyMember = todayChallenges.any((c) => c.id == challenge.id);
    final claimed = challenge.isParayana
        ? completedChallengeIds.contains(challenge.id)
        : (isDailyMember && isOnCooldownToday) ||
              completedChallengeIds.contains('$todayKey:${challenge.id}');
    final locked = challenge.isParayana
        ? !isParayanaUnlocked(
            challenge,
            completedChallengeIds: completedChallengeIds,
          )
        : !isDailyMember && !claimed;
    final statuses = challenge.requirements
        .map((r) => evaluateRequirement(r))
        .toList();
    return SankalpaProgress(
      challenge: challenge,
      statuses: statuses,
      isClaimed: claimed,
      isLocked: locked,
      lockReason: locked
          ? lockReasonFor(
              challenge,
              completedChallengeIds: completedChallengeIds,
            )
          : null,
    );
  }

  /// Progress list for today's 3 active challenges (`[Easy, Medium, Hard]`).
  List<SankalpaProgress> todayProgressList(Set<String> completedChallengeIds) =>
      todayChallenges
          .map(
            (c) => progressFor(c, completedChallengeIds: completedChallengeIds),
          )
          .toList();

  /// Number of today's 3 challenges completed (`0..3`).
  int completedTodayCount(Set<String> completedChallengeIds) =>
      todayProgressList(completedChallengeIds)
          .where((p) => p.isCompleted)
          .length;

  /// Total Dipa reward for completing all 3 of today's challenges.
  int get todayTriadReward =>
      todayChallenges.fold<int>(0, (sum, c) => sum + c.reward);

  // ===========================================================================
  // AUTOMATIC PROGRESS RECORDING METHODS
  // ===========================================================================

  /// Records that a verse was opened in the Reader.
  bool recordVerseRead({
    required String verseId,
    required String scriptureId,
    String? categoryName,
    int? totalScriptureVerses,
  }) {
    _ensureTodayBucket();
    if (verseId.isEmpty || scriptureId.isEmpty) return false;
    final addedToday = _todayReadVerses.add(verseId);
    (_todayReadByScripture[scriptureId] ??= {}).add(verseId);
    if (categoryName != null && categoryName.isNotEmpty) {
      (_todayReadByCategory[categoryName] ??= {}).add(verseId);
    }
    final addedAllTime = (_allTimeReadByScripture[scriptureId] ??= {}).add(
      verseId,
    );
    if (totalScriptureVerses != null && totalScriptureVerses > 0) {
      _scriptureCanonicalTotals[scriptureId] = totalScriptureVerses;
    }
    return addedToday || addedAllTime;
  }

  /// Records that a verse chant was played using AI powered TTS (`Gemini AI Voice`).
  void recordAiChantPlayed() {
    _ensureTodayBucket();
    _todayAiChants++;
  }

  /// Records that a Nididhyāsana contemplation was completed using AI Acharya.
  void recordNididhyasana() {
    _ensureTodayBucket();
    _todayNididhyasana++;
  }

  /// Records that an AI Acharya study or inquiry was completed.
  void recordAcharyaStudy() {
    _ensureTodayBucket();
    _todayAcharyaStudies++;
  }

  /// Records that a new discussion thread was created in Sangha.
  void recordSanghaDiscussionCreated() {
    _ensureTodayBucket();
    _todaySanghaDiscussions++;
  }

  /// Records that a comment/reply was posted on a Sangha discussion thread.
  void recordSanghaReplyCreated() {
    _ensureTodayBucket();
    _todaySanghaReplies++;
  }

  /// Marks today's 3-challenge triad as completed and on cooldown for today.
  bool markTodayCooldown() {
    return _cooldownDates.add(todayKey);
  }

  /// Checks whether all 3 of today's challenges have met their requirements.
  bool allTodayCompleted(Set<String> completedChallengeIds) {
    final list = todayProgressList(completedChallengeIds);
    return list.length == 3 && list.every((p) => p.isCompleted);
  }

  @visibleForTesting
  void satisfyRequirementForTesting(SankalpaRequirement req) {
    _ensureTodayBucket();
    switch (req.type) {
      case SankalpaMetricType.versesReadAny:
        for (var i = 0; i < req.target; i++) {
          recordVerseRead(verseId: 'test_v_$i', scriptureId: 'gita');
        }
      case SankalpaMetricType.versesReadScripture:
        final sid = req.targetId ?? 'gita';
        for (var i = 0; i < req.target; i++) {
          recordVerseRead(verseId: '${sid}_v_$i', scriptureId: sid);
        }
      case SankalpaMetricType.versesReadCategory:
        final cat = req.targetId ?? 'upanishads';
        for (var i = 0; i < req.target; i++) {
          recordVerseRead(
            verseId: '${cat}_v_$i',
            scriptureId: 'ishavasya',
            categoryName: cat,
          );
        }
      case SankalpaMetricType.aiChantsPlayed:
        for (var i = 0; i < req.target; i++) {
          recordAiChantPlayed();
        }
      case SankalpaMetricType.nididhyasanaCompleted:
        for (var i = 0; i < req.target; i++) {
          recordNididhyasana();
        }
      case SankalpaMetricType.acharyaStudyCompleted:
        for (var i = 0; i < req.target; i++) {
          recordAcharyaStudy();
        }
      case SankalpaMetricType.sanghaDiscussionsCreated:
        for (var i = 0; i < req.target; i++) {
          recordSanghaDiscussionCreated();
        }
      case SankalpaMetricType.sanghaRepliesCreated:
        for (var i = 0; i < req.target; i++) {
          recordSanghaReplyCreated();
        }
      case SankalpaMetricType.sanghaInteractionsTotal:
        for (var i = 0; i < req.target; i++) {
          recordSanghaReplyCreated();
        }
      case SankalpaMetricType.wholeScriptureCompleted:
        final sid = req.targetId ?? 'mandukya';
        for (var i = 0; i < req.target; i++) {
          recordVerseRead(
            verseId: '${sid}_all_$i',
            scriptureId: sid,
            totalScriptureVerses: req.target,
          );
        }
    }
  }

  Map<String, dynamic> toJson() {
    _ensureTodayBucket();
    return {
      'activeDay': _activeCounterDay,
      'todayReadVerses': _todayReadVerses.toList(),
      'todayReadByScripture': {
        for (final e in _todayReadByScripture.entries) e.key: e.value.toList(),
      },
      'todayReadByCategory': {
        for (final e in _todayReadByCategory.entries) e.key: e.value.toList(),
      },
      'todayAiChants': _todayAiChants,
      'todayNididhyasana': _todayNididhyasana,
      'todayAcharyaStudies': _todayAcharyaStudies,
      'todaySanghaDiscussions': _todaySanghaDiscussions,
      'todaySanghaReplies': _todaySanghaReplies,
      'cooldownDates': _cooldownDates.toList()..sort(),
      'allTimeReadByScripture': {
        for (final e in _allTimeReadByScripture.entries)
          e.key: e.value.toList(),
      },
      'scriptureCanonicalTotals': _scriptureCanonicalTotals,
    };
  }

  void loadFromJson(Map<String, dynamic>? json) {
    _todayReadVerses.clear();
    _todayReadByScripture.clear();
    _todayReadByCategory.clear();
    _todayAiChants = 0;
    _todayNididhyasana = 0;
    _todayAcharyaStudies = 0;
    _todaySanghaDiscussions = 0;
    _todaySanghaReplies = 0;
    _cooldownDates.clear();
    _allTimeReadByScripture.clear();
    _scriptureCanonicalTotals.clear();

    if (json == null) {
      _activeCounterDay = todayKey;
      return;
    }

    final savedDay = json['activeDay'] as String?;
    _activeCounterDay = todayKey;
    if (savedDay == todayKey) {
      _todayReadVerses.addAll(
        (json['todayReadVerses'] as List? ?? []).whereType<String>(),
      );
      final byScripture = json['todayReadByScripture'];
      if (byScripture is Map) {
        for (final e in byScripture.entries) {
          if (e.value is List) {
            _todayReadByScripture[e.key.toString()] = (e.value as List)
                .whereType<String>()
                .toSet();
          }
        }
      }
      final byCategory = json['todayReadByCategory'];
      if (byCategory is Map) {
        for (final e in byCategory.entries) {
          if (e.value is List) {
            _todayReadByCategory[e.key.toString()] = (e.value as List)
                .whereType<String>()
                .toSet();
          }
        }
      }
      _todayAiChants = (json['todayAiChants'] as num?)?.toInt() ?? 0;
      _todayNididhyasana = (json['todayNididhyasana'] as num?)?.toInt() ?? 0;
      _todayAcharyaStudies =
          (json['todayAcharyaStudies'] as num?)?.toInt() ?? 0;
      _todaySanghaDiscussions =
          (json['todaySanghaDiscussions'] as num?)?.toInt() ?? 0;
      _todaySanghaReplies = (json['todaySanghaReplies'] as num?)?.toInt() ?? 0;
    }

    _cooldownDates.addAll(
      (json['cooldownDates'] as List? ?? []).whereType<String>(),
    );

    final allTime = json['allTimeReadByScripture'];
    if (allTime is Map) {
      for (final e in allTime.entries) {
        if (e.value is List) {
          _allTimeReadByScripture[e.key.toString()] = (e.value as List)
              .whereType<String>()
              .toSet();
        }
      }
    }

    final totals = json['scriptureCanonicalTotals'];
    if (totals is Map) {
      for (final e in totals.entries) {
        if (e.value is num) {
          _scriptureCanonicalTotals[e.key.toString()] = (e.value as num)
              .toInt();
        }
      }
    }
  }
}
