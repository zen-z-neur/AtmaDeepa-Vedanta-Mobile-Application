import 'package:flutter/material.dart';

import '../app_theme.dart';

/// Authentic categories for organizing classical Vedantic principles
enum ConceptCategory {
  viveka('Discrimination', 'विवेकः', Icons.visibility_outlined),
  nyaya('Classical Metaphor', 'दृष्टान्तः', Icons.auto_stories_outlined),
  tattva('Nature of Reality', 'तत्त्वम्', Icons.flare_outlined),
  sadhana('Practice & Inquiry', 'साधना', Icons.self_improvement_outlined);

  const ConceptCategory(this.labelEn, this.labelSa, this.icon);
  final String labelEn;
  final String labelSa;
  final IconData icon;

  String labelFor(bool isEnglish) => isEnglish ? labelEn : labelSa;

  Color accentColor(BuildContext context) => AtmaColors.accent(context);
  Color tintColor(BuildContext context) => AtmaColors.tint(context);
}

/// A short, sweet Vedantic Concept adhering to standard ancient terms and concise wisdom
class VedanticConcept {
  const VedanticConcept({
    required this.id,
    required this.standardTitle,
    required this.sanskritTitle,
    required this.englishMeaning,
    required this.category,
    required this.principle,
    required this.metaphor,
    required this.selfVerification,
    required this.confusions,
    required this.relatedVerseIds,
  });

  /// Unique identifier
  final String id;

  /// Standard classical title (e.g., 'Dṛg-Dṛśya Viveka', 'Rajju-Sarpa Nyāya')
  final String standardTitle;

  /// Devanagari script title
  final String sanskritTitle;

  /// Concise English translation
  final String englishMeaning;

  /// Category
  final ConceptCategory category;

  /// Short, direct scientific principle (1-2 sentences)
  final String principle;

  /// Short classical metaphor & living example (2-3 sentences)
  final String metaphor;

  /// Immediate self-experimentation pointer on consciousness (1-2 sentences)
  final String selfVerification;

  /// Pre-engineered common seeker confusions for Acharya AI dissection
  final List<String> confusions;

  /// Scripture passages from the catalog
  final List<String> relatedVerseIds;
}

