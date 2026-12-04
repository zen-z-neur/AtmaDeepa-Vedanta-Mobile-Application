import 'dart:math';

import 'package:flutter/foundation.dart';

/// Categories of automatically tracked spiritual disciplines (Sankalpas).
enum SankalpaMetricType {
  /// Opening/completing any verse or reading block in the Reader today.
  versesReadAny,

  /// Completing verses of a specific scripture (`targetId = scriptureId`) today.
  versesReadScripture,

  /// Completing verses of a scripture category (`targetId = category.name`) today.
  versesReadCategory,

  /// Studying across multiple distinct scriptures today.
  distinctScripturesReadToday,

  /// Listening to shloka chants (Grantha Vaani or verse player) today.
  aiChantsPlayed,

  /// Completing a Nididhyāsana contemplation guide on a verse today.
  nididhyasanaCompleted,

  /// Completing an AI Acharya study or verse commentary today.
  acharyaStudyCompleted,

  /// Completing a guided Daily Sādhana practice today.
  sadhanaCompleted,

  /// Completing an Inner-State Guidance practice or reflection today.
  innerGuidanceCompleted,

  /// Saving a personal reflection note on a verse today.
  reflectionsWritten,

  /// Completing today's 3-question Daily Quiz.
  dailyQuizCompleted,

  /// Creating a new discussion thread in Sangha community today.
  sanghaDiscussionsCreated,

  /// Commenting / replying on a discussion thread in Sangha community today.
  sanghaRepliesCreated,

  /// Participating in Sangha (either creating a discussion or replying) today.
  sanghaInteractionsTotal,

  /// Cumulative whole-scripture completion (retained for Milestones / Pārāyaṇa).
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

  /// True if this is a cumulative whole-scripture Pārāyaṇa milestone.
  final bool isParayana;