/// Central repository of standard Vedantic Concepts & Metaphors
abstract final class VedanticConceptsData {
  static const List<VedanticConcept> all = [
    // 1. Drik-Drishya Viveka
    VedanticConcept(
      id: 'drik_drishya',
      standardTitle: 'Dṛg-Dṛśya Viveka',
      sanskritTitle: 'दृग्-दृश्य विवेकः',
      englishMeaning: 'Discrimination of the Seer & the Seen',
      category: ConceptCategory.viveka,
      principle: 'The observer can never be the observed object. Whatever is perceived—sensations, thoughts, or emotions—you are the conscious witness of it, never the changing phenomenon.',
      metaphor: 'The Theatre Lamp (रङ्गदीप): A single spotlight illuminates the king, the dancers, and the empty stage alike. The light reveals movement and absence, remaining entirely untouched by the drama.',
      selfVerification: 'Notice: Can a thought perceive itself? No. You are the unchanging awareness in which thoughts arise, linger, and dissolve.',
      confusions: [
        'If I am the witness, why do I still feel emotional distress?',
        'Is the witness produced by brain chemistry or neuroscience?',
      ],
      relatedVerseIds: ['mandukya_001', 'isha_001', 'gita_2_20'],
    ),

    // 2. Rajju-Sarpa Nyaya
    VedanticConcept(
      id: 'adhyasa',
      standardTitle: 'Rajju-Sarpa Nyāya',
      sanskritTitle: 'रज्जु-सर्प न्यायः (अध्यास)',
      englishMeaning: 'The Analogy of the Rope & the Snake',
      category: ConceptCategory.nyaya,
      principle: 'An illusion requires an unchanging reality to exist upon. Superimposition (Adhyāsa) cannot stain, alter, or damage the real substrate.',
      metaphor: 'In dim twilight, a harmless rope is mistaken for a venomous snake, triggering real panic and racing heartbeat. When a lamp is held, the snake vanishes without a struggle. Ignorance is ended by light alone.',
      selfVerification: 'Recall a nightmare: terror felt completely real until you opened your eyes. The world\'s anxieties are mental projections upon pure Awareness.',
      confusions: [
        'If the world is like a rope-snake, why does pain still hurt physically?',
        'Who created this ignorance (Avidya) in the first place?',
      ],
      relatedVerseIds: ['isha_1', 'chandogya_6_8_7', 'vivekachudamani_20'],
    ),

    // 3. Mrid-Ghata Nyaya
    VedanticConcept(
      id: 'karya_karana',
      standardTitle: 'Mṛd-Ghaṭa Nyāya',
      sanskritTitle: 'मृद्-घट न्यायः (सत्कार्यवाद)',
      englishMeaning: 'The Analogy of Clay and Pots',
      category: ConceptCategory.nyaya,
      principle: 'The effect has no independent existence separate from its material cause. Forms change and serve practical utility, but substance is non-dual.',
      metaphor: 'Jars, cups, and bowls differ in shape and function, yet each is 100% clay. Break the jar, and only clay remains. So too, all names and forms (Nāma-Rūpa) in this universe exist in the one Brahman.',
      selfVerification: 'Look at any object: remove the materials, and the object vanishes. Remove conscious experiencing, and where is the universe?',
      confusions: [
        'If all is one substance, why do bad actions produce suffering?',
        'How does non-duality apply when dealing with difficult people?',
      ],
      relatedVerseIds: ['chandogya_6_8_7', 'gita_2_16'],
    ),

    // 4. Ghatakasha Nyaya
    VedanticConcept(
      id: 'ghatakasha',
      standardTitle: 'Ghaṭākāśa Nyāya',
      sanskritTitle: 'घटाकाश-महाकाश न्यायः',
      englishMeaning: 'The Space in the Jar and Universal Space',
      category: ConceptCategory.nyaya,
      principle: 'Homogeneous, continuous space cannot be partitioned by physical boundaries. Consciousness is ever-unconditioned by the body-mind vessel (Upādhi).',
      metaphor: 'Space seems enclosed inside an earthen pot. When the pot moves, space does not travel; when the pot shatters, universal space remains indivisible and unaffected.',
      selfVerification: 'Notice awareness right now: does awareness end at your skin? Awareness has no boundaries; thoughts and sensations appear inside it.',
      confusions: [
        'If consciousness is universal, why can\'t I know another\'s thoughts?',
        'What happens to "my" consciousness when the physical body dies?',
      ],
      relatedVerseIds: ['mandukya_2', 'aitareya_3_3'],
    ),

    // 5. Avastha-Traya
    VedanticConcept(
      id: 'avastha_traya',
      standardTitle: 'Avasthā-Traya Vicāra',
      sanskritTitle: 'अवस्थात्रय विचारः',
      englishMeaning: 'The Inquiry into Waking, Dream & Sleep',
      category: ConceptCategory.tattva,
      principle: 'Any state that comes and goes is temporary and cannot be your true identity. The continuous witness of all three states is your essential nature (Turīya).',
      metaphor: 'The Cinema Screen (चित्रपट): Tragedies, storms, and celebrations play upon the white screen. The cloth is neither drenched by ocean floods nor scorched by fire.',
      selfVerification: 'In deep sleep, your body, ego, and world disappear. Yet you wake up knowing you slept peacefully. That silent witness is who you are.',
      confusions: [
        'Isn\'t deep sleep just biological unconsciousness in the brain?',
        'How can waking reality be equated to a dream when it feels solid?',
      ],
      relatedVerseIds: ['mandukya_001', 'mandukya_2'],
    ),

    // 6. Surya-Bimba Nyaya
    VedanticConcept(
      id: 'pratibimba',
      standardTitle: 'Sūrya-Bimba Nyāya',
      sanskritTitle: 'सूर्य-बिम्ब न्यायः (चिदाभास)',
      englishMeaning: 'The Reflected Sun in Water Bowls',
      category: ConceptCategory.nyaya,
      principle: 'A reflection has no light of its own; it borrows brilliance from the source and takes on the turbulence of the water. The ego is reflected consciousness (Chidābhāsa).',
      metaphor: 'Ten bowls of water under the midday sun show ten shimmering suns. Agitate the water, and the reflection trembles; yet the sky sun remains calm and undivided.',
      selfVerification: 'When your mind is agitated, observe: the turbulence belongs to the reflecting intellect, while the witness within remains completely still.',
      confusions: [
        'Who is seeking liberation: the ever-free Atman or the reflected ego?',
        'How do I stop reacting emotionally to difficult situations?',
      ],
      relatedVerseIds: ['tattvabodha_001', 'vivekachudamani_20'],
    ),

    // 7. Satya & Mithya
    VedanticConcept(
      id: 'satya_mithya',
      standardTitle: 'Satya-Mithyā Viveka',
      sanskritTitle: 'सत्य-मिथ्या विवेकः',
      englishMeaning: 'The Real and the Dependent Appearance',
      category: ConceptCategory.viveka,
      principle: 'Satya is that which exists unconditionally in past, present, and future. Mithyā is that which has no independent existence of its own (like waves depending on water).',
      metaphor: 'Waves and the Ocean (तरङ्ग-जल): A wave cannot exist for a second without water. You cannot take the wave home and leave the water behind. All forms are waves of Consciousness.',
      selfVerification: 'Can a thought exist without your consciousness? Everything perceived depends on awareness; awareness depends on nothing.',
      confusions: [
        'If the world is Mithyā, should I discard duties and family life?',
        'Does Mithyā mean the world is a complete hallucination?',
      ],
      relatedVerseIds: ['gita_2_16', 'isha_1'],
    ),

    // 8. Pancha-Kosha Viveka
    VedanticConcept(
      id: 'pancha_koshas',
      standardTitle: 'Pañca-Kośa Viveka',
      sanskritTitle: 'पञ्चकोश विवेकः',
      englishMeaning: 'Discrimination of the Five Sheaths',
      category: ConceptCategory.viveka,
      principle: 'Any layer that can be observed and examined is an outer covering, not the inner core of awareness. The physical, vital, mental, intellectual, and bliss layers are instruments.',
      metaphor: 'The Sword and the Scabbard (खड्ग-कोश): An ornate sword is kept inside five nested coverings of leather, silk, and silver. The shining blade cuts independently of all sheaths.',
      selfVerification: 'Your physical cells, feelings, and beliefs have renewed completely since childhood. Yet the sense of "I" witnessing them has never changed.',
      confusions: [
        'Why is the bliss sheath (Anandamaya) still an obstacle and not the final Self?',
        'How do I care for the body without being overly body-identified?',
      ],
      relatedVerseIds: ['taittiriya_001', 'tattvabodha_001'],
    ),

    // 9. Karma & Ishvara
    VedanticConcept(
      id: 'karma_ishvara',
      standardTitle: 'Karma & Īśvara Nyāya',
      sanskritTitle: 'कर्म एवं ईश्वर-व्यवस्था',
      englishMeaning: 'Cosmic Order & the Law of Action',
      category: ConceptCategory.sadhana,
      principle: 'Every intentional action produces an inevitable imprint (Saṃskāra) and fruit (Phala) orchestrated by the universal cosmic intelligence (Īśvara).',
      metaphor: 'The Seed and Soil (बीज-अङ्कुर): Drop a mango seed in fertile soil, and nature infallible delivers a mango tree. The cosmic order operates without bias or anger.',
      selfVerification: 'Notice the internal state immediately following a deceitful act versus a selfless act of kindness: peace and constriction are felt instantly in consciousness.',
      confusions: [
        'Why do good people face tragedies while dishonest people prosper?',
        'If everything is governed by cosmic law, do I have free will?',
      ],
      relatedVerseIds: ['gita_2_47', 'gita_18_66'],
    ),

    // 10. Arundhati-Darshana Nyaya
    VedanticConcept(
      id: 'arundhati',
      standardTitle: 'Arundhatī-Darśana Nyāya',
      sanskritTitle: 'अरुन्धती-दर्शन न्यायः',
      englishMeaning: 'The Method of Progressive Pointing',
      category: ConceptCategory.nyaya,
      principle: 'The mind cannot directly grasp the most subtle formlessness at once; it uses gross visible pointers first to progressively unveil the subtlest truth.',
      metaphor: 'To show a student the faint star Arundhatī, the teacher first points to a large tree branch, then a bright nearby star, before guiding the eye to the subtle star beside it.',
      selfVerification: 'To quiet the mind, first observe gross breath sensations; then subtle thoughts; then rest in the spacious stillness between thoughts.',
      confusions: [
        'Can I jump directly to Self-inquiry without ethical preparation?',
        'When is a seeker ready to discard rituals and abide in silence?',
      ],
      relatedVerseIds: ['katha_001', 'gita_2_47'],
    ),
  ];

  /// Find concept by id, falling back to first concept if not found
  static VedanticConcept? findById(String id) {
    for (final c in all) {
      if (c.id == id) return c;
    }
    // Aliases
    if (id == 'brahman') return findById('karya_karana') ?? all.first;
    if (id == 'atman') return findById('drik_drishya') ?? all.first;
    if (id == 'maya') return findById('adhyasa') ?? all[1];
    if (id == 'moksha') return findById('satya_mithya') ?? all[2];
    return null;
  }

  /// 5 featured concepts for the home page slider
  static List<VedanticConcept> get featuredFive => [
    all[0], // Dṛg-Dṛśya Viveka
    all[1], // Rajju-Sarpa Nyāya
    all[2], // Mṛd-Ghaṭa Nyāya
    all[3], // Ghaṭākāśa Nyāya
    all[4], // Avasthā-Traya
  ];
}