  // ===========================================================================
  // 1. READING CHALLENGES (Svādhyāya — General & Broad Categories)
  // ===========================================================================
  static const List<SankalpaChallenge> readingPool = [
    // --- EASY READING (4–6 Dipas) ---
    SankalpaChallenge(
      id: 'read_any_3',
      title: 'Read 3 Passages',
      devanagari: '३ श्लोक पठन',
      description: 'Read 3 passages in any scripture',
      reward: 4,
      iconName: 'auto_stories',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Reading',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 3,
          label: 'Passages',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_any_5',
      title: 'Read 5 Passages',
      devanagari: '५ श्लोक पठन',
      description: 'Read 5 passages in any scripture',
      reward: 4,
      iconName: 'menu_book',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Reading',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 5,
          label: 'Passages',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_gita_3',
      title: '3 Gita Shlokas',
      devanagari: 'गीता ३ श्लोक',
      description: 'Read 3 Bhagavad Gita verses',
      reward: 4,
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
      reward: 4,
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
      id: 'read_prakarana_3',
      title: '3 Prakarana Verses',
      devanagari: 'प्रकरण ३ श्लोक',
      description: 'Read 3 foundational Vedanta verses',
      reward: 4,
      iconName: 'diamond',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Prakarana',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadCategory,
          target: 3,
          targetId: 'prakarana',
          label: 'Prakarana',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_scriptures_2',
      title: 'Two Streams',
      devanagari: 'द्वि-ग्रन्थ पठन',
      description: 'Read from 2 different scriptures today',
      reward: 5,
      iconName: 'library_books',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Reading',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.distinctScripturesReadToday,
          target: 2,
          label: 'Scriptures',
        ),
      ],
    ),

    // --- MEDIUM READING (36–46 Dipas) ---
    SankalpaChallenge(
      id: 'read_any_10',
      title: 'Read 10 Passages',
      devanagari: '१० श्लोक पठन',
      description: 'Read 10 passages in any scripture',
      reward: 9,
      iconName: 'menu_book',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Reading',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 10,
          label: 'Passages',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_any_15',
      title: 'Read 15 Passages',
      devanagari: '१५ श्लोक पठन',
      description: 'Read 15 passages in any scripture',
      reward: 11,
      iconName: 'auto_stories',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Reading',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 15,
          label: 'Passages',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_any_20',
      title: 'Read 20 Verses',
      devanagari: '२० श्लोक पठन',
      description: 'Read 20 scripture verses today',
      reward: 12,
      iconName: 'library_books',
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
      reward: 10,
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
      id: 'read_upanishad_7',
      title: '7 Upanishad Mantras',
      devanagari: 'उपनिषद् ७ मन्त्र',
      description: 'Read 7 Upanishad mantras',
      reward: 10,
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
      id: 'read_prakarana_8',
      title: '8 Prakarana Verses',
      devanagari: 'प्रकरण ८ श्लोक',
      description: 'Read 8 Prakarana Grantha verses',
      reward: 10,
      iconName: 'diamond',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Prakarana',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadCategory,
          target: 8,
          targetId: 'prakarana',
          label: 'Prakarana',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_scriptures_3',
      title: 'Three Streams',
      devanagari: 'त्रि-ग्रन्थ पठन',
      description: 'Read from 3 different scriptures today',
      reward: 11,
      iconName: 'library_books',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Reading',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.distinctScripturesReadToday,
          target: 3,
          label: 'Scriptures',
        ),
      ],
    ),

    // --- HARD READING (68–80 Dipas) ---
    SankalpaChallenge(
      id: 'read_any_30',
      title: 'Read 30 Verses',
      devanagari: '३० श्लोक पठन',
      description: 'Deep study of 30 passages today',
      reward: 15,
      iconName: 'workspace_premium',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Reading',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 30,
          label: 'Passages',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_any_40',
      title: 'Maha-Svadhyaya',
      devanagari: 'महा-स्वाध्याय',
      description: 'Deep immersion of 40 passages today',
      reward: 18,
      iconName: 'workspace_premium',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Reading',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 40,
          label: 'Passages',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_gita_20',
      title: '20 Gita Shlokas',
      devanagari: 'गीता २० श्लोक',
      description: 'Read 20 Bhagavad Gita verses today',
      reward: 16,
      iconName: 'auto_stories',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Gita',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadScripture,
          target: 20,
          targetId: 'gita',
          label: 'Gita',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_upanishad_18',
      title: '18 Upanishad Mantras',
      devanagari: 'उपनिषद् १८ मन्त्र',
      description: 'Read 18 Upanishad mantras today',
      reward: 16,
      iconName: 'wb_sunny',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Upanishad',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadCategory,
          target: 18,
          targetId: 'upanishads',
          label: 'Mantras',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'read_scriptures_4',
      title: 'Four Sacred Doors',
      devanagari: 'चतुर्ग्रन्थ अध्ययन',
      description: 'Read from 4 different scriptures today',
      reward: 16,
      iconName: 'library_books',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Reading',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.distinctScripturesReadToday,
          target: 4,
          label: 'Scriptures',
        ),
      ],
    ),
  ];

  // ===========================================================================
  // 2. SADHANA, INNER STATE, REFLECTION & QUIZ POOL (Modern App Practices)
  // ===========================================================================
  static const List<SankalpaChallenge> sadhanaAndInnerPool = [
    // --- EASY ---
    SankalpaChallenge(
      id: 'sadhana_1',
      title: '1 Guided Sadhana',
      devanagari: '१ दैनिक साधना',
      description: 'Complete 1 guided Sadhana practice',
      reward: 5,
      iconName: 'self_improvement',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Sadhana',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.sadhanaCompleted,
          target: 1,
          label: 'Sadhana',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'inner_guidance_1',
      title: 'Inner-State Practice',
      devanagari: 'मनःस्थिति साधना',
      description: 'Complete 1 Inner-State guidance practice',
      reward: 5,
      iconName: 'spa',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Inner State',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.innerGuidanceCompleted,
          target: 1,
          label: 'Practice',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'reflection_1',
      title: '1 Verse Reflection',
      devanagari: '१ श्लोक मनन',
      description: 'Write and save 1 personal reflection',
      reward: 4,
      iconName: 'edit_note',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Reflection',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.reflectionsWritten,
          target: 1,
          label: 'Reflection',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'daily_quiz_1',
      title: 'Daily Quiz',
      devanagari: 'दैनिक प्रश्नोत्तरी',
      description: "Complete today's 3-question quiz",
      reward: 4,
      iconName: 'quiz',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Quiz',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.dailyQuizCompleted,
          target: 1,
          label: 'Quiz',
        ),
      ],
    ),

    // --- MEDIUM ---
    SankalpaChallenge(
      id: 'sadhana_2',
      title: '2 Guided Sadhanas',
      devanagari: '२ साधना अभ्यास',
      description: 'Complete 2 Sadhana sittings today',
      reward: 11,
      iconName: 'self_improvement',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Sadhana',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.sadhanaCompleted,
          target: 2,
          label: 'Sadhanas',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'reflection_2',
      title: '2 Verse Reflections',
      devanagari: '२ श्लोक मनन',
      description: 'Save personal notes on 2 passages',
      reward: 10,
      iconName: 'edit_note',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Reflection',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.reflectionsWritten,
          target: 2,
          label: 'Reflections',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'inner_guidance_2',
      title: '2 Inner-State Practices',
      devanagari: '२ अन्तःस्थिति अभ्यास',
      description: 'Complete 2 Inner-State practices',
      reward: 10,
      iconName: 'spa',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Inner State',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.innerGuidanceCompleted,
          target: 2,
          label: 'Practices',
        ),
      ],
    ),

    // --- HARD ---
    SankalpaChallenge(
      id: 'sadhana_3',
      title: '3 Guided Sadhanas',
      devanagari: '३ साधना सत्र',
      description: 'Complete 3 Sadhana sittings today',
      reward: 16,
      iconName: 'self_improvement',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Sadhana',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.sadhanaCompleted,
          target: 3,
          label: 'Sadhanas',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'reflection_4',
      title: '4 Verse Reflections',
      devanagari: '४ गहन मनन',
      description: 'Journal personal insights on 4 passages',
      reward: 15,
      iconName: 'edit_note',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Reflection',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.reflectionsWritten,
          target: 4,
          label: 'Reflections',
        ),
      ],
    ),
  ];

  // ===========================================================================
  // 3. CHANTING (GRANTHA VAANI), NIDIDHYASANA, ACHARYA & SANGHA POOL
  // ===========================================================================
  static const List<SankalpaChallenge> practicePool = [
    // --- EASY PRACTICE (16–25 Dipas) ---
    SankalpaChallenge(
      id: 'ai_chant_1',
      title: '1 Shloka Chant',
      devanagari: '१ मन्त्र श्रवण',
      description: 'Listen to 1 shloka chant',
      reward: 4,
      iconName: 'graphic_eq',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Chanting',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.aiChantsPlayed,
          target: 1,
          label: 'Chant',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'ai_chant_3',
      title: '3 Shloka Chants',
      devanagari: '३ मन्त्र श्रवण',
      description: 'Listen to 3 shloka chants',
      reward: 5,
      iconName: 'graphic_eq',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Chanting',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.aiChantsPlayed,
          target: 3,
          label: 'Chants',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'nididhyasana_1',
      title: '1 Nididhyāsana',
      devanagari: '१ निदिध्यासन',
      description: 'Bring 1 verse into daily life via AI',
      reward: 5,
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
      description: 'Ask AI Acharya or study a verse',
      reward: 6,
      iconName: 'psychology',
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
      description: 'Share a thought in Sangha',
      reward: 5,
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
      description: 'Reply thoughtfully in Sangha',
      reward: 4,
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

    // --- MEDIUM PRACTICE (36–48 Dipas) ---
    SankalpaChallenge(
      id: 'ai_chant_5',
      title: '5 Shloka Chants',
      devanagari: '५ श्लोक श्रवण',
      description: 'Listen to 5 shlokas in Grantha Vaani or Reader',
      reward: 10,
      iconName: 'graphic_eq',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Chanting',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.aiChantsPlayed,
          target: 5,
          label: 'Chants',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'ai_chant_7',
      title: '7 Shloka Chants',
      devanagari: '७ श्लोक श्रवण',
      description: 'Listen to 7 shloka chants today',
      reward: 11,
      iconName: 'music_note',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Chanting',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.aiChantsPlayed,
          target: 7,
          label: 'Chants',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'nididhyasana_2',
      title: '2 Nididhyāsanas',
      devanagari: '२ निदिध्यासन',
      description: 'Complete 2 verse contemplations',
      reward: 11,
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
      id: 'acharya_study_2',
      title: '2 Acharya Studies',
      devanagari: '२ आचार्य संवाद',
      description: 'Complete 2 Acharya or commentary studies',
      reward: 12,
      iconName: 'psychology',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Acharya',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.acharyaStudyCompleted,
          target: 2,
          label: 'Studies',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'sangha_reply_2',
      title: '2 Sangha Replies',
      devanagari: '२ सङ्घ उत्तर',
      description: 'Reply to 2 Sangha discussions',
      reward: 9,
      iconName: 'chat_bubble_outline',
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
      reward: 11,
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

    // --- HARD PRACTICE (68–82 Dipas) ---
    SankalpaChallenge(
      id: 'ai_chant_10',
      title: '10 AI Shloka Chants',
      devanagari: '१० श्लोक श्रवण',
      description: 'Listen to 10 shloka chants today',
      reward: 15,
      iconName: 'music_note',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Chanting',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.aiChantsPlayed,
          target: 10,
          label: 'Chants',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'ai_chant_15',
      title: '15 Shloka Chants',
      devanagari: '१५ श्लोक श्रवण',
      description: 'Continuous Grantha Vaani or chant session',
      reward: 18,
      iconName: 'music_note',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Chanting',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.aiChantsPlayed,
          target: 15,
          label: 'Chants',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'nididhyasana_3',
      title: '3 Nididhyāsanas',
      devanagari: '३ निदिध्यासन',
      description: 'Complete 3 deep verse contemplations',
      reward: 15,
      iconName: 'spa',
      difficulty: SankalpaDifficulty.hard,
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
      description: 'Complete 3 Acharya or commentary studies',
      reward: 16,
      iconName: 'record_voice_over',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Acharya',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.acharyaStudyCompleted,
          target: 3,
          label: 'Studies',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'sangha_interact_4',
      title: '4 Sangha Contributions',
      devanagari: '४ सङ्घ संवाद',
      description: 'Post or reply 4 times in Sangha',
      reward: 15,
      iconName: 'groups',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Sangha',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.sanghaInteractionsTotal,
          target: 4,
          label: 'Sangha',
        ),
      ],
    ),
  ];

  // ===========================================================================
  // 4. HOLISTIC COMBINATIONS (Blending Reading, Sadhana, Quiz, Reflection, etc.)
  // ===========================================================================
  static const List<SankalpaChallenge> combinationPool = [
    // --- EASY COMBINATIONS (20–25 Dipas) ---
    SankalpaChallenge(
      id: 'combo_read3_chant1',
      title: '3 Passages & 1 Chant',
      devanagari: 'पठन एवं श्रवण',
      description: 'Read 3 passages and listen to 1 chant',
      reward: 5,
      iconName: 'graphic_eq',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Holistic',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 3,
          label: 'Passages',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.aiChantsPlayed,
          target: 1,
          label: 'Chant',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_read3_reflect1',
      title: '3 Passages & 1 Reflection',
      devanagari: 'स्वाध्याय एवं मनन',
      description: 'Read 3 passages and save 1 reflection',
      reward: 5,
      iconName: 'edit_note',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Holistic',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 3,
          label: 'Passages',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.reflectionsWritten,
          target: 1,
          label: 'Reflection',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_read3_sadhana1',
      title: '3 Passages & 1 Sadhana',
      devanagari: 'स्वाध्याय एवं साधना',
      description: 'Read 3 passages and complete 1 Sadhana',
      reward: 5,
      iconName: 'self_improvement',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Holistic',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 3,
          label: 'Passages',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.sadhanaCompleted,
          target: 1,
          label: 'Sadhana',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_quiz1_read3',
      title: 'Daily Quiz & 3 Passages',
      devanagari: 'विवेक एवं स्वाध्याय',
      description: 'Complete Daily Quiz and read 3 passages',
      reward: 5,
      iconName: 'quiz',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Holistic',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.dailyQuizCompleted,
          target: 1,
          label: 'Quiz',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 3,
          label: 'Passages',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_read3_inner1',
      title: '3 Passages & Inner Practice',
      devanagari: 'पठन एवं अन्तःशान्ति',
      description: 'Read 3 passages and 1 Inner-State practice',
      reward: 5,
      iconName: 'spa',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Holistic',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 3,
          label: 'Passages',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.innerGuidanceCompleted,
          target: 1,
          label: 'Inner State',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_read3_acharya1',
      title: '3 Passages & 1 Inquiry',
      devanagari: 'स्वाध्याय एवं विचार',
      description: 'Read 3 passages and 1 Acharya study',
      reward: 6,
      iconName: 'psychology',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Holistic',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 3,
          label: 'Passages',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.acharyaStudyCompleted,
          target: 1,
          label: 'Inquiry',
        ),
      ],
    ),

    // --- MEDIUM COMBINATIONS (38–46 Dipas) ---
    SankalpaChallenge(
      id: 'combo_sravana_manana',
      title: '5 Passages & 2 Chants',
      devanagari: 'श्रवण-मनन',
      description: 'Read 5 passages and listen to 2 chants',
      reward: 10,
      iconName: 'graphic_eq',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Holistic',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 5,
          label: 'Passages',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.aiChantsPlayed,
          target: 2,
          label: 'Chants',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_read5_sadhana1',
      title: '5 Passages & 1 Sadhana',
      devanagari: 'पठन एवं साधना',
      description: 'Read 5 passages and complete 1 Sadhana',
      reward: 10,
      iconName: 'self_improvement',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Holistic',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 5,
          label: 'Passages',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.sadhanaCompleted,
          target: 1,
          label: 'Sadhana',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_read5_reflect1',
      title: '5 Passages & 1 Reflection',
      devanagari: 'स्वाध्याय-चिन्तन',
      description: 'Read 5 passages and save 1 reflection',
      reward: 10,
      iconName: 'edit_note',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Holistic',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 5,
          label: 'Passages',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.reflectionsWritten,
          target: 1,
          label: 'Reflection',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_sadhana1_quiz1',
      title: 'Sadhana & Daily Quiz',
      devanagari: 'साधना एवं विवेक',
      description: 'Complete 1 Sadhana and Daily Quiz',
      reward: 10,
      iconName: 'quiz',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Holistic',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.sadhanaCompleted,
          target: 1,
          label: 'Sadhana',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.dailyQuizCompleted,
          target: 1,
          label: 'Quiz',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_inner1_sadhana1',
      title: 'Inner State & Sadhana',
      devanagari: 'अन्तःशान्ति साधना',
      description: '1 Inner-State practice and 1 Sadhana',
      reward: 11,
      iconName: 'spa',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Holistic',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.innerGuidanceCompleted,
          target: 1,
          label: 'Inner State',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.sadhanaCompleted,
          target: 1,
          label: 'Sadhana',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_read5_nididhyasana1',
      title: '5 Passages & 1 Meditation',
      devanagari: 'स्वाध्याय-निदिध्यासन',
      description: 'Read 5 passages and 1 Nididhyāsana',
      reward: 11,
      iconName: 'auto_awesome',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Holistic',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 5,
          label: 'Passages',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.nididhyasanaCompleted,
          target: 1,
          label: 'Nididhyāsana',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_study_sangha',
      title: '7 Passages & 1 Sangha',
      devanagari: 'स्वाध्याय-सत्सङ्ग',
      description: 'Read 7 passages and share in Sangha',
      reward: 10,
      iconName: 'groups',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Holistic',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 7,
          label: 'Passages',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.sanghaInteractionsTotal,
          target: 1,
          label: 'Sangha',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_chant3_reflect1',
      title: '3 Chants & 1 Reflection',
      devanagari: 'नाद एवं मनन',
      description: 'Listen to 3 chants and save 1 reflection',
      reward: 10,
      iconName: 'music_note',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Holistic',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.aiChantsPlayed,
          target: 3,
          label: 'Chants',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.reflectionsWritten,
          target: 1,
          label: 'Reflection',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_acharya1_reflect1',
      title: '1 Acharya Study & 1 Reflection',
      devanagari: 'विचार एवं मनन',
      description: 'Complete 1 Acharya study and save 1 note',
      reward: 11,
      iconName: 'psychology',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Holistic',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.acharyaStudyCompleted,
          target: 1,
          label: 'Acharya',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.reflectionsWritten,
          target: 1,
          label: 'Reflection',
        ),
      ],
    ),

    // --- HARD COMBINATIONS (74–88 Dipas) ---
    SankalpaChallenge(
      id: 'combo_triveni_daily',
      title: '10 Passages, Sadhana & Reflection',
      devanagari: 'त्रिवेणी साधना',
      description: 'Read 10 passages, 1 Sadhana & 1 reflection',
      reward: 17,
      iconName: 'auto_awesome',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Holistic',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 10,
          label: 'Passages',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.sadhanaCompleted,
          target: 1,
          label: 'Sadhana',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.reflectionsWritten,
          target: 1,
          label: 'Reflection',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_prasthana_traya',
      title: '10 Passages, 2 Chants & 1 Meditation',
      devanagari: 'श्रवण-मनन-निदिध्यासन',
      description: '10 passages, 2 chants & 1 Nididhyāsana',
      reward: 17,
      iconName: 'auto_awesome',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Holistic',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 10,
          label: 'Passages',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.aiChantsPlayed,
          target: 2,
          label: 'Chants',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.nididhyasanaCompleted,
          target: 1,
          label: 'Nididhyāsana',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_holistic_day',
      title: '10 Passages, Daily Quiz & Sadhana',
      devanagari: 'पूर्ण दैनिक अभ्यास',
      description: 'Read 10 passages, Daily Quiz & 1 Sadhana',
      reward: 16,
      iconName: 'workspace_premium',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Holistic',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 10,
          label: 'Passages',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.dailyQuizCompleted,
          target: 1,
          label: 'Quiz',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.sadhanaCompleted,
          target: 1,
          label: 'Sadhana',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_inner_harmony',
      title: '8 Passages, Inner State & Sadhana',
      devanagari: 'समत्व साधना',
      description: '8 passages, 1 Inner-State & 1 Sadhana',
      reward: 17,
      iconName: 'spa',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Holistic',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 8,
          label: 'Passages',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.innerGuidanceCompleted,
          target: 1,
          label: 'Inner State',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.sadhanaCompleted,
          target: 1,
          label: 'Sadhana',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_pancha_ratna',
      title: '12 Passages, 3 Chants & 1 Sangha',
      devanagari: 'पूर्ण साधना',
      description: '12 passages, 3 chants & 1 Sangha contribution',
      reward: 17,
      iconName: 'groups',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Holistic',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 12,
          label: 'Passages',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.aiChantsPlayed,
          target: 3,
          label: 'Chants',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.sanghaInteractionsTotal,
          target: 1,
          label: 'Sangha',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_deep_contemplation',
      title: '15 Passages, 2 Chants & 2 Reflections',
      devanagari: 'गहन स्वाध्याय',
      description: '15 passages, 2 chants & 2 reflections',
      reward: 18,
      iconName: 'edit_note',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Holistic',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 15,
          label: 'Passages',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.aiChantsPlayed,
          target: 2,
          label: 'Chants',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.reflectionsWritten,
          target: 2,
          label: 'Reflections',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'combo_maha_sadhana',
      title: '20 Passages, 3 Chants & 1 Sadhana',
      devanagari: 'महा साधना',
      description: '20 passages, 3 chants & 1 guided Sadhana',
      reward: 20,
      iconName: 'workspace_premium',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: 'Holistic',
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.versesReadAny,
          target: 20,
          label: 'Passages',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.aiChantsPlayed,
          target: 3,
          label: 'Chants',
        ),
        SankalpaRequirement(
          type: SankalpaMetricType.sadhanaCompleted,
          target: 1,
          label: 'Sadhana',
        ),
      ],
    ),
  ];

  // ===========================================================================
  // 5. WHOLE SCRIPTURE PARAYANA MILESTONES (Used by PracticeMilestone)
  // ===========================================================================
  static const List<SankalpaChallenge> parayanaPool = [
    SankalpaChallenge(
      id: 'parayana_nirvana_shatkam',
      title: 'Nirvana Shatkam',
      devanagari: 'निर्वाणषट्कम् पारायण',
      description: 'All 6 verses',
      reward: 12,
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
      reward: 16,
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
      reward: 22,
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
      reward: 30,
      iconName: 'wb_twilight',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: '18 Mantras',
      isParayana: true,
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.wholeScriptureCompleted,
          target: 18,
          targetId: 'isha',
          label: 'Mantras',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'parayana_kaivalya',
      title: 'Kaivalya Upanishad',
      devanagari: 'कैवल्य पारायण',
      description: 'All 25 mantras',
      reward: 30,
      iconName: 'self_improvement',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: '25 Mantras',
      isParayana: true,
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.wholeScriptureCompleted,
          target: 25,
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
      reward: 30,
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
      description: 'All 34 mantras',
      reward: 30,
      iconName: 'light_mode',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: '34 Mantras',
      isParayana: true,
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.wholeScriptureCompleted,
          target: 34,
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
      reward: 45,
      iconName: 'visibility',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: '46 Verses',
      isParayana: true,
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.wholeScriptureCompleted,
          target: 46,
          targetId: 'drik_drishya_viveka',
          label: 'Verses',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'parayana_tattvabodha',
      title: 'Tattvabodha',
      devanagari: 'तत्त्वबोध पारायण',
      description: 'All 38 passages',
      reward: 45,
      iconName: 'menu_book',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: '38 Passages',
      isParayana: true,
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.wholeScriptureCompleted,
          target: 38,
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
      reward: 45,
      iconName: 'auto_awesome',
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
      reward: 45,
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
      reward: 65,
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
      reward: 65,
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
      reward: 90,
      iconName: 'menu_book',
      difficulty: SankalpaDifficulty.hard,
      categoryTag: '298 Verses',
      isParayana: true,
      requirements: [
        SankalpaRequirement(
          type: SankalpaMetricType.wholeScriptureCompleted,
          target: 298,
          targetId: 'ashtavakra_gita',
          label: 'Verses',
        ),
      ],
    ),
    SankalpaChallenge(
      id: 'parayana_vivekachudamani',
      title: 'Vivekachudamani',
      devanagari: 'विवेकचूडामणि पारायण',
      description: 'All 580 verses',
      reward: 90,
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
      reward: 120,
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
      reward: 9,
      iconName: 'auto_awesome',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Acharya',
    ),
    SankalpaChallenge(
      id: 'sankalpa_first_reflection',
      title: 'First Reflection',
      devanagari: 'प्रथम चिन्तन',
      description: 'Save 1 personal verse note',
      reward: 5,
      iconName: 'edit_note',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Milestone',
    ),
    SankalpaChallenge(
      id: 'sankalpa_sangha_voice',
      title: 'Voice in the Sangha',
      devanagari: 'सत्सङ्ग सहभागिता',
      description: 'Share a thought in Sangha',
      reward: 6,
      iconName: 'groups',
      difficulty: SankalpaDifficulty.easy,
      categoryTag: 'Sangha',
    ),
    SankalpaChallenge(
      id: 'sankalpa_upanishad_explorer',
      title: 'Upanishad Explorer',
      devanagari: 'उपनिषद् अन्वेषक',
      description: 'Bookmark 5 verses',
      reward: 8,
      iconName: 'bookmark_added',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Reading',
    ),
    SankalpaChallenge(
      id: 'sankalpa_gita_devotee',
      title: 'Gita Sadhaka',
      devanagari: 'गीता साधक',
      description: 'Complete 3 Acharya inquiries',
      reward: 9,
      iconName: 'auto_awesome',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Acharya',
    ),
    SankalpaChallenge(
      id: 'sankalpa_mantra_shravana',
      title: 'Mantra Shravana',
      devanagari: 'मन्त्र श्रवण',
      description: 'Listen to 5 AI recitations',
      reward: 8,
      iconName: 'graphic_eq',
      difficulty: SankalpaDifficulty.medium,
      categoryTag: 'Chanting',
    ),
  ];

  /// Pool of daily rotating challenges (excludes whole-scripture Pārāyaṇa).
  static final List<SankalpaChallenge> dailyPool = List.unmodifiable([
    ...readingPool,
    ...sadhanaAndInnerPool,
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

  /// Navigation destination for the challenge.
  String get actionDestination {
    if (requirements.isEmpty) return 'reader';
    final first = requirements.first;
    switch (first.type) {
      case SankalpaMetricType.versesReadScripture:
      case SankalpaMetricType.wholeScriptureCompleted:
        return first.targetId != null ? 'scripture' : 'reader';
      case SankalpaMetricType.versesReadAny:
      case SankalpaMetricType.versesReadCategory:
      case SankalpaMetricType.distinctScripturesReadToday:
      case SankalpaMetricType.reflectionsWritten:
        return 'reader';
      case SankalpaMetricType.aiChantsPlayed:
        return 'granthaVaani';
      case SankalpaMetricType.nididhyasanaCompleted:
      case SankalpaMetricType.acharyaStudyCompleted:
        return 'acharya';
      case SankalpaMetricType.sadhanaCompleted:
        return 'sadhana';
      case SankalpaMetricType.innerGuidanceCompleted:
        return 'innerState';
      case SankalpaMetricType.dailyQuizCompleted:
        return 'dailyQuiz';
      case SankalpaMetricType.sanghaDiscussionsCreated:
      case SankalpaMetricType.sanghaRepliesCreated:
      case SankalpaMetricType.sanghaInteractionsTotal:
        return 'sangha';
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
/// (1 Easy, 1 Medium, 1 Hard) randomly circulated from the pools, daily bonus,
/// and cooldown after completing all 3.
class SankalpaState {
  SankalpaState({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  /// Extra Dipa bonus awarded upon completing all 3 of today's Sankalpas.
  static const int triadCompletionBonus = 10;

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
  final Set<String> _todayReflections = {};
  int _todayAiChants = 0;
  int _todayNididhyasana = 0;
  int _todayAcharyaStudies = 0;
  int _todaySadhana = 0;
  int _todayInnerGuidance = 0;
  bool _todayQuizCompleted = false;
  int _todaySanghaDiscussions = 0;
  int _todaySanghaReplies = 0;

  // --- Cooldown dates where all 3 daily challenges + bonus were completed ---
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
    _todayReflections.clear();
    _todayAiChants = 0;
    _todayNididhyasana = 0;
    _todayAcharyaStudies = 0;
    _todaySadhana = 0;
    _todayInnerGuidance = 0;
    _todayQuizCompleted = false;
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

  /// Cumulative number of distinct verses opened/completed for [scriptureId].
  int readVersesCountForScripture(String scriptureId) =>
      _allTimeReadByScripture[scriptureId]?.length ?? 0;

  /// Whether all verses of [scriptureId] have been completed cumulatively.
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

  int distinctScripturesTodayCount() {
    _ensureTodayBucket();
    return _todayReadByScripture.values.where((v) => v.isNotEmpty).length;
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

  int sadhanaTodayCount() {
    _ensureTodayBucket();
    return _todaySadhana;
  }

  int innerGuidanceTodayCount() {
    _ensureTodayBucket();
    return _todayInnerGuidance;
  }

  int reflectionsTodayCount() {
    _ensureTodayBucket();
    return _todayReflections.length;
  }

  bool get quizCompletedToday {
    _ensureTodayBucket();
    return _todayQuizCompleted;
  }

  int sanghaDiscussionsTodayCount() {
    _ensureTodayBucket();
    return _todaySanghaDiscussions;
  }

  int sanghaRepliesTodayCount() {
    _ensureTodayBucket();
    return _todaySanghaReplies;
  }

  static List<int> _shuffledIndices(int length, int cycle, int salt) {
    final indices = List<int>.generate(length, (i) => i);
    final rng = Random(cycle * 7919 + salt);
    for (var i = length - 1; i > 0; i--) {
      final j = rng.nextInt(i + 1);
      final tmp = indices[i];
      indices[i] = indices[j];
      indices[j] = tmp;
    }
    return indices;
  }

  static SankalpaChallenge _pickFromShuffledPool(
    List<SankalpaChallenge> pool,
    int dayEpoch, {
    required int salt,
    Set<String> avoidCategories = const {},
    Set<String> avoidIds = const {},
  }) {
    final n = pool.length;
    final cycle = dayEpoch ~/ n;
    final offset = dayEpoch % n;
    final order = _shuffledIndices(n, cycle, salt);

    // Search forward from the day's shuffled slot for a distinct category & non-repeat ID
    for (var step = 0; step < n; step++) {
      final candidate = pool[order[(offset + step) % n]];
      if (!avoidCategories.contains(candidate.categoryTag) &&
          !avoidIds.contains(candidate.id)) {
        return candidate;
      }
    }
    // Fallback: avoid consecutive day repeat ID
    for (var step = 0; step < n; step++) {
      final candidate = pool[order[(offset + step) % n]];
      if (!avoidIds.contains(candidate.id)) {
        return candidate;
      }
    }
    return pool[order[offset]];
  }

  /// Deterministic, randomly circulated selection of 3 challenges for a given
  /// calendar day: always 1 Easy, 1 Medium, and 1 Hard challenge with varied
  /// categories and guaranteed no back-to-back repetition across consecutive days.
  static List<SankalpaChallenge> triadForDate(DateTime date) {
    final dayEpoch = DateTime.utc(
      date.year,
      date.month,
      date.day,
    ).difference(DateTime.utc(2026, 1, 1)).inDays.abs();

    final easy = SankalpaChallenge.easyPool;
    final medium = SankalpaChallenge.mediumPool;
    final hard = SankalpaChallenge.hardPool;

    // Determine yesterday's IDs (when dayEpoch > 0) so consecutive days stay distinct
    final prevIds = <String>{};
    if (dayEpoch > 0) {
      final prev = dayEpoch - 1;
      final prevC1 = easy[_shuffledIndices(easy.length, prev ~/ easy.length, 104729)[prev % easy.length]];
      final prevC2 = medium[_shuffledIndices(medium.length, prev ~/ medium.length, 224737)[prev % medium.length]];
      final prevC3 = hard[_shuffledIndices(hard.length, prev ~/ hard.length, 350377)[prev % hard.length]];
      prevIds.addAll([prevC1.id, prevC2.id, prevC3.id]);
    }

    final c1 = _pickFromShuffledPool(
      easy,
      dayEpoch,
      salt: 104729,
      avoidIds: prevIds,
    );
    final c2 = _pickFromShuffledPool(
      medium,
      dayEpoch,
      salt: 224737,
      avoidCategories: {c1.categoryTag},
      avoidIds: prevIds,
    );
    final c3 = _pickFromShuffledPool(
      hard,
      dayEpoch,
      salt: 350377,
      avoidCategories: {c1.categoryTag, c2.categoryTag},
      avoidIds: prevIds,
    );

    return [c1, c2, c3];
  }

  /// The 3 active challenges for today (`[Easy, Medium, Hard]`).
  List<SankalpaChallenge> get todayChallenges => triadForDate(now);

  /// The 3 upcoming challenges for tomorrow (`[Easy, Medium, Hard]`).
  List<SankalpaChallenge> get tomorrowChallenges =>
      triadForDate(now.add(const Duration(days: 1)));

  /// Whether a challenge from the daily pool is active today.
  bool isPoolChallengeUnlockedToday(SankalpaChallenge challenge) {
    return todayChallenges.any((c) => c.id == challenge.id);
  }

  /// Algorithm for progressive Whole-Scripture (Pārāyaṇa) milestones.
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
      case SankalpaMetricType.distinctScripturesReadToday:
        return SankalpaRequirementStatus(
          requirement: req,
          current: distinctScripturesTodayCount(),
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
      case SankalpaMetricType.sadhanaCompleted:
        return SankalpaRequirementStatus(
          requirement: req,
          current: _todaySadhana,
          target: req.target,
        );
      case SankalpaMetricType.innerGuidanceCompleted:
        return SankalpaRequirementStatus(
          requirement: req,
          current: _todayInnerGuidance,
          target: req.target,
        );
      case SankalpaMetricType.reflectionsWritten:
        return SankalpaRequirementStatus(
          requirement: req,
          current: _todayReflections.length,
          target: req.target,
        );
      case SankalpaMetricType.dailyQuizCompleted:
        return SankalpaRequirementStatus(
          requirement: req,
          current: _todayQuizCompleted ? 1 : 0,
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

  /// Sum of the 3 individual challenge rewards (before the Triad completion bonus).
  int get todayTriadBaseReward =>
      todayChallenges.fold<int>(0, (sum, c) => sum + c.reward);

  /// Total Dipa reward for completing all 3 of today's challenges (base + bonus).
  int get todayTriadReward => todayTriadBaseReward + triadCompletionBonus;

  // ===========================================================================
  // AUTOMATIC PROGRESS RECORDING METHODS
  // ===========================================================================

  /// Records that a verse or passage was read in the Reader or Direct Reader.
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

  /// Records that a verse chant was played (Grantha Vaani or verse recitation).
  void recordAiChantPlayed() {
    _ensureTodayBucket();
    _todayAiChants++;
  }

  /// Records that a Nididhyāsana contemplation was completed using AI Acharya.
  void recordNididhyasana() {
    _ensureTodayBucket();
    _todayNididhyasana++;
  }

  /// Records that an AI Acharya study or verse commentary was completed.
  void recordAcharyaStudy() {
    _ensureTodayBucket();
    _todayAcharyaStudies++;
  }

  /// Records that a guided Daily Sādhana practice was completed today.
  void recordSadhanaCompleted() {
    _ensureTodayBucket();
    _todaySadhana++;
  }

  /// Records that an Inner-State Guidance practice or counseling turn completed today.
  void recordInnerGuidanceCompleted() {
    _ensureTodayBucket();
    _todayInnerGuidance++;
  }

  /// Records that a personal reflection note was saved on [verseId] today.
  bool recordReflectionWritten(String verseId) {
    _ensureTodayBucket();
    if (verseId.isEmpty) return false;
    return _todayReflections.add(verseId);
  }

  /// Records that today's 3-question Daily Quiz was completed.
  bool recordDailyQuizCompleted() {
    _ensureTodayBucket();
    if (_todayQuizCompleted) return false;
    _todayQuizCompleted = true;
    return true;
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
            scriptureId: 'isha',
            categoryName: cat,
          );
        }
      case SankalpaMetricType.distinctScripturesReadToday:
        for (var i = 0; i < req.target; i++) {
          recordVerseRead(
            verseId: 'multi_s_${i}_v',
            scriptureId: 'scripture_$i',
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
      case SankalpaMetricType.sadhanaCompleted:
        for (var i = 0; i < req.target; i++) {
          recordSadhanaCompleted();
        }
      case SankalpaMetricType.innerGuidanceCompleted:
        for (var i = 0; i < req.target; i++) {
          recordInnerGuidanceCompleted();
        }
      case SankalpaMetricType.reflectionsWritten:
        for (var i = 0; i < req.target; i++) {
          recordReflectionWritten('refl_v_$i');
        }
      case SankalpaMetricType.dailyQuizCompleted:
        recordDailyQuizCompleted();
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
      'todayReflections': _todayReflections.toList(),
      'todayAiChants': _todayAiChants,
      'todayNididhyasana': _todayNididhyasana,
      'todayAcharyaStudies': _todayAcharyaStudies,
      'todaySadhana': _todaySadhana,
      'todayInnerGuidance': _todayInnerGuidance,
      'todayQuizCompleted': _todayQuizCompleted,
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
    _todayReflections.clear();
    _todayAiChants = 0;
    _todayNididhyasana = 0;
    _todayAcharyaStudies = 0;
    _todaySadhana = 0;
    _todayInnerGuidance = 0;
    _todayQuizCompleted = false;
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
      _todayReflections.addAll(
        (json['todayReflections'] as List? ?? []).whereType<String>(),
      );
      _todayAiChants = (json['todayAiChants'] as num?)?.toInt() ?? 0;
      _todayNididhyasana = (json['todayNididhyasana'] as num?)?.toInt() ?? 0;
      _todayAcharyaStudies =
          (json['todayAcharyaStudies'] as num?)?.toInt() ?? 0;
      _todaySadhana = (json['todaySadhana'] as num?)?.toInt() ?? 0;
      _todayInnerGuidance = (json['todayInnerGuidance'] as num?)?.toInt() ?? 0;
      _todayQuizCompleted = json['todayQuizCompleted'] == true;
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
