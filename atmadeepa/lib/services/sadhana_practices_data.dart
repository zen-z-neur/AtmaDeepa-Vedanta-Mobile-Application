import 'dart:math';

import 'package:flutter/material.dart';

import '../app_localizations.dart';
import '../content_catalog.dart' show matchesSearchQuery;
import 'nepali_date_service.dart';

part 'sadhana_everyday_practices.dart';

/// Authentic traditions / modalities of Advaita Vedānta Sādhana.
enum SadhanaCategory {
  vichara(
    id: 'vichara',
    labelEn: 'Self-Inquiry',
    labelHi: 'आत्म-विचार',
    labelNe: 'आत्म-विचार',
    subtitleEn: 'Ātma-Vicāra & Witnessing',
    subtitleHi: 'साक्षी भाव एवं आत्म-अन्वेषण',
    subtitleNe: 'साक्षी भाव र आत्म-अन्वेषण',
    icon: Icons.visibility_outlined,
  ),
  dhyana(
    id: 'dhyana',
    labelEn: 'Stillness & Dhyāna',
    labelHi: 'निदिध्यासन एवं ध्यान',
    labelNe: 'निदिध्यासन र ध्यान',
    subtitleEn: 'Nididhyāsana & Inward Rest',
    subtitleHi: 'अन्तःस्थ स्थिरता एवं ध्यान',
    subtitleNe: 'अन्तःस्थ स्थिरता र ध्यान',
    icon: Icons.self_improvement_rounded,
  ),
  mahavakya(
    id: 'mahavakya',
    labelEn: 'Mahāvākya Manana',
    labelHi: 'महावाक्य मनन',
    labelNe: 'महावाक्य मनन',
    subtitleEn: 'Upaniṣadic Great Sayings',
    subtitleHi: 'उपनिषद् महावाक्य चिन्तन',
    subtitleNe: 'उपनिषद् महावाक्य चिन्तन',
    icon: Icons.auto_awesome_outlined,
  ),
  karma(
    id: 'karma',
    labelEn: 'Living Karma-Yoga',
    labelHi: 'दैनिक कर्मयोग',
    labelNe: 'दैनिक कर्मयोग',
    subtitleEn: 'Inquiry in Action & Equanimity',
    subtitleHi: 'कर्म में समत्व और अर्पण',
    subtitleNe: 'कर्ममा समत्व र अर्पण',
    icon: Icons.volunteer_activism_outlined,
  ),
  viveka(
    id: 'viveka',
    labelEn: 'Viveka & Detachment',
    labelHi: 'विवेक एवं वैराग्य',
    labelNe: 'विवेक र वैराग्य',
    subtitleEn: 'Discerning the Real from the Passing',
    subtitleHi: 'नित्य-अनित्य विवेक',
    subtitleNe: 'नित्य-अनित्य विवेक',
    icon: Icons.flare_outlined,
  );

  const SadhanaCategory({
    required this.id,
    required this.labelEn,
    required this.labelHi,
    required this.labelNe,
    required this.subtitleEn,
    required this.subtitleHi,
    required this.subtitleNe,
    required this.icon,
  });

  final String id;
  final String labelEn;
  final String labelHi;
  final String labelNe;
  final String subtitleEn;
  final String subtitleHi;
  final String subtitleNe;
  final IconData icon;

  String labelFor(AppLanguage language) => switch (language) {
    AppLanguage.english => labelEn,
    AppLanguage.hindi => labelHi,
    AppLanguage.nepali => labelNe,
  };

  String subtitleFor(AppLanguage language) => switch (language) {
    AppLanguage.english => subtitleEn,
    AppLanguage.hindi => subtitleHi,
    AppLanguage.nepali => subtitleNe,
  };
}

/// One guided stage within a repeatable Vedānta contemplation practice.
class SadhanaStep {
  const SadhanaStep({
    required this.titleEn,
    required this.titleHi,
    required this.titleNe,
    required this.instructionEn,
    required this.instructionHi,
    required this.instructionNe,
    required this.inquiryEn,
    required this.inquiryHi,
    required this.inquiryNe,
    required this.icon,
  });

  final String titleEn;
  final String titleHi;
  final String titleNe;
  final String instructionEn;
  final String instructionHi;
  final String instructionNe;
  final String inquiryEn;
  final String inquiryHi;
  final String inquiryNe;
  final IconData icon;

  String titleFor(AppLanguage language) => switch (language) {
    AppLanguage.english => titleEn,
    AppLanguage.hindi => titleHi,
    AppLanguage.nepali => titleNe,
  };

  String instructionFor(AppLanguage language) => switch (language) {
    AppLanguage.english => instructionEn,
    AppLanguage.hindi => instructionHi,
    AppLanguage.nepali => instructionNe,
  };

  String inquiryFor(AppLanguage language) => switch (language) {
    AppLanguage.english => inquiryEn,
    AppLanguage.hindi => inquiryHi,
    AppLanguage.nepali => inquiryNe,
  };
}

/// A genuine, repeatable guided Vedānta practice anchored in canonical scripture.
class SadhanaPractice {
  const SadhanaPractice({
    required this.id,
    required this.category,
    required this.icon,
    required this.durationMinutes,
    required this.sourceVerseId,
    required this.sourceRefEn,
    required this.sourceRefHi,
    required this.sourceRefNe,
    required this.titleEn,
    required this.titleHi,
    required this.titleNe,
    required this.traditionTagEn,
    required this.traditionTagHi,
    required this.traditionTagNe,
    required this.subtitleEn,
    required this.subtitleHi,
    required this.subtitleNe,
    required this.essenceEn,
    required this.essenceHi,
    required this.essenceNe,
    required this.sourceInsightEn,
    required this.sourceInsightHi,
    required this.sourceInsightNe,
    required this.inquiryQuestionEn,
    required this.inquiryQuestionHi,
    required this.inquiryQuestionNe,
    required this.experiencePromptEn,
    required this.experiencePromptHi,
    required this.experiencePromptNe,
    required this.steps,
  });

  final String id;
  final SadhanaCategory category;
  final IconData icon;
  final int durationMinutes;
  final String sourceVerseId;

  final String sourceRefEn;
  final String sourceRefHi;
  final String sourceRefNe;

  final String titleEn;
  final String titleHi;
  final String titleNe;

  final String traditionTagEn;
  final String traditionTagHi;
  final String traditionTagNe;

  final String subtitleEn;
  final String subtitleHi;
  final String subtitleNe;

  final String essenceEn;
  final String essenceHi;
  final String essenceNe;

  final String sourceInsightEn;
  final String sourceInsightHi;
  final String sourceInsightNe;

  final String inquiryQuestionEn;
  final String inquiryQuestionHi;
  final String inquiryQuestionNe;

  final String experiencePromptEn;
  final String experiencePromptHi;
  final String experiencePromptNe;

  final List<SadhanaStep> steps;

  String titleFor(AppLanguage language) => switch (language) {
    AppLanguage.english => titleEn,
    AppLanguage.hindi => titleHi,
    AppLanguage.nepali => titleNe,
  };

  String traditionTagFor(AppLanguage language) => switch (language) {
    AppLanguage.english => traditionTagEn,
    AppLanguage.hindi => traditionTagHi,
    AppLanguage.nepali => traditionTagNe,
  };

  String subtitleFor(AppLanguage language) => switch (language) {
    AppLanguage.english => subtitleEn,
    AppLanguage.hindi => subtitleHi,
    AppLanguage.nepali => subtitleNe,
  };

  String essenceFor(AppLanguage language) => switch (language) {
    AppLanguage.english => essenceEn,
    AppLanguage.hindi => essenceHi,
    AppLanguage.nepali => essenceNe,
  };

  String sourceRefFor(AppLanguage language) => switch (language) {
    AppLanguage.english => sourceRefEn,
    AppLanguage.hindi => NepaliDateService.toDevanagariDigits(sourceRefHi),
    AppLanguage.nepali => NepaliDateService.toDevanagariDigits(sourceRefNe),
  };

  String sourceInsightFor(AppLanguage language) => switch (language) {
    AppLanguage.english => sourceInsightEn,
    AppLanguage.hindi => sourceInsightHi,
    AppLanguage.nepali => sourceInsightNe,
  };

  String inquiryQuestionFor(AppLanguage language) => switch (language) {
    AppLanguage.english => inquiryQuestionEn,
    AppLanguage.hindi => inquiryQuestionHi,
    AppLanguage.nepali => inquiryQuestionNe,
  };

  String experiencePromptFor(AppLanguage language) => switch (language) {
    AppLanguage.english => experiencePromptEn,
    AppLanguage.hindi => experiencePromptHi,
    AppLanguage.nepali => experiencePromptNe,
  };

  bool matchesSearch(String query) => matchesSearchQuery(query, [
    titleEn,
    titleHi,
    titleNe,
    traditionTagEn,
    traditionTagHi,
    traditionTagNe,
    subtitleEn,
    subtitleHi,
    subtitleNe,
    sourceRefEn,
    sourceRefHi,
    sourceRefNe,
    category.labelEn,
    category.labelHi,
    category.labelNe,
  ]);
}

/// Classical and everyday Vedānta contemplations anchored in the scripture catalog.
abstract final class SadhanaPracticesData {
  static final Random _random = Random();

  static SadhanaPractice? findById(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final p in all) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Deterministic daily practice that cycles randomly through the entire pool
  /// without repeating consecutively across a cycle.
  static SadhanaPractice dailyPracticeFor([DateTime? date]) {
    final now = date ?? DateTime.now();
    final day = DateTime.utc(now.year, now.month, now.day);
    final anchor = DateTime.utc(2026, 1, 1);
    final daysSince = day.difference(anchor).inDays;
    final n = all.length;
    final cycle = daysSince >= 0 ? daysSince ~/ n : ((daysSince + 1) ~/ n) - 1;
    final offset = ((daysSince % n) + n) % n;

    final indices = List<int>.generate(n, (i) => i);
    final seeded = Random(cycle * 7919 + 104729);
    for (var i = n - 1; i > 0; i--) {
      final j = seeded.nextInt(i + 1);
      final tmp = indices[i];
      indices[i] = indices[j];
      indices[j] = tmp;
    }
    return all[indices[offset]];
  }

  /// Random practice from the pool, excluding [excludeId] when possible.
  static SadhanaPractice randomPractice({String? excludeId}) {
    final candidates = excludeId == null
        ? all
        : all.where((p) => p.id != excludeId).toList(growable: false);
    if (candidates.isEmpty) return all.first;
    return candidates[_random.nextInt(candidates.length)];
  }

  static const List<SadhanaPractice> all = [
    // =========================================================================
    // CATEGORY 1: ĀTMA-VICĀRA · SELF-INQUIRY
    // =========================================================================
    SadhanaPractice(
      id: 'drik_drishya',
      category: SadhanaCategory.vichara,
      icon: Icons.visibility_outlined,
      durationMinutes: 5,
      sourceVerseId: 'drik_drishya_1_1',
      sourceRefEn: 'Dṛg-Dṛśya-Viveka 1.1',
      sourceRefHi: 'दृग्-दृश्य विवेक १.१',
      sourceRefNe: 'दृग्-दृश्य विवेक १.१',
      titleEn: 'Seer & Seen Discrimination',
      titleHi: 'दृग्-दृश्य विवेक अभ्यास',
      titleNe: 'दृग्-दृश्य विवेक अभ्यास',
      traditionTagEn: 'Dṛg-Dṛśya-Viveka · Witness Inquiry',
      traditionTagHi: 'दृग्-दृश्य विवेक · साक्षी विचार',
      traditionTagNe: 'दृग्-दृश्य विवेक · साक्षी विचार',
      subtitleEn: 'Step back from form, sensation, and thought into the unchanging Seer.',
      subtitleHi: 'रूप, संवेदना और विचार से पृथक् अचल द्रष्टा का साक्षात् बोध।',
      subtitleNe: 'रूप, संवेदना र विचारबाट पृथक् अचल द्रष्टाको प्रत्यक्ष बोध।',
      essenceEn: 'Whatever is observed cannot be the observer. Stepping back from world to sense, from sense to mind, and from mind to Awareness reveals the changeless Witness.',
      essenceHi: 'जो देखा जाता है वह द्रष्टा नहीं हो सकता। बाह्य रूप से इन्द्रिय, इन्द्रिय से मन और मन से शुद्ध चेतना की ओर लौटने पर अचल साक्षी प्रकट होता है।',
      essenceNe: 'जे देखिन्छ त्यो द्रष्टा हुन सक्दैन। बाह्य रूपबाट इन्द्रिय, इन्द्रियबाट मन र मनबाट शुद्ध चेतनातर्फ फर्कँदा अचल साक्षी प्रकट हुन्छ।',
      sourceInsightEn: 'Form is seen and the eye is its seer; the eye is seen by the mind, and the mind’s movements are seen by the immutable Witness alone.',
      sourceInsightHi: 'रूप दृश्य है और नेत्र द्रष्टा; नेत्र मन का दृश्य है, और मन की वृत्तियों का एकमात्र द्रष्टा नित्य साक्षी आत्मा है।',
      sourceInsightNe: 'रूप दृश्य हो र आँखा द्रष्टा; आँखा मनको दृश्य हो, र मनका वृत्तिहरूको एकमात्र द्रष्टा नित्य साक्षी आत्मा हो।',
      inquiryQuestionEn:
          'Right now, what quietly knows even this passing thought?',
      inquiryQuestionHi:
          'इसी क्षण, इस आते-जाते विचार को भी मौन रूप से कौन जान रहा है?',
      inquiryQuestionNe:
          'यसै क्षण, यो आउने-जाने विचारलाई पनि मौन रूपमा कसले जानिरहेको छ?',
      experiencePromptEn: 'What shifted when you separated the thought from the one noticing it?',
      experiencePromptHi:
          'विचार और उसके साक्षी में भेद देखने पर भीतर क्या अनुभव हुआ?',
      experiencePromptNe:
          'विचार र त्यसको साक्षीबीच भेद देख्दा भित्र के अनुभूति भयो?',
      steps: [
        SadhanaStep(
          titleEn: 'Outer Form',
          titleHi: 'बाह्य रूप',
          titleNe: 'बाह्य रूप',
          instructionEn: 'Rest your gaze on one object or sound. See clearly: it is known.',
          instructionHi:
              'किसी एक रूप या ध्वनि को शांत भाव से देखें—वह ज्ञात दृश्य है।',
          instructionNe: 'कुनै एक रूप वा ध्वनिलाई शान्त भई हेर्नुहोस्—त्यो जानिएको दृश्य हो।',
          inquiryEn: 'Can what is perceived ever be the perceiver?',
          inquiryHi: 'जो दिखाई देता है, क्या वह देखने वाला हो सकता है?',
          inquiryNe: 'जे देखिन्छ, के त्यो देख्ने द्रष्टा हुन सक्छ?',
          icon: Icons.remove_red_eye_outlined,
        ),
        SadhanaStep(
          titleEn: 'Sensing Body',
          titleHi: 'देह-संवेदना',
          titleNe: 'देह-संवेदना',
          instructionEn: 'Close your eyes. Feel breath and warmth arising within open awareness.',
          instructionHi:
              'आँखें मूँद लें। श्वास और स्पर्श को खुली चेतना में उठते देखें।',
          instructionNe: 'आँखा चिम्लनुहोस्। श्वास र स्पर्शलाई खुला चेतनामा उठेको हेर्नुहोस्।',
          inquiryEn: 'If tension or ease is felt, am I that sensation?',
          inquiryHi: 'यदि थकान या सहजता ज्ञात है, तो क्या मैं वह संवेदना हूँ?',
          inquiryNe: 'यदि थकान वा सहजता जानिन्छ भने, के म त्यो संवेदना हुँ?',
          icon: Icons.accessibility_new_rounded,
        ),
        SadhanaStep(
          titleEn: 'Passing Mind',
          titleHi: 'मनोवृत्ति दर्शन',
          titleNe: 'मनोवृत्ति दर्शन',
          instructionEn: 'Watch the next thought cross stillness like a bird across open sky.',
          instructionHi:
              'अगले विचार को खुले आकाश में उड़ते पक्षी की तरह गुजरने दें।',
          instructionNe:
              'अर्को विचारलाई खुला आकाशमा उड्ने चरा झैँ बग्न दिनुहोस्।',
          inquiryEn: 'Does the sky move when clouds drift through it?',
          inquiryHi: 'बादलों के बहने से क्या आकाश कभी हिलता है?',
          inquiryNe: 'बादल बग्दा के आकाश कहिल्यै हल्लिन्छ र?',
          icon: Icons.air_rounded,
        ),
        SadhanaStep(
          titleEn: 'Unseen Seer',
          titleHi: 'अदृश्य साक्षी',
          titleNe: 'अदृश्य साक्षी',
          instructionEn: 'Stop seeking an image of the Witness. Rest as effortless knowing itself.',
          instructionHi:
              'साक्षी की कोई छवि न बनाएँ। सहज भान-मात्र में विश्राम करें।',
          instructionNe: 'साक्षीको कुनै आकृति नबनाउनुहोस्। सहज बोध-मात्रमा विश्राम गर्नुहोस्।',
          inquiryEn: 'Can the Seer ever become an object to itself?',
          inquiryHi: 'क्या द्रष्टा कभी स्वयं दृश्य वस्तु बन सकता है?',
          inquiryNe: 'के द्रष्टा कहिल्यै आफैँ दृश्य वस्तु बन्न सक्छ?',
          icon: Icons.flare_outlined,
        ),
      ],
    ),
    SadhanaPractice(
      id: 'kena_source',
      category: SadhanaCategory.vichara,
      icon: Icons.hearing_outlined,
      durationMinutes: 5,
      sourceVerseId: 'kena_1_1',
      sourceRefEn: 'Kena Upaniṣad 1.1–2',
      sourceRefHi: 'केनोपनिषद् १.१–२',
      sourceRefNe: 'केनोपनिषद् १.१–२',
      titleEn: 'By Whom Impelled?',
      titleHi: 'केनोपनिषद् स्रोत-अन्वेषण',
      titleNe: 'केनोपनिषद् स्रोत-अन्वेषण',
      traditionTagEn: 'Kena Upaniṣad · Source Inquiry',
      traditionTagHi: 'केनोपनिषद् · मूल चेतना विचार',
      traditionTagNe: 'केनोपनिषद् · मूल चेतना विचार',
      subtitleEn:
          'Turn attention toward the Ear of the ear and the Mind of the mind.',
      subtitleHi: 'इन्द्रियों और मन को प्रकाशित करने वाली मूल चैतन्य-शक्ति की ओर लौटें।',
      subtitleNe:
          'इन्द्रिय र मनलाई प्रकाशित गर्ने मूल चैतन्य-शक्तितर्फ फर्कनुहोस्।',
      essenceEn: 'Kena Upaniṣad asks the primal question: impelled by Whom do mind, breath, and senses function? Tracing perception back to its source awakens effortless stillness.',
      essenceHi: 'केनोपनिषद् मूल प्रश्न उठाता है: किसकी सत्ता से मन सोचता और प्राण चलता है? दृश्य से उस प्रेरक स्रोत की ओर मुड़ना ही जीवनमुक्त बोध है।',
      essenceNe: 'केनोपनिषद्ले मूल प्रश्न उठाउँछ: कसको सत्ताले मन सोच्छ र प्राण चल्छ? दृश्यबाट त्यस प्रेरक स्रोततर्फ फर्कनु नै जीवन्त बोध हो।',
      sourceInsightEn: 'It is the Ear of the ear, the Mind of the mind, the Speech of speech, and the Life of life.',
      sourceInsightHi: 'वह श्रोत्र का भी श्रोत्र, मन का भी मन, वाणी की वाणी और प्राण का भी प्राण है।',
      sourceInsightNe: 'त्यो कानको पनि कान, मनको पनि मन, वाणीको वाणी र प्राणको पनि प्राण हो।',
      inquiryQuestionEn:
          'What silent intelligence is already awake behind this listening?',
      inquiryQuestionHi:
          'इस सुनने और सोचने के पीछे कौन-सी मौन चेतना पहले से जागृत है?',
      inquiryQuestionNe:
          'यो सुन्ने र सोच्ने पछाडि कुन मौन चेतना पहिलेदेखि जागृत छ?',
      experiencePromptEn: 'What did you sense when tracing sound or thought back to its source?',
      experiencePromptHi:
          'ध्वनि या विचार को उसके मूल स्रोत तक देखने पर क्या बोध हुआ?',
      experiencePromptNe:
          'ध्वनि वा विचारलाई मूल स्रोतसम्म हेर्दा के अनुभव भयो?',
      steps: [
        SadhanaStep(
          titleEn: 'Hearing Behind Sound',
          titleHi: 'ध्वनि के पीछे श्रवण',
          titleNe: 'ध्वनि पछाडिको श्रवण',
          instructionEn: 'Receive the faintest sound around you. Attend to the capacity to hear.',
          instructionHi: 'सूक्ष्म ध्वनि सुनें। शब्द पर नहीं, सुनने की चेतन क्षमता पर ध्यान दें।',
          instructionNe: 'सूक्ष्म ध्वनि सुन्नुहोस्। आवाजमा होइन, सुन्ने चेतन क्षमतामा ध्यान दिनुहोस्।',
          inquiryEn: 'What illuminates the ear when it listens?',
          inquiryHi: 'कान के सुनने को भीतर कौन प्रकाशित करता है?',
          inquiryNe: 'कानको सुनाइलाई भित्र कसले प्रकाशित गर्छ?',
          icon: Icons.hearing_outlined,
        ),
        SadhanaStep(
          titleEn: 'Light Behind Thought',
          titleHi: 'विचार का प्रकाशक',
          titleNe: 'विचारको प्रकाशक',
          instructionEn: 'Wait softly for the next thought. Notice the light in which it appears.',
          instructionHi: 'अगले विचार की प्रतीक्षा करें। उस प्रकाश को देखें जिसमें वह उठता है।',
          instructionNe: 'अर्को विचारलाई पर्खनुहोस्। त्यो उज्यालो हेर्नुहोस् जसमा विचार उठ्छ।',
          inquiryEn: 'Can a thought know itself without Awareness?',
          inquiryHi: 'क्या चेतना के बिना कोई विचार स्वयं को जान सकता है?',
          inquiryNe: 'के चेतनाबिना कुनै विचारले आफैँलाई जान्न सक्छ?',
          icon: Icons.psychology_outlined,
        ),
        SadhanaStep(
          titleEn: 'Life of Breath',
          titleHi: 'प्राणों का प्राण',
          titleNe: 'प्राणको प्राण',
          instructionEn: 'Let breath move on its own. Feel the quiet presence sustaining life.',
          instructionHi: 'श्वास को स्वतः चलने दें। जीवन को धारण करने वाली उपस्थिति अनुभव करें।',
          instructionNe: 'श्वासलाई स्वतः चल्न दिनुहोस्। जीवन थाम्ने शान्त उपस्थिति महसुस गर्नुहोस्।',
          inquiryEn: 'What sustains breath when personal effort ceases?',
          inquiryHi: 'प्रयत्न रुक जाने पर भी प्राण को कौन थामे रखता है?',
          inquiryNe: 'प्रयत्न रोकिँदा पनि प्राणलाई कसले थामिरहन्छ?',
          icon: Icons.spa_outlined,
        ),
        SadhanaStep(
          titleEn: 'That Which Knows',
          titleHi: 'अविषय चैतन्य',
          titleNe: 'अविषय चैतन्य',
          instructionEn: 'Release mental grasping. Abide as That by which the mind itself is known.',
          instructionHi:
              'पकड़ छोड़ दें। उसी में ठहरें जिसके द्वारा मन भी जाना जाता है।',
          instructionNe:
              'पकड छोड्नुहोस्। त्यसैमा अडिनुहोस् जसद्वारा मन पनि जानिन्छ।',
          inquiryEn: 'Can you ever step away from what looks through you?',
          inquiryHi: 'जो भीतर से देख रहा है, क्या उससे दूर जाना सम्भव है?',
          inquiryNe: 'जो भित्रबाट हेरिरहेको छ, के त्यसबाट टाढा जान सकिन्छ?',
          icon: Icons.wb_twilight_rounded,
        ),
      ],
    ),
    SadhanaPractice(
      id: 'ko_ham',
      category: SadhanaCategory.vichara,
      icon: Icons.person_search_outlined,
      durationMinutes: 7,
      sourceVerseId: 'aparokshanubhuti_1_12',
      sourceRefEn: 'Aparokṣānubhūti 1.12',
      sourceRefHi: 'अपरोक्षानुभूति १.१२',
      sourceRefNe: 'अपरोक्षानुभूति १.१२',
      titleEn: 'The Root Inquiry: "Who Am I?"',
      titleHi: 'कोऽहम् · आत्म-विचार',
      titleNe: 'कोऽहम् · आत्म-विचार',
      traditionTagEn: 'Aparokṣānubhūti · Ko’ham Vicāra',
      traditionTagHi: 'अपरोक्षानुभूति · कोऽहम् विचार',
      traditionTagNe: 'अपरोक्षानुभूति · कोऽहम् विचार',
      subtitleEn: 'Trace the sense of "I" past roles, memories, and labels to its silent root.',
      subtitleHi:
          'नाम, भूमिका और स्मृतियों से परे "मैं" के शांत मूल स्रोत का अन्वेषण।',
      subtitleNe: 'नाम, भूमिका र स्मृतिभन्दा पर "म" को शान्त मूल स्रोतको खोजी।',
      essenceEn: 'Ādi Śaṅkarācārya calls direct self-questioning—Ko’ham, "Who am I?"—the heart of Vicāra. Turning every stray thought back to its knower dissolves mental noise at its root.',
      essenceHi: 'आदि शङ्कराचार्य "कोऽहम्—मैं कौन हूँ?" की प्रत्यक्ष खोज को ही विचार कहते हैं। हर विचार को उसके ज्ञाता की ओर मोड़ने से भ्रम मूल से शांत होता है।',
      essenceNe: 'आदि शङ्कराचार्य "कोऽहम्—म को हुँ?" को प्रत्यक्ष खोजीलाई नै विचार भन्नुहुन्छ। हरेक विचारलाई ज्ञातातर्फ फर्काउँदा भ्रम जराबाटै शान्त हुन्छ।',
      sourceInsightEn: '"Who am I? How did this world arise? Who is its maker?"—this inward turning is true Vicāra.',
      sourceInsightHi: '"मैं कौन हूँ? यह जगत कैसे भासित हुआ?"—इसी अन्तःखोज को विचार कहते हैं।',
      sourceInsightNe: '"म को हुँ? यो जगत कसरी भासित भयो?"—यही अन्तर्मुखी खोजलाई विचार भनिन्छ।',
      inquiryQuestionEn:
          'Before any name, story, or role is added, what is bare "I am"?',
      inquiryQuestionHi:
          'किसी नाम, कथा या भूमिका से पूर्व शुद्ध "मैं हूँ" क्या है?',
      inquiryQuestionNe:
          'कुनै नाम, कथा वा भूमिका जोड्नुअघि शुद्ध "म छु" के हो?',
      experiencePromptEn: 'What happened to inner chatter when you asked "To whom does this arise?"',
      experiencePromptHi:
          '"यह विचार किसे उठा?" पूछने पर मन की हलचल में क्या बदला?',
      experiencePromptNe:
          '"यो विचार कसलाई उठ्यो?" सोध्दा मनको चञ्चलतामा के बदलियो?',
      steps: [
        SadhanaStep(
          titleEn: 'Lay Down Roles',
          titleHi: 'उपाधियाँ बिसाएँ',
          titleNe: 'उपाधि बिसाउनुहोस्',
          instructionEn: 'Set aside name, work, history, and worry like a coat left at the door.',
          instructionHi: 'नाम, पद, अतीत और चिंताओं को द्वार पर रखे वस्त्र की तरह छोड़ दें।',
          instructionNe:
              'नाम, पद, विगत र चिन्तालाई ढोकामा फुकालेको कोट झैँ बिसाउनुहोस्।',
          inquiryEn: 'Without my biography, do I stop existing right now?',
          inquiryHi: 'जीवन-कथा हटा देने पर क्या मेरा होना मिट जाता है?',
          inquiryNe: 'जीवन-कथा नजोड्दा के मेरो अस्तित्व मेटिन्छ र?',
          icon: Icons.layers_clear_outlined,
        ),
        SadhanaStep(
          titleEn: 'Ask "To Whom?"',
          titleHi: '"यह किसे उठा?"',
          titleNe: '"यो कसलाई उठ्यो?"',
          instructionEn: 'When a thought stirs, ask gently: "To whom?" Then turn to "Who am I?"',
          instructionHi:
              'कोई विचार उठे तो पूछें: "किसे?" और तुरंत मुड़ें: "मैं कौन हूँ?"',
          instructionNe: 'विचार उठ्दा सोध्नुहोस्: "कसलाई?" अनि तुरुन्त फर्कनुहोस्: "म को हुँ?"',
          inquiryEn: 'To whom is this very moment appearing?',
          inquiryHi: 'यह वर्तमान क्षण अभी किसे भासित हो रहा है?',
          inquiryNe: 'यो वर्तमान क्षण अहिले कसलाई भासित भइरहेको छ?',
          icon: Icons.question_answer_outlined,
        ),
        SadhanaStep(
          titleEn: 'Bare "I Am"',
          titleHi: 'शुद्ध अस्मिता',
          titleNe: 'शुद्ध अस्तित्व',
          instructionEn: 'Drop verbal answers. Feel the quiet, undeniable fact of conscious presence.',
          instructionHi: 'शब्दों के उत्तर छोड़ें। केवल शांत चैतन्य उपस्थिति का अनुभव करें।',
          instructionNe: 'शब्दका उत्तर छोड्नुहोस्। केवल शान्त चैतन्य उपस्थिति अनुभव गर्नुहोस्।',
          inquiryEn: 'Does "I am" require any thought to prove itself?',
          inquiryHi: 'क्या "मैं हूँ" को किसी विचार के प्रमाण की आवश्यकता है?',
          inquiryNe: 'के "म छु" लाई कुनै विचारको प्रमाण चाहिन्छ र?',
          icon: Icons.brightness_5_outlined,
        ),
        SadhanaStep(
          titleEn: 'Source Stillness',
          titleHi: 'मूल मौन में विश्राम',
          titleNe: 'मूल मौनमा विश्राम',
          instructionEn: 'Stay at the source of "I". Let the inner narrator fall naturally silent.',
          instructionHi:
              '"मैं" के मूल पर टिकें। भीतर की कहानी को स्वतः शांत होने दें।',
          instructionNe: '"म" को मूलमा टिकिरहनुहोस्। भित्री कथालाई स्वतः शान्त हुन दिनुहोस्।',
          inquiryEn: 'What shines when the story-teller pauses?',
          inquiryHi: 'कहानी रुकने पर भीतर क्या स्वयं प्रकाशित रहता है?',
          inquiryNe: 'कथा रोकिँदा भित्र के स्वयं प्रकाशित रहन्छ?',
          icon: Icons.self_improvement_rounded,
        ),
      ],
    ),
    SadhanaPractice(
      id: 'avastha_traya',
      category: SadhanaCategory.vichara,
      icon: Icons.nights_stay_outlined,
      durationMinutes: 7,
      sourceVerseId: 'mandukya_7',
      sourceRefEn: 'Māṇḍūkya Upaniṣad 7',
      sourceRefHi: 'माण्डूक्योपनिषद् ७',
      sourceRefNe: 'माण्डूक्योपनिषद् ७',
      titleEn: 'Witness of the Three States',
      titleHi: 'अवस्था-त्रय साक्षी विचार',
      titleNe: 'अवस्था-त्रय साक्षी विचार',
      traditionTagEn: 'Māṇḍūkya · Avasthā-Traya Viveka',
      traditionTagHi: 'माण्डूक्य · जाग्रत-स्वप्न-सुषुप्ति विवेक',
      traditionTagNe: 'माण्डूक्य · जाग्रत-स्वप्न-सुषुप्ति विवेक',
      subtitleEn: 'Recognize waking, dream, and deep sleep as three scenes within Turīya.',
      subtitleHi: 'जाग्रत, स्वप्न और सुषुप्ति के पार अखंड तुरीय साक्षी का बोध।',
      subtitleNe: 'जाग्रत, स्वप्न र सुषुप्तिका पार अखण्ड तुरीय साक्षीको बोध।',
      essenceEn: 'Waking, dream, and deep sleep alternate every day, yet one unbroken Awareness knows all three. Māṇḍūkya names this timeless background Turīya—your true Self.',
      essenceHi: 'जाग्रत, स्वप्न और सुषुप्ति प्रतिदिन बदलते हैं, पर एक अखंड चेतना तीनों को जानती है। माण्डूक्य इसी नित्य आधार को तुरीय आत्मा कहता है।',
      essenceNe: 'जाग्रत, स्वप्न र सुषुप्ति हरेक दिन बदलिन्छन्, तर एउटै अखण्ड चेतनाले तीनैलाई जान्दछ। माण्डूक्यले यही नित्य आधारलाई तुरीय आत्मा भन्दछ।',
      sourceInsightEn: 'Unseen, tranquil, free from multiplicity, non-dual—Turīya is the Self to be realized.',
      sourceInsightHi: 'अदृष्ट, शांत, प्रपञ्चोपशम और अद्वैत—वह तुरीय ही जानने योग्य आत्मा है।',
      sourceInsightNe: 'अदृष्ट, शान्त, प्रपञ्चोपशम र अद्वैत—त्यो तुरीय नै जान्नुपर्ने आत्मा हो।',
      inquiryQuestionEn: 'What stayed unbroken across waking, last night’s dream, and deep sleep?',
      inquiryQuestionHi:
          'जाग्रत, स्वप्न और गहरी निद्रा—तीनों के पार मुझमें क्या एकरस रहा?',
      inquiryQuestionNe:
          'जाग्रत, सपना र गहिरो निद्रा—तीनैका पार ममा के एकरस रहिरह्यो?',
      experiencePromptEn: 'How did reflecting on the three daily states shift your sense of self?',
      experiencePromptHi:
          'तीनों अवस्थाओं के मनन से आपके आत्म-बोध में क्या स्पष्ट हुआ?',
      experiencePromptNe:
          'तीन अवस्थाको मननले तपाईंको आत्म-बोधमा के स्पष्ट भयो?',
      steps: [
        SadhanaStep(
          titleEn: 'Waking Scene',
          titleHi: 'जाग्रत दृश्य',
          titleNe: 'जाग्रत दृश्य',
          instructionEn:
              'Observe this waking room and body as one vivid, passing state.',
          instructionHi: 'अभी के जाग्रत कक्ष और शरीर को एक आती-जाती अवस्था के रूप में देखें।',
          instructionNe: 'अहिलेको जाग्रत कोठा र शरीरलाई आउने-जाने अवस्थाका रूपमा हेर्नुहोस्।',
          inquiryEn: 'Does the waking world stay, or yield nightly to sleep?',
          inquiryHi: 'क्या जाग्रत जगत स्थायी है, या प्रतिदिन निद्रा में विलीन होता है?',
          inquiryNe:
              'के जाग्रत संसार स्थायी छ, कि हरेक रात निद्रामा विलीन हुन्छ?',
          icon: Icons.wb_sunny_outlined,
        ),
        SadhanaStep(
          titleEn: 'Dream Projection',
          titleHi: 'स्वप्न का द्रष्टा',
          titleNe: 'स्वप्नको द्रष्टा',
          instructionEn: 'Recall how dream worlds shone within mind alone while the body slept.',
          instructionHi: 'स्मरण करें: देह के सोते हुए भी स्वप्न-जगत केवल चेतना में चमका था।',
          instructionNe: 'सम्झनुहोस्: शरीर सुतिरहँदा पनि स्वप्न-संसार चेतनामै चम्किएको थियो।',
          inquiryEn: 'Who watched the dream arise and vanish?',
          inquiryHi: 'स्वप्न के उदय और विलय को किसने जाना?',
          inquiryNe: 'सपनाको उदय र विलयलाई कसले जान्यो?',
          icon: Icons.auto_fix_high_outlined,
        ),
        SadhanaStep(
          titleEn: 'Dreamless Rest',
          titleHi: 'सुषुप्ति का मौन',
          titleNe: 'सुषुप्तिको मौन',
          instructionEn: 'Remember deep sleep: thoughts vanished, yet silent Awareness remained.',
          instructionHi:
              'गहरी निद्रा स्मरण करें: विचार मिटे, पर शांत साक्षी वहाँ भी था।',
          instructionNe: 'गहिरो निद्रा सम्झनुहोस्: विचार बिलाए, तर शान्त साक्षी त्यहाँ पनि थियो।',
          inquiryEn: 'How do I recall peaceful sleep unless I was present?',
          inquiryHi: 'यदि मैं वहाँ न था, तो सुखद निद्रा का भान किसने रखा?',
          inquiryNe: 'यदि म त्यहाँ थिइनँ भने सुखद निद्राको बोध कसले राख्यो?',
          icon: Icons.bedtime_outlined,
        ),
        SadhanaStep(
          titleEn: 'Turīya Here Now',
          titleHi: 'प्रत्यक्ष तुरीय',
          titleNe: 'प्रत्यक्ष तुरीय',
          instructionEn: 'Recognize Turīya not as a future state, but as the screen present right now.',
          instructionHi:
              'तुरीय कोई भविष्य की दशा नहीं—अभी उपस्थित अखंड चेतना का आधार है।',
          instructionNe:
              'तुरीय भविष्यको अवस्था होइन—अहिले उपस्थित अखण्ड चेतनाको आधार हो।',
          inquiryEn: 'Am I inside the three states, or are they within me?',
          inquiryHi:
              'क्या मैं अवस्थाओं में हूँ, या अवस्थाएँ मुझमें आती-जाती हैं?',
          inquiryNe: 'के म अवस्थाभित्र छु, कि अवस्थाहरू मभित्र आउँछन्-जान्छन्?',
          icon: Icons.all_inclusive_rounded,
        ),
      ],
    ),
    SadhanaPractice(
      id: 'sakshi_bhava',
      category: SadhanaCategory.vichara,
      icon: Icons.remove_red_eye_outlined,
      durationMinutes: 5,
      sourceVerseId: 'shvetashvatara_6_11',
      sourceRefEn: 'Śvetāśvatara Upaniṣad 6.11',
      sourceRefHi: 'श्वेताश्वतरोपनिषद् ६.११',
      sourceRefNe: 'श्वेताश्वतरोपनिषद् ६.११',
      titleEn: 'Abiding as the Unmoved Witness',
      titleHi: 'साक्षी-भाव साधना',
      titleNe: 'साक्षी-भाव साधना',
      traditionTagEn: 'Śvetāśvatara · Sākṣī-Bhāva',
      traditionTagHi: 'श्वेताश्वतर · साक्षी चेतना',
      traditionTagNe: 'श्वेताश्वतर · साक्षी चेतना',
      subtitleEn:
          'Rest as the solitary, stainless Witness untouched by passing moods.',
      subtitleHi: 'बदलती भावनाओं के बीच निर्लेप और शुद्ध साक्षी में विश्राम।',
      subtitleNe: 'बदलिने भावनाहरूबीच निर्लेप र शुद्ध साक्षीमा विश्राम।',
      essenceEn: 'Śvetāśvatara Upaniṣad calls the Self Sākṣī, Cetā, Kevalo Nirguṇaḥ—pure Witness, free of attributes. Emotions need no suppression when witnessed without ownership.',
      essenceHi: 'श्वेताश्वतरोपनिषद् आत्मा को "साक्षी, चेता, केवल और निर्गुण" कहता है। भावों को दबाए बिना स्वामित्व छोड़कर देखना ही सहज मुक्ति है।',
      essenceNe: 'श्वेताश्वतरोपनिषद्ले आत्मालाई "साक्षी, चेता, केवल र निर्गुण" भन्दछ। भावलाई नदबाई स्वामित्व छोडेर हेर्नु नै सहज मुक्ति हो।',
      sourceInsightEn: 'One radiant Self indwells all beings—the pure Witness (Sākṣī), conscious and untouched by qualities.',
      sourceInsightHi: 'एक ही देव सब भूतों में गूढ़ स्थित, सर्वव्यापी और गुणों से अतीत शुद्ध साक्षी है।',
      sourceInsightNe: 'एउटै देव सबै प्राणीमा गुप्त स्थित, सर्वव्यापी र गुणहरूबाट अतीत शुद्ध साक्षी हो।',
      inquiryQuestionEn:
          'Can any emotion stain the Awareness that calmly witnesses it?',
      inquiryQuestionHi:
          'क्या कोई भावना उस चेतना को मलिन कर सकती है जो उसे देख रही है?',
      inquiryQuestionNe:
          'के कुनै भावनाले त्यसलाई हेर्ने चेतनालाई मैलो बनाउन सक्छ?',
      experiencePromptEn: 'Which mood or feeling were you able to witness without fusing with it?',
      experiencePromptHi: 'किस भाव को आप उसमें बहे बिना साक्षी होकर देख पाए?',
      experiencePromptNe: 'कुन भावलाई तपाईं नबगीकन साक्षी बनेर हेर्न सक्नुभयो?',
      steps: [
        SadhanaStep(
          titleEn: 'Acknowledge What Is',
          titleHi: 'वर्तमान भाव देखें',
          titleNe: 'वर्तमान भाव हेर्नुहोस्',
          instructionEn: 'Notice calm, restlessness, or fatigue right now without judging it.',
          instructionHi:
              'शांति, बेचैनी या थकान जो भी हो, बिना निर्णय के स्वीकार करें।',
          instructionNe:
              'शान्ति, बेचैनी वा थकान जे छ, निर्णय नगरी स्वीकार्नुहोस्।',
          inquiryEn: 'What guest is visiting the mind right now?',
          inquiryHi: 'मन के आँगन में अभी कौन-सा भाव आया है?',
          inquiryNe: 'मनको आँगनमा अहिले कुन भाव आएको छ?',
          icon: Icons.fact_check_outlined,
        ),
        SadhanaStep(
          titleEn: 'Drop Ownership',
          titleHi: 'स्वामित्व छोड़ें',
          titleNe: 'स्वामित्व छोड्नुहोस्',
          instructionEn: 'Shift from "I am anxious" to "A sensation appears within Awareness."',
          instructionHi:
              '"मैं अशांत हूँ" के बदले देखें: "चेतना में एक तरंग उठी है।"',
          instructionNe: '"म अशान्त छु" को सट्टा हेर्नुहोस्: "चेतनामा एउटा तरङ्ग उठेको छ।"',
          inquiryEn: 'What space opens when I release ownership of a mood?',
          inquiryHi: 'भाव पर स्वामित्व छोड़ते ही कितना खुलापन आता है?',
          inquiryNe: 'भावमाथिको स्वामित्व छोड्नासाथ कति खुलापन आउँछ?',
          icon: Icons.open_in_full_rounded,
        ),
        SadhanaStep(
          titleEn: 'Unmoved Clarity',
          titleHi: 'अकम्पित स्पष्टता',
          titleNe: 'अकम्पित स्पष्टता',
          instructionEn: 'Watch the feeling shift while the clarity knowing it stays steady.',
          instructionHi:
              'संवेदना को बदलते देखें, जबकि जानने वाली स्पष्टता स्थिर है।',
          instructionNe:
              'संवेदना बदलिएको हेर्नुहोस्, तर जान्ने स्पष्टता स्थिर छ।',
          inquiryEn: 'Does the Witness tremble when watching agitation?',
          inquiryHi: 'हलचल को देखते समय क्या साक्षी स्वयं हिलता है?',
          inquiryNe: 'हलचल हेर्दा के साक्षी आफैँ हल्लिन्छ र?',
          icon: Icons.balance_outlined,
        ),
        SadhanaStep(
          titleEn: 'Stainless Presence',
          titleHi: 'निर्गुण स्थिति',
          titleNe: 'निर्गुण स्थिति',
          instructionEn:
              'Breathe gently. Rest in solitary, unentangled Awareness.',
          instructionHi:
              'सहज श्वास लें। असङ्ग और निर्मल साक्षी-स्वरूप में ठहरें।',
          instructionNe:
              'सहज श्वास लिनुहोस्। असङ्ग र निर्मल साक्षी-स्वरूपमा अडिनुहोस्।',
          inquiryEn: 'What can bind that which has no second?',
          inquiryHi: 'जो अकेला और निर्लेप है, उसे क्या बाँध सकता है?',
          inquiryNe: 'जो एक्लो र निर्लेप छ, त्यसलाई केले बाँध्न सक्छ?',
          icon: Icons.anchor_rounded,
        ),
      ],
    ),

    // =========================================================================
    // CATEGORY 2: NIDIDHYĀSANA · STILLNESS & DHYĀNA
    // =========================================================================
    SadhanaPractice(
      id: 'katha_laya',
      category: SadhanaCategory.dhyana,
      icon: Icons.filter_center_focus_rounded,
      durationMinutes: 7,
      sourceVerseId: 'katha_3_13',
      sourceRefEn: 'Kaṭha Upaniṣad 1.3.13',
      sourceRefHi: 'कठोपनिषद् १.३.१३',
      sourceRefNe: 'कठोपनिषद् १.३.१३',
      titleEn: 'Inward Merging Meditation',
      titleHi: 'लय-चिन्तन (शान्त आत्म-लय)',
      titleNe: 'लय-चिन्तन (शान्त आत्म-लय)',
      traditionTagEn: 'Kaṭha Upaniṣad · Laya-Cintana',
      traditionTagHi: 'कठोपनिषद् · उपसंहार ध्यान',
      traditionTagNe: 'कठोपनिषद् · उपसंहार ध्यान',
      subtitleEn: 'Merge speech into mind, mind into wisdom, and wisdom into the Peaceful Self.',
      subtitleHi: 'वाणी को मन में, मन को बुद्धि में और बुद्धि को शान्त आत्मा में लीन करें।',
      subtitleNe: 'वाणीलाई मनमा, मनलाई बुद्धिमा र बुद्धिलाई शान्त आत्मामा लीन गर्नुहोस्।',
      essenceEn: 'Kaṭha Upaniṣad offers a luminous inward ladder: folding outer senses into mind, mind into clear intellect, and intellect into Śānta Ātman—the Peaceful Self.',
      essenceHi: 'कठोपनिषद् ध्यान की क्रमिक सीढ़ी देता है: स्थूल इन्द्रियों को मन में, मन को निर्मल बुद्धि में और अंततः परम शान्त आत्मा में विश्राम देना।',
      essenceNe: 'कठोपनिषद्ले ध्यानको क्रमिक सिँढी दिन्छ: इन्द्रियलाई मनमा, मनलाई निर्मल बुद्धिमा र अन्त्यमा परम शान्त आत्मामा विश्राम दिनु।',
      sourceInsightEn: 'Merge speech into mind, mind into knowing intellect, intellect into Cosmic Intelligence, and that into the Peaceful Self.',
      sourceInsightHi: 'वाणी को मन में, मन को ज्ञान-बुद्धि में, बुद्धि को महान् आत्मा में और उसे शान्त आत्मा में लीन करे।',
      sourceInsightNe: 'वाणीलाई मनमा, मनलाई ज्ञान-बुद्धिमा, बुद्धिलाई महान् आत्मामा र त्यसलाई शान्त आत्मामा लीन गरोस्।',
      inquiryQuestionEn:
          'When every outer layer folds inward, how vast is the Peaceful Self?',
      inquiryQuestionHi:
          'जब सब परतें भीतर शांत होती हैं, तब शान्त आत्मा कितना असीम है?',
      inquiryQuestionNe:
          'जब सबै तह भित्र शान्त हुन्छन्, तब शान्त आत्मा कति असीम छ?',
      experiencePromptEn:
          'Which inward step brought the deepest sense of quiet?',
      experiencePromptHi:
          'ध्यान को भीतर समेटते समय किस चरण में गहन शांति मिली?',
      experiencePromptNe:
          'ध्यानलाई भित्र समेट्दा कुन चरणमा गहिरो शान्ति मिल्यो?',
      steps: [
        SadhanaStep(
          titleEn: 'Speech Into Mind',
          titleHi: 'वाणी का मन में लय',
          titleNe: 'वाणीको मनमा लय',
          instructionEn: 'Soften tongue and jaw. Gather scattered senses into quiet mental poise.',
          instructionHi: 'जिह्वा और जबड़ा शिथिल करें। बिखरी इन्द्रियों को शांत मन में समेटें।',
          instructionNe: 'जिब्रो र चिउँडो खुकुलो पार्दै छरिएका इन्द्रिय शान्त मनमा समेट्नुहोस्।',
          inquiryEn: 'Can outer noise wait while attention comes home?',
          inquiryHi: 'क्या कुछ क्षण बाहरी शोर को यहीं छोड़ा जा सकता है?',
          inquiryNe: 'के केही क्षण बाहिरी कोलाहललाई यहीँ बिसाउन सकिन्छ?',
          icon: Icons.volume_off_outlined,
        ),
        SadhanaStep(
          titleEn: 'Mind Into Clarity',
          titleHi: 'मन का बुद्धि में लय',
          titleNe: 'मनको बुद्धिमा लय',
          instructionEn: 'Let restless impulses dissolve into lucid, unhurried discernment.',
          instructionHi:
              'चंचल संकल्प-विकल्पों को निर्मल और स्थिर विवेक में घुलने दें।',
          instructionNe:
              'चञ्चल सङ्कल्प-विकल्पलाई निर्मल र स्थिर विवेकमा घुलिन दिनुहोस्।',
          inquiryEn: 'What remains when impulse yields to clear seeing?',
          inquiryHi: 'आवेग थमने पर निर्मल बोध क्या देखता है?',
          inquiryNe: 'आवेग थामिँदा निर्मल बोधले के देख्छ?',
          icon: Icons.lightbulb_outline_rounded,
        ),
        SadhanaStep(
          titleEn: 'Clarity Into Vastness',
          titleHi: 'बुद्धि का समष्टि में विस्तार',
          titleNe: 'बुद्धिको समष्टिमा विस्तार',
          instructionEn: 'Sense your awareness expanding beyond the body into boundless intelligence.',
          instructionHi: 'भीतर की चेतना को देह की सीमा से परे विराट् चैतन्य में विस्तीर्ण जानें।',
          instructionNe: 'भित्रको चेतनालाई शरीरको सीमाभन्दा पर विराट् चैतन्यमा फैलिएको जान्नुहोस्।',
          inquiryEn: 'Where does private mind end and vast Awareness begin?',
          inquiryHi: 'व्यक्तिगत सीमा कहाँ मिटती है और असीम बोध कहाँ खुलता है?',
          inquiryNe: 'निजी सीमा कहाँ मेटिन्छ र असीम बोध कहाँ खुल्छ?',
          icon: Icons.public_outlined,
        ),
        SadhanaStep(
          titleEn: 'The Peaceful Self',
          titleHi: 'शान्त आत्मा',
          titleNe: 'शान्त आत्मा',
          instructionEn:
              'Release even subtle effort. Dwell silently in Śānta Ātman.',
          instructionHi:
              'सूक्ष्म चेष्टा भी छोड़ दें। अखंड शान्त आत्मा में मौन ठहरें।',
          instructionNe: 'सूक्ष्म चेष्टा पनि छोड्नुहोस्। अखण्ड शान्त आत्मामा मौन रहनुहोस्।',
          inquiryEn: 'Is peace created, or revealed when effort subsides?',
          inquiryHi:
              'क्या शांति बनाई जाती है, या कोलाहल थमने पर स्वयं चमकती है?',
          inquiryNe: 'के शान्ति बनाइन्छ, कि कोलाहल थामिँदा स्वतः चम्किन्छ?',
          icon: Icons.spa_rounded,
        ),
      ],
    ),
    SadhanaPractice(
      id: 'nivat_dipa',
      category: SadhanaCategory.dhyana,
      icon: Icons.local_fire_department_outlined,
      durationMinutes: 5,
      sourceVerseId: 'gita_6_19',
      sourceRefEn: 'Bhagavad Gītā 6.19',
      sourceRefHi: 'श्रीमद्भगवद्गीता ६.१९',
      sourceRefNe: 'श्रीमद्भगवद्गीता ६.१९',
      titleEn: 'The Unflickering Lamp',
      titleHi: 'निवात-दीप ध्यान',
      titleNe: 'निवात-दीप ध्यान',
      traditionTagEn: 'Bhagavad Gītā · Dhyāna-Yoga',
      traditionTagHi: 'भगवद्गीता · ध्यानयोग',
      traditionTagNe: 'भगवद्गीता · ध्यानयोग',
      subtitleEn: 'Rest like a steady lamp flame sheltered from every gust of distraction.',
      subtitleHi:
          'वायु-रहित स्थान में अकम्पित दीपक के समान चित्त की शांत स्थिरता।',
      subtitleNe:
          'हावा नलाग्ने ठाउँमा नहल्लिई बल्ने दियो झैँ चित्तको शान्त स्थिरता।',
      essenceEn: 'Sri Krishna compares the meditative mind to a lamp in a windless sanctuary—upright, warm, luminous, and unforced. Shelter attention gently rather than straining.',
      essenceHi: 'श्रीकृष्ण समाहित चित्त की उपमा निर्वात स्थान के अकम्पित दीपक से देते हैं। यह स्थिरता कठोर बल से नहीं, विक्षेप की हवा से सहज आश्रय लेने से खिलती है।',
      essenceNe: 'श्रीकृष्णले समाहित चित्तको उपमा हावारहित ठाउँको अकम्पित दियोसँग दिनुहुन्छ। यो स्थिरता बलले होइन, विक्षेपबाट सहज आश्रय लिँदा खुल्छ।',
      sourceInsightEn: 'As a lamp in a windless place does not flicker—such is the collected mind resting in the Self.',
      sourceInsightHi: 'जैसे वायु-रहित स्थान का दीपक काँपता नहीं, वैसा ही आत्म-ध्यान में युक्त योगी का चित्त होता है।',
      sourceInsightNe: 'जसरी हावा नलाग्ने ठाउँको दियो काँप्दैन, त्यस्तै आत्म-ध्यानमा युक्त योगीको चित्त हुन्छ।',
      inquiryQuestionEn:
          'When urgency subsides, how steady is the light within?',
      inquiryQuestionHi:
          'हड़बड़ी थमने पर भीतर की यह ज्योति कितनी स्थिर और उज्ज्वल है?',
      inquiryQuestionNe:
          'हतारो थामिँदा भित्रको यो ज्योति कति स्थिर र उज्यालो छ?',
      experiencePromptEn:
          'What helped your attention stay steady like a sheltered flame?',
      experiencePromptHi:
          'मन को अकम्पित दीप-शिखा सा स्थिर रखने में किससे सहायता मिली?',
      experiencePromptNe: 'मनलाई अकम्पित दीप-शिखा झैँ स्थिर राख्न केले सघायो?',
      steps: [
        SadhanaStep(
          titleEn: 'Shelter the Space',
          titleHi: 'अन्तःकक्ष को आश्रय दें',
          titleNe: 'अन्तःकक्षलाई आश्रय दिनुहोस्',
          instructionEn: 'Align the spine naturally. Close the door on the next hour’s plans.',
          instructionHi:
              'मेरुदण्ड सहज सीधा रखें। अगले काम की योजनाओं को बाहर विराम दें।',
          instructionNe: 'मेरुदण्ड सहज सिधा राख्नुहोस्। अर्को कामको योजनालाई बाहिरै बिसाउनुहोस्।',
          inquiryEn: 'Can these few minutes belong wholly to stillness?',
          inquiryHi: 'क्या ये कुछ क्षण पूर्णतः मौन को समर्पित हो सकते हैं?',
          inquiryNe: 'के यी केही क्षण पूर्ण रूपले मौनलाई अर्पण हुन सक्छन्?',
          icon: Icons.shield_moon_outlined,
        ),
        SadhanaStep(
          titleEn: 'Quiet Inner Flame',
          titleHi: 'हृदय की शांत ज्योति',
          titleNe: 'हृदयको शान्त ज्योति',
          instructionEn: 'Sense a calm, upright flame at the heart—or cool breath at the nostrils.',
          instructionHi: 'हृदय के मध्य एक शांत दीप-शिखा या श्वास के कोमल स्पर्श को अनुभव करें।',
          instructionNe: 'हृदयको बीचमा शान्त दीप-शिखा वा श्वासको कोमल स्पर्श अनुभव गर्नुहोस्।',
          inquiryEn: 'How soft can single-pointed attention be?',
          inquiryHi: 'तनाव के बिना एकाग्रता कितनी कोमल हो सकती है?',
          inquiryNe: 'तनावबिना एकाग्रता कति कोमल हुन सक्छ?',
          icon: Icons.wb_incandescent_outlined,
        ),
        SadhanaStep(
          titleEn: 'Gentle Return',
          titleHi: 'प्रेमपूर्वक प्रत्यावर्तन',
          titleNe: 'प्रेमपूर्वक फिर्ती',
          instructionEn: 'Whenever thought stirs the flame, return kindly without self-reproach.',
          instructionHi:
              'जब भी विचार मन को हिलाए, बिना खीझ के कोमलता से ज्योति पर लौटें।',
          instructionNe: 'जब विचारले मन हल्लाउँछ, नरिसाई कोमलतापूर्वक ज्योतिमा फर्कनुहोस्।',
          inquiryEn: 'Notice the quietness right after noticing distraction.',
          inquiryHi: 'भटकाव पहचानते ही जो मौन खुलता है, उसे देखें।',
          inquiryNe: 'भड्काव चिन्ने बित्तिकै खुल्ने मौनलाई अनुभव गर्नुहोस्।',
          icon: Icons.loop_rounded,
        ),
        SadhanaStep(
          titleEn: 'Self-Luminous Light',
          titleHi: 'स्वयंप्रकाश आत्मदीप',
          titleNe: 'स्वयंप्रकाश आत्मदीप',
          instructionEn: 'Recognize the Awareness watching the flame as the undying Ātma-Dīpa.',
          instructionHi:
              'ज्योति को जानने वाली चेतना को ही अखण्ड आत्मदीप रूप में पहचानें।',
          instructionNe:
              'ज्योतिलाई जान्ने चेतनालाई नै अखण्ड आत्मदीपका रूपमा चिन्नुहोस्।',
          inquiryEn: 'What illuminates both stillness and thought within me?',
          inquiryHi: 'भीतर मौन और विचार दोनों को कौन प्रकाशित करता है?',
          inquiryNe: 'भित्र मौन र विचार दुवैलाई कसले प्रकाशित गर्छ?',
          icon: Icons.light_mode_outlined,
        ),
      ],
    ),
    SadhanaPractice(
      id: 'chidakasha',
      category: SadhanaCategory.dhyana,
      icon: Icons.cloud_queue_rounded,
      durationMinutes: 5,
      sourceVerseId: 'gita_13_32',
      sourceRefEn: 'Bhagavad Gītā 13.32',
      sourceRefHi: 'श्रीमद्भगवद्गीता १३.३२',
      sourceRefNe: 'श्रीमद्भगवद्गीता १३.३२',
      titleEn: 'Space-Like Awareness (Cidākāśa)',
      titleHi: 'चिदाकाश धारणा',
      titleNe: 'चिदाकाश धारणा',
      traditionTagEn: 'Bhagavad Gītā · Ākāśa-Upamā',
      traditionTagHi: 'भगवद्गीता · आकाश-दृष्टान्त',
      traditionTagNe: 'भगवद्गीता · आकाश-दृष्टान्त',
      subtitleEn: 'Contemplate Consciousness as boundless sky—holding all, stained by none.',
      subtitleHi:
          'सब कुछ धारण करके भी आकाश के समान सर्वथा निर्लेप चेतना का ध्यान।',
      subtitleNe: 'सबै धारण गरेर पनि आकाश झैँ सर्वथा निर्लेप चेतनाको ध्यान।',
      essenceEn: 'Space holds clouds, fire, and rain without ever getting burnt or wet. So too Cidākāśa—the space of Consciousness—pervades every experience while remaining forever untainted.',
      essenceHi: 'आकाश बादल, अग्नि और वर्षा को धारण कर के भी कभी जलता या भीगता नहीं। वैसे ही चिदाकाश सब अनुभवों में व्याप्त होकर भी सर्वथा निर्लेप है।',
      essenceNe: 'आकाशले बादल, आगो र वर्षा धारण गरेर पनि कहिल्यै डढ्दैन वा भिज्दैन। त्यसैगरी चिदाकाश सबै अनुभवमा व्याप्त रहेर पनि निर्लेप छ।',
      sourceInsightEn: 'As all-pervading space is never tainted because of its subtlety, the Self in every body remains untainted.',
      sourceInsightHi: 'जैसे सर्वगत आकाश सूक्ष्मता के कारण लिप्त नहीं होता, वैसे ही देहस्थ आत्मा निर्लेप रहता है।',
      sourceInsightNe: 'जसरी सर्वव्यापी आकाश सूक्ष्मताका कारण लिप्त हुँदैन, त्यसैगरी देहस्थ आत्मा निर्लेप रहन्छ।',
      inquiryQuestionEn:
          'If my nature is open sky, can any passing cloud bruise me?',
      inquiryQuestionHi:
          'यदि मेरा स्वरूप खुला आकाश है, तो क्या कोई बादल मुझे आहत कर सकता है?',
      inquiryQuestionNe: 'यदि मेरो स्वरूप खुला आकाश हो भने, के कुनै बादलले मलाई चोट पुर्‍याउन सक्छ?',
      experiencePromptEn:
          'What shifted when holding sensations as clouds within open sky?',
      experiencePromptHi:
          'अनुभवों को आकाश में तैरते बादलों की तरह देखने पर क्या बदला?',
      experiencePromptNe: 'अनुभवहरूलाई आकाशमा तैरने बादल झैँ हेर्दा के बदलियो?',
      steps: [
        SadhanaStep(
          titleEn: 'Open Room Around',
          titleHi: 'चारों ओर खुला आकाश',
          titleNe: 'चारैतिर खुला आकाश',
          instructionEn:
              'Feel the open space surrounding your body in every direction.',
          instructionHi:
              'शरीर के आगे, पीछे, ऊपर और नीचे फैले खुले अवकाश को अनुभव करें।',
          instructionNe:
              'शरीरको वरिपरि सबै दिशामा फैलिएको खुला अवकाश अनुभव गर्नुहोस्।',
          inquiryEn: 'Does awareness stop at the boundary of skin?',
          inquiryHi: 'क्या जागरूकता त्वचा की सीमा पर रुक जाती है?',
          inquiryNe: 'के जागरूकता छालाको सिमानामा आएर रोकिन्छ र?',
          icon: Icons.crop_free_rounded,
        ),
        SadhanaStep(
          titleEn: 'Untouched Subtlety',
          titleHi: 'अस्पर्शित सूक्ष्मता',
          titleNe: 'अस्पर्शित सूक्ष्मता',
          instructionEn: 'See how space cannot be cut, burnt, or stained by what appears in it.',
          instructionHi:
              'देखें कि आकाश में उठने वाला धुआँ या बादल आकाश को छू नहीं पाता।',
          instructionNe: 'हेर्नुहोस् आकाशमा उठ्ने धुवाँ वा बादलले आकाशलाई दाग लगाउन सक्दैन।',
          inquiryEn: 'Can any memory leave a scar upon pure Awareness?',
          inquiryHi: 'क्या कोई स्मृति शुद्ध चेतना पर खरोंच छोड़ सकती है?',
          inquiryNe: 'के कुनै स्मृतिले शुद्ध चेतनामा दाग छोड्न सक्छ?',
          icon: Icons.grain_rounded,
        ),
        SadhanaStep(
          titleEn: 'Allow Every Cloud',
          titleHi: 'सब मेघों को स्थान दें',
          titleNe: 'सबै बादललाई ठाउँ दिनुहोस्',
          instructionEn: 'Let sounds, moods, and sensations drift freely through Cidākāśa.',
          instructionHi:
              'ध्वनि, भाव और संवेदनाओं को बिना विरोध चिदाकाश में बहने दें।',
          instructionNe:
              'ध्वनि, भाव र संवेदनालाई विरोध नगरी चिदाकाशमा बग्न दिनुहोस्।',
          inquiryEn: 'What relaxes when nothing needs to be pushed away?',
          inquiryHi: 'विरोध छोड़ते ही भीतर कैसा विश्राम उतरता है?',
          inquiryNe: 'विरोध छोड्नासाथ भित्र कस्तो विश्राम ओर्लिन्छ?',
          icon: Icons.cloud_queue_rounded,
        ),
        SadhanaStep(
          titleEn: 'Be the Sky',
          titleHi: 'आकाश-स्वरूप स्थिति',
          titleNe: 'आकाश-स्वरूप स्थिति',
          instructionEn: 'Attend to boundless spaciousness first, and passing forms second.',
          instructionHi:
              'आकारों से पहले उस शांत विस्तार को जानें जिसमें सब घटित है।',
          instructionNe: 'आकारभन्दा पहिले त्यो शान्त विस्तारलाई जान्नुहोस् जसमा सब घटित छ।',
          inquiryEn: 'Can today unfold effortlessly inside this open sky?',
          inquiryHi: 'क्या आज का पूरा दिन इसी खुले आकाश में सहज खिल सकता है?',
          inquiryNe: 'के आजको पूरै दिन यही खुला आकाशमा सहज खुल्न सक्छ?',
          icon: Icons.wb_sunny_outlined,
        ),
      ],
    ),
    SadhanaPractice(
      id: 'pranava_silence',
      category: SadhanaCategory.dhyana,
      icon: Icons.graphic_eq_rounded,
      durationMinutes: 5,
      sourceVerseId: 'mandukya_12',
      sourceRefEn: 'Māṇḍūkya Upaniṣad 12',
      sourceRefHi: 'माण्डूक्योपनिषद् १२',
      sourceRefNe: 'माण्डूक्योपनिषद् १२',
      titleEn: 'Contemplating Oṁ & Silence',
      titleHi: 'प्रणव एवं अमात्र मौन',
      titleNe: 'प्रणव र अमात्र मौन',
      traditionTagEn: 'Māṇḍūkya · Praṇava-Nāda',
      traditionTagHi: 'माण्डूक्य · प्रणव एवं तुरीय मौन',
      traditionTagNe: 'माण्डूक्य · प्रणव र तुरीय मौन',
      subtitleEn: 'Follow the arc of A–U–M into Amātra—the measureless silence beyond sound.',
      subtitleHi: 'अ–उ–म् की ध्वनि से परे निःशब्द अमात्र मौन में विश्राम।',
      subtitleNe: 'अ–उ–म् को ध्वनिभन्दा पर निःशब्द अमात्र मौनमा विश्राम।',
      essenceEn: 'Māṇḍūkya reveals Oṁ as three audible quarters (A, U, M) dissolving into the fourth—Amātra, soundless Silence. Listening into the hush after Oṁ opens direct rest in the Self.',
      essenceHi: 'माण्डूक्य ॐ की तीन मात्राओं (अ, उ, म्) का लय चौथे तत्त्व "अमात्र" मौन में दिखाता है। नाद शांत होने के बाद के मौन को सुनना ही आत्म-विश्राम है।',
      essenceNe: 'माण्डूक्यले ॐ का तीन मात्रा (अ, उ, म्) को लय चौथो तत्त्व "अमात्र" मौनमा देखाउँछ। नाद शान्त भएपछिको मौन सुन्नु नै आत्म-विश्राम हो।',
      sourceInsightEn: 'Soundless, measureless, auspicious, and non-dual is the Fourth; thus Oṁ is the Self alone.',
      sourceInsightHi: 'अमात्र चौथा तत्त्व शांत, शिव और अद्वैत है; इस प्रकार ॐ साक्षात् आत्मा ही है।',
      sourceInsightNe: 'अमात्र चौथो तत्त्व शान्त, शिव र अद्वैत हो; यसरी ॐ साक्षात् आत्मा नै हो।',
      inquiryQuestionEn:
          'Where does Oṁ dissolve, and what remains awake in that silence?',
      inquiryQuestionHi:
          'ॐ का नाद जहाँ विलीन होता है, उस मौन में कौन जागृत है?',
      inquiryQuestionNe: 'ॐ को नाद जहाँ विलीन हुन्छ, त्यो मौनमा को जागृत छ?',
      experiencePromptEn:
          'What did you notice in the quiet interval right after Oṁ faded?',
      experiencePromptHi:
          'ॐ के शांत होने के ठीक बाद के मौन में क्या अनुभव हुआ?',
      experiencePromptNe: 'ॐ शान्त हुने बित्तिकैको मौनमा के अनुभूति भयो?',
      steps: [
        SadhanaStep(
          titleEn: 'Silence Before Sound',
          titleHi: 'नाद से पूर्व मौन',
          titleNe: 'नादअघिको मौन',
          instructionEn: 'Inhale gently. Sense the quiet space before any vibration begins.',
          instructionHi: 'धीमी श्वास लें। प्रथम स्पन्दन उठने से पहले के मौन को महसूस करें।',
          instructionNe: 'बिस्तारै श्वास लिनुहोस्। पहिलो कम्पन उठ्नुअघिको मौन महसुस गर्नुहोस्।',
          inquiryEn: 'From what stillness is every sound born?',
          inquiryHi: 'प्रत्येक ध्वनि किस मौन से जन्म लेती है?',
          inquiryNe: 'प्रत्येक ध्वनि कुन मौनबाट जन्मिन्छ?',
          icon: Icons.graphic_eq_rounded,
        ),
        SadhanaStep(
          titleEn: 'Intone A – U – M',
          titleHi: 'अ – उ – म् का स्पन्दन',
          titleNe: 'अ – उ – म् को कम्पन',
          instructionEn: 'Sound Oṁ softly aloud or inwardly—from navel, through heart, to crown.',
          instructionHi:
              'स्वर या मन से कोमल ॐ गुँजाएँ—नाभि से हृदय और मस्तक तक।',
          instructionNe:
              'स्वर वा मनले कोमल ॐ गुञ्जाउनुहोस्—नाभिदेखि हृदय र मस्तकसम्म।',
          inquiryEn: 'Feel waking, dream, and sleep gathered in one arc.',
          inquiryHi: 'एक ही स्वर में तीनों अवस्थाओं का संगम अनुभव करें।',
          inquiryNe: 'एउटै स्वरमा तीनै अवस्थाको सङ्गम अनुभव गर्नुहोस्।',
          icon: Icons.waves_rounded,
        ),
        SadhanaStep(
          titleEn: 'Amātra Silence',
          titleHi: 'अमात्र निःशब्दता',
          titleNe: 'अमात्र निःशब्दता',
          instructionEn: 'When "Mmm" fades away, linger motionless in the vast hush that follows.',
          instructionHi:
              'जब "म्" विलीन हो जाए, तो पीछे बचे गहरे मौन में निश्चल ठहरें।',
          instructionNe:
              'जब "म्" विलीन हुन्छ, पछाडि बचेको गहिरो मौनमा निश्चल अडिनुहोस्।',
          inquiryEn: 'Is this silence empty, or luminous and aware?',
          inquiryHi: 'क्या यह मौन शून्य है, या जीवंत चैतन्य से पूर्ण?',
          inquiryNe: 'के यो मौन रित्तो छ, कि जीवन्त चैतन्यले भरिएको?',
          icon: Icons.hearing_disabled_outlined,
        ),
        SadhanaStep(
          titleEn: 'Abide as the Ground',
          titleHi: 'अधिष्ठान में विश्राम',
          titleNe: 'अधिष्ठानमा विश्राम',
          instructionEn: 'Repeat two gentle cycles, resting longer in the silence than the sound.',
          instructionHi:
              'दो शांत आवृत्तियाँ करें, और नाद से अधिक मौन में विश्राम करें।',
          instructionNe: 'दुई शान्त आवृत्ति गर्नुहोस्, र नादभन्दा बढी मौनमा विश्राम गर्नुहोस्।',
          inquiryEn: 'Am I the passing vibration, or the silence holding it?',
          inquiryHi: 'मैं आती-जाती ध्वनि हूँ या उसे धारण करने वाला मौन?',
          inquiryNe: 'म आउने-जाने ध्वनि हुँ कि त्यसलाई थाम्ने मौन?',
          icon: Icons.repeat_rounded,
        ),
      ],
    ),
    SadhanaPractice(
      id: 'kurma_pratyahara',
      category: SadhanaCategory.dhyana,
      icon: Icons.shield_outlined,
      durationMinutes: 3,
      sourceVerseId: 'gita_2_58',
      sourceRefEn: 'Bhagavad Gītā 2.58',
      sourceRefHi: 'श्रीमद्भगवद्गीता २.५८',
      sourceRefNe: 'श्रीमद्भगवद्गीता २.५८',
      titleEn: 'The Tortoise Drawing Inward',
      titleHi: 'कूर्म-प्रत्याहार अभ्यास',
      titleNe: 'कूर्म-प्रत्याहार अभ्यास',
      traditionTagEn: 'Bhagavad Gītā · Pratyāhāra',
      traditionTagHi: 'भगवद्गीता · इन्द्रिय प्रत्याहार',
      traditionTagNe: 'भगवद्गीता · इन्द्रिय प्रत्याहार',
      subtitleEn: 'Gather dispersed senses gently homeward like a tortoise tucking its limbs.',
      subtitleHi:
          'कछुए के समान बिखरी इन्द्रियों को सहजता से भीतर समेटने की साधना।',
      subtitleNe: 'कछुवाले झैँ छरिएका इन्द्रियलाई सहजै भित्र समेट्ने साधना।',
      essenceEn: 'Like a tortoise calmly drawing its limbs beneath its shell, Pratyāhāra gathers scattered attention homeward—without struggle, force, or aversion.',
      essenceHi: 'जैसे कछुआ बिना किसी संघर्ष के अपने अंग भीतर समेट लेता है, वैसे ही कोमलता से ध्यान को बाहरी आकर्षणों से घर लौटाना प्रत्याहार है।',
      essenceNe: 'जसरी कछुवाले बिना संघर्ष आफ्ना अङ्ग भित्र समेट्छ, त्यसैगरी कोमलतापूर्वक ध्यानलाई भित्र फर्काउनु प्रत्याहार हो।',
      sourceInsightEn: 'When one withdraws the senses from sense-objects as a tortoise draws in its limbs, wisdom stands steady.',
      sourceInsightHi: 'जब साधक कछुए की भाँति सब ओर से इन्द्रियों को विषयों से समेट लेता है, तब प्रज्ञा प्रतिष्ठित होती है।',
      sourceInsightNe: 'जब साधकले कछुवाले झैँ चारैतिरबाट इन्द्रियलाई विषयबाट समेट्छ, तब प्रज्ञा स्थिर हुन्छ।',
      inquiryQuestionEn: 'Does peace live in the next outer stimulus, or here when reaching stops?',
      inquiryQuestionHi:
          'क्या शांति अगले बाहरी आकर्षण में है, या दौड़ रुकने के इसी क्षण में?',
      inquiryQuestionNe:
          'के शान्ति अर्को बाहिरी आकर्षणमा छ, कि दौड रोकिने यसै क्षणमा?',
      experiencePromptEn:
          'How did the mind feel after resting from outer stimulation?',
      experiencePromptHi:
          'बाहरी उत्तेजना से कुछ क्षण विराम लेने पर मन कैसा लगा?',
      experiencePromptNe:
          'बाहिरी उत्तेजनाबाट केही क्षण विश्राम लिँदा मन कस्तो लाग्यो?',
      steps: [
        SadhanaStep(
          titleEn: 'Pause the Outward Reach',
          titleHi: 'बाहरी दौड़ को विराम',
          titleNe: 'बाहिरी दौडलाई विराम',
          instructionEn: 'Let hands rest still in your lap. Release the urge to fix or check anything.',
          instructionHi: 'दोनों हाथ शांत गोद में रखें। कुछ देखने या सुधारने की जल्दबाजी छोड़ें।',
          instructionNe: 'दुवै हात काखमा शान्त राख्नुहोस्। केही हेर्ने वा सुधार्ने हतारो छोड्नुहोस्।',
          inquiryEn: 'What settles the instant outward reaching pauses?',
          inquiryHi: 'बाहरी दौड़ रुकते ही भीतर क्या शांत होने लगता है?',
          inquiryNe: 'बाहिरी दौड रोकिनासाथ भित्र के शान्त हुन थाल्छ?',
          icon: Icons.pan_tool_outlined,
        ),
        SadhanaStep(
          titleEn: 'Soften Sight & Hearing',
          titleHi: 'दृष्टि और श्रवण का विश्राम',
          titleNe: 'दृष्टि र श्रवणको विश्राम',
          instructionEn: 'Close your eyelids lightly. Stop analyzing sounds or chasing thoughts.',
          instructionHi: 'पलकें कोमलता से मूँदें। ध्वनियों के अर्थ खोजना छोड़कर शांत रहें।',
          instructionNe: 'परेली कोमलतासाथ बन्द गर्नुहोस्। आवाजको अर्थ नखोजी शान्त रहनुहोस्।',
          inquiryEn: 'Who remains complete when the world steps back?',
          inquiryHi: 'बाहरी दृश्य पीछे हटने पर भीतर कौन परिपूर्ण है?',
          inquiryNe: 'बाहिरी दृश्य पछि हट्दा भित्र को परिपूर्ण छ?',
          icon: Icons.visibility_off_outlined,
        ),
        SadhanaStep(
          titleEn: 'Unhurried Exhale',
          titleHi: 'दीर्घ शांत प्रश्वास',
          titleNe: 'लामो शान्त प्रश्वास',
          instructionEn:
              'Take three slow breaths with a soft, lengthened exhale.',
          instructionHi:
              'तीन धीमी श्वास लें जिनमें प्रश्वास सहज और थोड़ा लंबा हो।',
          instructionNe: 'तीन पटक सुस्त श्वास लिनुहोस् जसमा श्वास छोड्ने क्रम अलि लामो होस्।',
          inquiryEn: 'Sense the quiet sufficiency beneath restlessness.',
          inquiryHi: 'चंचलता के नीचे छिपी सहज तृप्ति को अनुभव करें।',
          inquiryNe: 'चञ्चलतामुनि लुकेको सहज तृप्ति अनुभव गर्नुहोस्।',
          icon: Icons.air_rounded,
        ),
        SadhanaStep(
          titleEn: 'Inward Poise',
          titleHi: 'स्थिर प्रज्ञा',
          titleNe: 'स्थिर प्रज्ञा',
          instructionEn: 'Rest gathered at your own center—unpulled by craving or aversion.',
          instructionHi:
              'राग और द्वेष के खिंचाव से मुक्त अपने शांत केन्द्र में ठहरें।',
          instructionNe:
              'राग र द्वेषको तानबाट मुक्त आफ्नै शान्त केन्द्रमा अडिनुहोस्।',
          inquiryEn: 'Can I engage the world while staying rooted within?',
          inquiryHi: 'क्या भीतर टिके रहकर ही संसार में कर्म हो सकता है?',
          inquiryNe: 'के भित्रै अडिग रहेर संसारमा कर्म गर्न सकिन्छ?',
          icon: Icons.center_focus_strong_outlined,
        ),
      ],
    ),

    // =========================================================================
    // CATEGORY 3: MAHĀVĀKYA MANANA · GREAT SAYINGS
    // =========================================================================
    SadhanaPractice(
      id: 'prajnanam_brahma',
      category: SadhanaCategory.mahavakya,
      icon: Icons.flare_outlined,
      durationMinutes: 5,
      sourceVerseId: 'aitareya_3_3',
      sourceRefEn: 'Aitareya Upaniṣad 3.1.3',
      sourceRefHi: 'ऐतरेयोपनिषद् ३.१.३',
      sourceRefNe: 'ऐतरेयोपनिषद् ३.१.३',
      titleEn: 'Consciousness Is Brahman',
      titleHi: 'प्रज्ञानं ब्रह्म · मनन',
      titleNe: 'प्रज्ञानं ब्रह्म · मनन',
      traditionTagEn: 'Ṛgveda Mahāvākya · Prajñānaṁ Brahma',
      traditionTagHi: 'ऋग्वेद महावाक्य · प्रज्ञानं ब्रह्म',
      traditionTagNe: 'ऋग्वेद महावाक्य · प्रज्ञानं ब्रह्म',
      subtitleEn: 'Recognize the living light of knowing behind every perception as Brahman.',
      subtitleHi:
          'हर अनुभव को प्रकाशित करने वाले जीवन्त प्रज्ञान को ही ब्रह्म जानें।',
      subtitleNe: 'हरेक अनुभवलाई प्रकाशित गर्ने जीवन्त प्रज्ञानलाई नै ब्रह्म जान्नुहोस्।',
      essenceEn: 'Prajñānaṁ Brahma declares that awareness is not a tiny spark trapped in matter—pure Consciousness itself is the infinite Reality holding the cosmos.',
      essenceHi: '"प्रज्ञानं ब्रह्म" उद्घोष करता है कि जानने वाली चेतना जड़ शरीर की उपज नहीं, अपितु स्वयं अनन्त परम सत्य ब्रह्म है।',
      essenceNe: '"प्रज्ञानं ब्रह्म" ले घोषणा गर्छ कि जान्ने चेतना जड शरीरको उपज होइन, स्वयं अनन्त परम सत्य ब्रह्म हो।',
      sourceInsightEn: 'All worlds and beings are guided by and established in Consciousness—Prajñāna is Brahman.',
      sourceInsightHi: 'समस्त लोक और प्राणी प्रज्ञान में ही प्रतिष्ठित हैं; वह शुद्ध प्रज्ञान ही ब्रह्म है।',
      sourceInsightNe: 'समस्त लोक र प्राणी प्रज्ञानमै प्रतिष्ठित छन्; त्यो शुद्ध प्रज्ञान नै ब्रह्म हो।',
      inquiryQuestionEn: 'Has any experience ever occurred outside the light of Consciousness?',
      inquiryQuestionHi:
          'क्या कोई भी अनुभव कभी चेतना के प्रकाश से बाहर घटा है?',
      inquiryQuestionNe:
          'के कुनै अनुभव कहिल्यै चेतनाको प्रकाशभन्दा बाहिर घटेको छ र?',
      experiencePromptEn: 'What felt clear when attending to knowing itself rather than objects?',
      experiencePromptHi:
          'वस्तुओं के बजाय "जानने" के प्रकाश पर ध्यान देने से क्या स्पष्ट हुआ?',
      experiencePromptNe:
          'वस्तुको सट्टा "जान्ने" प्रकाशमा ध्यान दिँदा के स्पष्ट भयो?',
      steps: [
        SadhanaStep(
          titleEn: 'The Fact of Knowing',
          titleHi: 'बोध का चमत्कार',
          titleNe: 'बोधको चमत्कार',
          instructionEn: 'Pause before naming objects. Marvel simply that knowing is shining here.',
          instructionHi: 'वस्तुओं के नाम छोड़ें। केवल इस जीवन्त तथ्य को देखें कि यहाँ बोध चमक रहा है।',
          instructionNe: 'वस्तुका नाम छोड्नुहोस्। यहाँ जीवन्त बोध चम्किरहेको तथ्य मात्र हेर्नुहोस्।',
          inquiryEn: 'What makes this moment evident right now?',
          inquiryHi: 'इस क्षण को मेरे लिए कौन प्रत्यक्ष बना रहा है?',
          inquiryNe: 'यस क्षणलाई मेरा लागि कसले प्रत्यक्ष बनाइरहेको छ?',
          icon: Icons.auto_awesome_outlined,
        ),
        SadhanaStep(
          titleEn: 'One Light, Five Senses',
          titleHi: 'पाँच द्वार, एक प्रकाश',
          titleNe: 'पाँच द्वार, एक प्रकाश',
          instructionEn: 'Sight, sound, and touch differ, yet one seamless Consciousness knows them all.',
          instructionHi: 'शब्द, स्पर्श और रूप भिन्न हैं, पर सबको जानने वाली चेतना एक ही है।',
          instructionNe:
              'शब्द, स्पर्श र रूप फरक छन्, तर सबै जान्ने चेतना एउटै छ।',
          inquiryEn: 'Are there many knowers in me, or only One?',
          inquiryHi: 'क्या भीतर अनेक जानने वाले हैं, या एक अखंड प्रज्ञान?',
          inquiryNe: 'के भित्र अनेक जान्नेवाला छन्, कि एउटै अखण्ड प्रज्ञान?',
          icon: Icons.blur_on_rounded,
        ),
        SadhanaStep(
          titleEn: 'Prajñānaṁ Brahma',
          titleHi: 'प्रज्ञानं ब्रह्म',
          titleNe: 'प्रज्ञानं ब्रह्म',
          instructionEn: 'Contemplate quietly: this very awareness is unborn, boundless Brahman.',
          instructionHi:
              'शांत मनन करें: यही प्रत्यक्ष चेतना अजन्मा और असीम ब्रह्म है।',
          instructionNe: 'शान्त मनन गर्नुहोस्: यही प्रत्यक्ष चेतना अजन्मा र असीम ब्रह्म हो।',
          inquiryEn: 'Is Brahman distant, or shining as this very knowing?',
          inquiryHi: 'क्या ब्रह्म दूर है, या इसी बोध रूप में स्वयं चमक रहा है?',
          inquiryNe: 'के ब्रह्म टाढा छ, कि यही बोधका रूपमा चम्किरहेको छ?',
          icon: Icons.wb_sunny_rounded,
        ),
        SadhanaStep(
          titleEn: 'Luminous Presence',
          titleHi: 'स्वयंप्रकाश विश्राम',
          titleNe: 'स्वयंप्रकाश विश्राम',
          instructionEn: 'Stop trying to see Consciousness as an object. Be the knowing light.',
          instructionHi: 'चेतना को वस्तु की तरह मत खोजें। स्वयं उसी ज्ञान-प्रकाश रूप में ठहरें।',
          instructionNe: 'चेतनालाई वस्तु झैँ नखोज्नुहोस्। स्वयं त्यही ज्ञान-प्रकाश भई अडिनुहोस्।',
          inquiryEn: 'Does light need a second lamp to illuminate itself?',
          inquiryHi:
              'क्या दीपक को स्वयं दिखने के लिए दूसरे दीपक की आवश्यकता है?',
          inquiryNe: 'के दियोलाई देखिन अर्को दियो चाहिन्छ र?',
          icon: Icons.diamond_outlined,
        ),
      ],
    ),
    SadhanaPractice(
      id: 'aham_brahmasmi',
      category: SadhanaCategory.mahavakya,
      icon: Icons.all_inclusive_rounded,
      durationMinutes: 7,
      sourceVerseId: 'brihadaranyaka_1_4_10',
      sourceRefEn: 'Bṛhadāraṇyaka Upaniṣad 1.4.10',
      sourceRefHi: 'बृहदारण्यकोपनिषद् १.४.१०',
      sourceRefNe: 'बृहदारण्यकोपनिषद् १.४.१०',
      titleEn: 'Abiding in "I Am the Whole"',
      titleHi: 'अहं ब्रह्मास्मि · साधना',
      titleNe: 'अहं ब्रह्मास्मि · साधना',
      traditionTagEn: 'Yajurveda Mahāvākya · Ahaṁ Brahmāsmi',
      traditionTagHi: 'यजुर्वेद महावाक्य · अहं ब्रह्मास्मि',
      traditionTagNe: 'यजुर्वेद महावाक्य · अहं ब्रह्मास्मि',
      subtitleEn: 'Dissolve the contracted "small me" into the fearless wholeness of Being.',
      subtitleHi:
          'संकुचित अहंकार का विसर्जन और पूर्ण ब्रह्म-स्वरूप में अभय विश्राम।',
      subtitleNe:
          'सङ्कुचित अहङ्कारको विसर्जन र पूर्ण ब्रह्म-स्वरूपमा अभय विश्राम।',
      essenceEn: 'Ahaṁ Brahmāsmi is never an egoic boast—it is the surrender of the separate ego into the indivisible Whole where no "other" remains to fear.',
      essenceHi: '"अहं ब्रह्मास्मि" अहंकार का दम्भ नहीं, बल्कि क्षुद्र व्यक्ति-भाव का अनन्त पूर्ण में विसर्जन है—जहाँ भय का कारण द्वैत मिट जाता है।',
      essenceNe: '"अहं ब्रह्मास्मि" अहङ्कारको दम्भ होइन, सानो व्यक्ति-भावको अनन्त पूर्णमा विसर्जन हो—जहाँ डरको कारण द्वैत मेटिन्छ।',
      sourceInsightEn: 'Knowing Itself as "I am Brahman," It became the All; whoever realizes this becomes the Whole.',
      sourceInsightHi: 'स्वयं को "अहं ब्रह्मास्मि" जानकर वह सर्वस्वरूप हुआ; जो यह जानता है वह पूर्ण ही है।',
      sourceInsightNe: 'आफैँलाई "अहं ब्रह्मास्मि" जानेर ऊ सर्वस्वरूप भयो; जसले यो जान्दछ ऊ पूर्ण नै हो।',
      inquiryQuestionEn:
          'What boundary makes me feel small, and is that boundary real?',
      inquiryQuestionHi:
          'मुझे छोटा दिखाने वाली सीमा क्या है, और क्या वह सचमुच सत्य है?',
      inquiryQuestionNe:
          'मलाई सानो देखाउने सीमा के हो, र के त्यो साँच्चै सत्य छ?',
      experiencePromptEn:
          'How did contemplating Ahaṁ Brahmāsmi soften contraction or fear?',
      experiencePromptHi:
          '"अहं ब्रह्मास्मि" के मनन से भीतर का संकोच या भय कैसे पिघला?',
      experiencePromptNe:
          '"अहं ब्रह्मास्मि" को मननले भित्री सङ्कुचन वा डर कसरी पग्लियो?',
      steps: [
        SadhanaStep(
          titleEn: 'Notice Contraction',
          titleHi: 'संकोच का अवलोकन',
          titleNe: 'सङ्कुचनको अवलोकन',
          instructionEn: 'Feel where comparison or lack tightens the chest. See it as a habit.',
          instructionHi:
              'तुलना या अभाव से उठते खिंचाव को देखें—यह केवल एक पुरानी आदत है।',
          instructionNe: 'तुलना वा अभावले उठ्ने खुम्च्याइ हेर्नुहोस्—यो केवल पुरानो बानी हो।',
          inquiryEn: 'Who taught me to believe I was incomplete?',
          inquiryHi: 'मैंने स्वयं को अधूरा मानना कब से आरम्भ किया?',
          inquiryNe: 'मैले आफूलाई अपूरो ठान्न कहिलेदेखि थालेँ?',
          icon: Icons.compress_rounded,
        ),
        SadhanaStep(
          titleEn: 'Wave Into Ocean',
          titleHi: 'तरंग का सागर में लय',
          titleNe: 'छालको सागरमा लय',
          instructionEn: 'The wave is not the ocean by size, yet as water it is never separate.',
          instructionHi:
              'लहर आकार से सागर नहीं, पर जल-रूप में सागर से कभी अलग नहीं।',
          instructionNe:
              'छाल आकारले सागर होइन, तर जल-रूपमा सागरभन्दा कहिल्यै अलग छैन।',
          inquiryEn: 'In pure Consciousness, how am I separate from the Whole?',
          inquiryHi: 'शुद्ध चैतन्य रूप में मैं पूर्ण से अलग कैसे हूँ?',
          inquiryNe: 'शुद्ध चैतन्य रूपमा म पूर्णभन्दा अलग कसरी छु?',
          icon: Icons.water_outlined,
        ),
        SadhanaStep(
          titleEn: 'Fearless Non-Duality',
          titleHi: 'अद्वैत अभय',
          titleNe: 'अद्वैत अभय',
          instructionEn: 'Sense the same Being breathing here and across every living form.',
          instructionHi: 'यहाँ और समस्त प्राणियों में एक ही अखंड सत्ता का स्पन्दन अनुभव करें।',
          instructionNe: 'यहाँ र समस्त प्राणीमा एउटै अखण्ड सत्ताको स्पन्दन अनुभव गर्नुहोस्।',
          inquiryEn: 'Where there is no second, whom could one fear?',
          inquiryHi: 'जहाँ दूसरा कोई है ही नहीं, वहाँ भय किससे होगा?',
          inquiryNe: 'जहाँ दोस्रो कोही छैन, त्यहाँ कोसँग डर हुन्छ र?',
          icon: Icons.favorite_border_rounded,
        ),
        SadhanaStep(
          titleEn: 'Pūrṇa — Already Whole',
          titleHi: 'पूर्णम् में विश्राम',
          titleNe: 'पूर्णम्मा विश्राम',
          instructionEn: 'Sit quietly in effortless sufficiency. Nothing is missing from Being.',
          instructionHi: 'इस क्षण की सहज परिपूर्णता में ठहरें। सत्ता में कुछ भी अधूरा नहीं है।',
          instructionNe:
              'यस क्षणको सहज परिपूर्णतामा अडिनुहोस्। सत्तामा केही अपूरो छैन।',
          inquiryEn: 'Can I step into today from fullness rather than lack?',
          inquiryHi: 'क्या आज मैं अभाव नहीं, पूर्णता से जीवन में उतर सकता हूँ?',
          inquiryNe: 'के आज म अभाव होइन, पूर्णताबाट जीवनमा उत्रन सक्छु?',
          icon: Icons.circle_outlined,
        ),
      ],
    ),
    SadhanaPractice(
      id: 'tat_tvam_asi',
      category: SadhanaCategory.mahavakya,
      icon: Icons.grain_rounded,
      durationMinutes: 5,
      sourceVerseId: 'chandogya_6_8_7',
      sourceRefEn: 'Chāndogya Upaniṣad 6.8.7',
      sourceRefHi: 'छान्दोग्योपनिषद् ६.८.७',
      sourceRefNe: 'छान्दोग्योपनिषद् ६.८.७',
      titleEn: 'You Are That Subtle Essence',
      titleHi: 'तत्त्वमसि · महावाक्य मनन',
      titleNe: 'तत्त्वमसि · महावाक्य मनन',
      traditionTagEn: 'Sāmaveda Mahāvākya · Tat Tvam Asi',
      traditionTagHi: 'सामवेद महावाक्य · तत्त्वमसि',
      traditionTagNe: 'सामवेद महावाक्य · तत्त्वमसि',
      subtitleEn: 'Taste the invisible Reality pervading all things like salt dissolved in water.',
      subtitleHi:
          'जल में घुले लवण की भाँति सर्वत्र व्याप्त सूक्ष्म सत्य की पहचान।',
      subtitleNe:
          'पानीमा घुलिएको नुन झैँ सर्वत्र व्याप्त सूक्ष्म सत्यको पहिचान।',
      essenceEn: 'Uddālaka taught Śvetaketu that the subtle essence (Sat) invisibly pervades every form just as dissolved salt flavors every drop—and Tat Tvam Asi: You are That.',
      essenceHi: 'उद्दालक ने श्वेतकेतु को सिखाया कि जैसे घुला नमक अदृश्य रहकर हर बूँद में व्याप्त है, वैसे ही सूक्ष्म सत् सर्वत्र है—और "तत्त्वमसि", तुम वही हो।',
      essenceNe: 'उद्दालकले श्वेतकेतुलाई सिकाउनुभयो कि घुलिएको नुन अदृश्य रहेर हरेक थोपामा व्याप्त भए झैँ सूक्ष्म सत् सर्वत्र छ—"तत्त्वमसि", तिमी त्यही हौ।',
      sourceInsightEn: 'That finest essence is the Self of all this; That is Truth, That is Ātman—Tat Tvam Asi.',
      sourceInsightHi: 'वह सूक्ष्मतम तत्त्व ही सबका आत्मा है; वही सत्य है—हे श्वेतकेतो, तुम वही हो।',
      sourceInsightNe: 'त्यो सूक्ष्मतम तत्त्व नै सबैको आत्मा हो; त्यही सत्य हो—हे श्वेतकेतु, तिमी त्यही हौ।',
      inquiryQuestionEn:
          'What is the silent "Is-ness" shared by me and everything around me?',
      inquiryQuestionHi: 'मुझमें और समस्त जगत में एक समान व्याप्त वह शुद्ध "अस्तित्व" क्या है?',
      inquiryQuestionNe:
          'ममा र समस्त जगतमा समान व्याप्त त्यो शुद्ध "अस्तित्व" के हो?',
      experiencePromptEn:
          'What shifted as you contemplated Tat Tvam Asi in silence?',
      experiencePromptHi:
          'मौन में "तत्त्वमसि" का मनन करते समय दृष्टि में क्या बदला?',
      experiencePromptNe:
          'मौनमा "तत्त्वमसि" मनन गर्दा दृष्टिमा के परिवर्तन आयो?',
      steps: [
        SadhanaStep(
          titleEn: 'Shared Existence',
          titleHi: 'साझा अस्तित्व (सत्)',
          titleNe: 'साझा अस्तित्व (सत्)',
          instructionEn: 'Notice quietly: light is, breath is, awareness is—one seamless "Is-ness."',
          instructionHi: 'शांत देखें: प्रकाश है, श्वास है, चेतना है—सबमें एक ही "होना" व्याप्त है।',
          instructionNe: 'शान्त हेर्नुहोस्: उज्यालो छ, श्वास छ, चेतना छ—सबैमा एउटै "अस्तित्व" छ।',
          inquiryEn: 'Can any form exist apart from pure Existence?',
          inquiryHi: 'क्या मूल सत् से अलग किसी आकार का अस्तित्व सम्भव है?',
          inquiryNe: 'के मूल सत् बाहेक कुनै आकारको अस्तित्व सम्भव छ?',
          icon: Icons.opacity_outlined,
        ),
        SadhanaStep(
          titleEn: 'Salt in Water',
          titleHi: 'जल में घुला लवण',
          titleNe: 'पानीमा घुलिएको नुन',
          instructionEn: 'Unseen by the eye, dissolved salt pervades every sip. So does Awareness.',
          instructionHi: 'आँखों से अदृश्य घुला नमक हर घूँट में है—वैसे ही चैतन्य सर्वत्र है।',
          instructionNe: 'आँखाले नदेखिने घुलिएको नुन हरेक घुटमा छ—त्यसैगरी चैतन्य सर्वत्र छ।',
          inquiryEn: 'Why expect the eyes to see what is subtler than sight?',
          inquiryHi: 'जो दृष्टि से भी सूक्ष्म है, वह आँखों का विषय कैसे बनेगा?',
          inquiryNe: 'जो दृष्टिभन्दा सूक्ष्म छ, त्यो आँखाको विषय कसरी बन्ला?',
          icon: Icons.water_drop_outlined,
        ),
        SadhanaStep(
          titleEn: 'Release Limiting Frames',
          titleHi: 'उपाधि का त्याग',
          titleNe: 'उपाधिको त्याग',
          instructionEn: 'Set aside "faraway cosmic" and "tiny personal"—see the one Consciousness in both.',
          instructionHi: '"सुदूर परोक्ष" और "क्षुद्र देह" की सीमा हटाएँ—दोनों का चैतन्य एक है।',
          instructionNe: '"टाढाको परोक्ष" र "सानो देह" को सीमा हटाउनुहोस्—दुवैको चैतन्य एउटै हो।',
          inquiryEn: 'Does Awareness divide into mine and yours?',
          inquiryHi: 'क्या शुद्ध चेतना कभी तेरे-मेरे में बँटती है?',
          inquiryNe: 'के शुद्ध चेतना कहिल्यै तेरो-मेरोमा बाँडिन्छ र?',
          icon: Icons.compare_arrows_rounded,
        ),
        SadhanaStep(
          titleEn: 'Tat Tvam Asi',
          titleHi: 'तत्त्वमसि',
          titleNe: 'तत्त्वमसि',
          instructionEn: 'Let "You are That" settle silently in the heart as direct recognition.',
          instructionHi: '"तत्त्वमसि" को किसी सिद्धांत नहीं, प्रत्यक्ष पहचान के रूप में हृदय में उतरने दें।',
          instructionNe: '"तत्त्वमसि" लाई सिद्धान्त होइन, प्रत्यक्ष पहिचान भई हृदयमा उत्रन दिनुहोस्।',
          inquiryEn: 'What remains to seek when you already are That?',
          inquiryHi: 'जब आप स्वयं वही हैं, तब और क्या खोजना शेष है?',
          inquiryNe: 'जब तपाईं आफैँ त्यही हुनुहुन्छ, तब के खोज्न बाँकी छ?',
          icon: Icons.self_improvement_rounded,
        ),
      ],
    ),
    SadhanaPractice(
      id: 'ayam_atma_brahma',
      category: SadhanaCategory.mahavakya,
      icon: Icons.radio_button_checked_rounded,
      durationMinutes: 5,
      sourceVerseId: 'mandukya_2',
      sourceRefEn: 'Māṇḍūkya Upaniṣad 2',
      sourceRefHi: 'माण्डूक्योपनिषद् २',
      sourceRefNe: 'माण्डूक्योपनिषद् २',
      titleEn: 'This Very Self Is Brahman',
      titleHi: 'अयमात्मा ब्रह्म · प्रत्यक्ष बोध',
      titleNe: 'अयमात्मा ब्रह्म · प्रत्यक्ष बोध',
      traditionTagEn: 'Atharvaveda Mahāvākya · Ayam Ātmā Brahma',
      traditionTagHi: 'अथर्ववेद महावाक्य · अयमात्मा ब्रह्म',
      traditionTagNe: 'अथर्ववेद महावाक्य · अयमात्मा ब्रह्म',
      subtitleEn: 'Verify directly that "This Self" right here requires zero journey to reach.',
      subtitleHi:
          'कहीं बाहर गए बिना यहीं-अभी "अयम् आत्मा" की प्रत्यक्ष पूर्णता।',
      subtitleNe: 'कतै बाहिर नगई यहीँ-अहिले "अयम् आत्मा" को प्रत्यक्ष पूर्णता।',
      essenceEn: 'Māṇḍūkya points directly to present experience: Ayam Ātmā Brahma—THIS immediate Self, closer than breath, is already the Infinite.',
      essenceHi: 'माण्डूक्य प्रत्यक्ष संकेत करता है: "अयम् आत्मा ब्रह्म"—श्वास से भी निकट यह वर्तमान आत्मा ही पूर्ण ब्रह्म है।',
      essenceNe: 'माण्डूक्यले प्रत्यक्ष औँल्याउँछ: "अयम् आत्मा ब्रह्म"—श्वासभन्दा नजिक यो वर्तमान आत्मा नै पूर्ण ब्रह्म हो।',
      sourceInsightEn:
          'All this is verily Brahman; this very Self (Ayam Ātmā) is Brahman.',
      sourceInsightHi:
          'यह सब निश्चय ही ब्रह्म है; यह प्रत्यक्ष आत्मा ही ब्रह्म है।',
      sourceInsightNe:
          'यो सब निश्चय नै ब्रह्म हो; यो प्रत्यक्ष आत्मा नै ब्रह्म हो।',
      inquiryQuestionEn: 'What is so immediate right now that I cannot take one step away from it?',
      inquiryQuestionHi: 'अभी क्या इतना निकट और प्रत्यक्ष है जिससे एक कदम भी दूर नहीं जाया जा सकता?',
      inquiryQuestionNe:
          'अहिले के यति नजिक र प्रत्यक्ष छ जसबाट एक पाइला टाढा जान सकिँदैन?',
      experiencePromptEn:
          'What shifted when you stopped postponing stillness into the future?',
      experiencePromptHi:
          'शांति को भविष्य पर टालना छोड़ "अभी" में देखने से क्या बदला?',
      experiencePromptNe:
          'शान्तिलाई भविष्यमा सार्न छाडेर "अहिले" मा हेर्दा के बदलियो?',
      steps: [
        SadhanaStep(
          titleEn: 'End Postponement',
          titleHi: 'टालमटोल का विराम',
          titleNe: 'सार्ने बानीको विराम',
          instructionEn: 'Notice the habit of placing peace in tomorrow. Bring attention wholly to now.',
          instructionHi: 'शांति को कल पर टालने की आदत देखें। ध्यान को पूर्णतः अभी में लाएँ।',
          instructionNe: 'शान्तिलाई भोलिमा सार्ने बानी हेर्नुहोस्। ध्यानलाई पूर्णतः अहिलेमा ल्याउनुहोस्।',
          inquiryEn: 'Can Reality ever be absent from this present moment?',
          inquiryHi: 'क्या सत्य कभी वर्तमान क्षण से अनुपस्थित हो सकता है?',
          inquiryNe: 'के सत्य कहिल्यै वर्तमान क्षणबाट अनुपस्थित हुन सक्छ?',
          icon: Icons.schedule_outlined,
        ),
        SadhanaStep(
          titleEn: 'Point to "This"',
          titleHi: '"अयम्" का प्रत्यक्ष भान',
          titleNe: '"अयम्" को प्रत्यक्ष बोध',
          instructionEn: 'Sense "Ayam"—this intimate, self-evident awareness prior to any thought.',
          instructionHi: '"अयम्" अर्थात् हर विचार से पहले चमकती इस आत्मीय उपस्थिति को अनुभव करें।',
          instructionNe: '"अयम्" अर्थात् हरेक विचारअघि चम्किने यो आत्मीय उपस्थिति अनुभव गर्नुहोस्।',
          inquiryEn: 'How far is the journey to what I already am?',
          inquiryHi: 'जो मैं पहले से हूँ, वहाँ तक जाने की दूरी कितनी है?',
          inquiryNe: 'जो म पहिलेदेखि नै हुँ, त्यहाँ पुग्ने दूरी कति छ र?',
          icon: Icons.my_location_rounded,
        ),
        SadhanaStep(
          titleEn: 'All Is Included',
          titleHi: 'सर्वं खल्विदं ब्रह्म',
          titleNe: 'सर्वं खल्विदं ब्रह्म',
          instructionEn: 'Include every sound, breath, and sensation within one undivided presence.',
          instructionHi: 'प्रत्येक ध्वनि, श्वास और संवेदना को उसी एक अखण्ड उपस्थिति में समाहित जानें।',
          instructionNe: 'प्रत्येक ध्वनि, श्वास र संवेदनालाई त्यही अखण्ड उपस्थितिमा समेटिएको जान्नुहोस्।',
          inquiryEn: 'Is anything standing outside the Whole right now?',
          inquiryHi: 'क्या अभी कोई भी वस्तु उस पूर्ण से बाहर खड़ी है?',
          inquiryNe: 'के अहिले कुनै कुरा त्यो पूर्णभन्दा बाहिर छ र?',
          icon: Icons.workspaces_outline,
        ),
        SadhanaStep(
          titleEn: 'Immediate Rest',
          titleHi: 'सहज अपरोक्ष विश्राम',
          titleNe: 'सहज अपरोक्ष विश्राम',
          instructionEn: 'Relinquish the strained seeker posture. Rest simply as open Presence.',
          instructionHi: 'खोजने का तनाव छोड़ दें। यहाँ उपस्थित खुली चेतना में सहज विश्राम करें।',
          instructionNe: 'खोज्ने तनाव छोड्नुहोस्। यहाँ उपस्थित खुला चेतनामा सहज विश्राम गर्नुहोस्।',
          inquiryEn: 'What shines effortlessly when seeking stops?',
          inquiryHi: 'खोज रुकते ही क्या सहज रूप से प्रकाशित है?',
          inquiryNe: 'खोज रोकिनासाथ के सहज रूपले प्रकाशित छ?',
          icon: Icons.spa_outlined,
        ),
      ],
    ),
    SadhanaPractice(
      id: 'ishavasya_vision',
      category: SadhanaCategory.mahavakya,
      icon: Icons.home_outlined,
      durationMinutes: 5,
      sourceVerseId: 'isha_1',
      sourceRefEn: 'Īśāvāsya Upaniṣad 1',
      sourceRefHi: 'ईशावास्योपनिषद् १',
      sourceRefNe: 'ईशावास्योपनिषद् १',
      titleEn: 'Seeing the Sacred Everywhere',
      titleHi: 'ईशावास्य दृष्टि साधना',
      titleNe: 'ईशावास्य दृष्टि साधना',
      traditionTagEn: 'Īśāvāsya Upaniṣad · Īśāvāsya-Dṛṣṭi',
      traditionTagHi: 'ईशावास्य उपनिषद् · सर्वत्र ईश-दर्शन',
      traditionTagNe: 'ईशावास्य उपनिषद् · सर्वत्र ईश-दर्शन',
      subtitleEn: 'Envelop every moving thing in sacred presence, enjoying life without clinging.',
      subtitleHi:
          'चराचर जगत को ईश्वर से आच्छादित देख त्यागपूर्वक सहज आनन्द लें।',
      subtitleNe:
          'चराचर जगतलाई ईश्वरले व्याप्त देखी त्यागपूर्वक सहज आनन्द लिनुहोस्।',
      essenceEn: 'Īśāvāsya Upaniṣad sanctifies everyday life in one verse: all that moves in this moving world is pervaded by the Divine—receive life gratefully without possessive grasping.',
      essenceHi: 'ईशावास्योपनिषद् का प्रथम मन्त्र जीवन को पावन बना देता है: इस गतिशील जगत में सब कुछ ईश्वर से ओतप्रोत है—अतः पकड़ छोड़कर कृतज्ञ भाव से जिएँ।',
      essenceNe: 'ईशावास्योपनिषद्को पहिलो मन्त्रले जीवनलाई पावन बनाउँछ: यस गतिशील जगतमा सब ईश्वरले व्याप्त छ—पकड छोडेर कृतज्ञ भई जिउनुहोस्।',
      sourceInsightEn: 'All that moves in this universe is pervaded by the Lord; enjoy through renunciation, covet nothing.',
      sourceInsightHi: 'इस जगत् में जो कुछ है सब ईश्वर से व्याप्त है; त्यागपूर्वक भोग करो, लोभ मत करो।',
      sourceInsightNe:
          'यस जगत्मा जे छ सब ईश्वरले व्याप्त छ; त्यागपूर्वक उपभोग गर, लोभ नगर।',
      inquiryQuestionEn: 'How do I meet this room and day if everything is pervaded by the Sacred?',
      inquiryQuestionHi:
          'यदि सब कुछ ईश्वर से ओतप्रोत है, तो इस क्षण से मेरा संबंध कैसा होगा?',
      inquiryQuestionNe:
          'यदि सबै ईश्वरले व्याप्त छ भने, यस क्षणसँग मेरो सम्बन्ध कस्तो होला?',
      experiencePromptEn:
          'What ordinary sight or task felt sacred during this contemplation?',
      experiencePromptHi:
          'ईशावास्य दृष्टि में कौन-सा साधारण दृश्य या कर्म पावन लगा?',
      experiencePromptNe:
          'ईशावास्य दृष्टिमा कुन साधारण दृश्य वा कर्म पवित्र लाग्यो?',
      steps: [
        SadhanaStep(
          titleEn: 'Soft Sacred Gaze',
          titleHi: 'पावन दृष्टि',
          titleNe: 'पावन दृष्टि',
          instructionEn: 'Look gently at light, air, and room around you as pervaded by One Presence.',
          instructionHi: 'आसपास के प्रकाश, वायु और कक्ष को एक ही पावन सत्ता से व्याप्त देखें।',
          instructionNe: 'वरपरको उज्यालो, हावा र कोठालाई एउटै पावन सत्ताले व्याप्त हेर्नुहोस्।',
          inquiryEn: 'Is any corner of life excluded from the Sacred?',
          inquiryHi: 'क्या जीवन का कोई भी कोना उस सत्ता से रिक्त है?',
          inquiryNe: 'के जीवनको कुनै कुना त्यो सत्ताबाट खाली छ र?',
          icon: Icons.visibility_outlined,
        ),
        SadhanaStep(
          titleEn: 'Joy in Open Hands',
          titleHi: 'त्याग में आनन्द',
          titleNe: 'त्यागमा आनन्द',
          instructionEn: 'Unclench tight ownership over plans, things, and roles. Hold life as a steward.',
          instructionHi: 'वस्तुओं और योजनाओं पर स्वामित्व की मुट्ठी खोलें; न्यासी बनकर रहें।',
          instructionNe: 'वस्तु र योजनामाथिको स्वामित्वको मुट्ठी खोल्नुहोस्; संरक्षक झैँ रहनुहोस्।',
          inquiryEn:
              'Why do open hands receive deeper joy than grasping fists?',
          inquiryHi: 'खुली हथेलियों में बँधी मुट्ठी से अधिक आनंद क्यों है?',
          inquiryNe:
              'खुला हत्केलामा कस्सिएको मुट्ठीभन्दा गहिरो आनन्द किन हुन्छ?',
          icon: Icons.volunteer_activism_outlined,
        ),
        SadhanaStep(
          titleEn: 'Release Comparison',
          titleHi: 'लोभ और तुलना का त्याग',
          titleNe: 'लोभ र तुलनाको त्याग',
          instructionEn: 'Let envy and restlessness soften in the gratitude of enoughness.',
          instructionHi:
              'तुलना और अधीरता को कृतज्ञता की शांत पूर्णता में पिघलने दें।',
          instructionNe:
              'तुलना र अधैर्यलाई कृतज्ञताको शान्त पूर्णतामा पग्लिन दिनुहोस्।',
          inquiryEn: 'What could be lacking where the Infinite indwells?',
          inquiryHi: 'जहाँ अनन्त स्वयं विराजे हों, वहाँ किस बात का अभाव?',
          inquiryNe: 'जहाँ अनन्त स्वयं विराजमान छन्, त्यहाँ केको अभाव?',
          icon: Icons.cleaning_services_outlined,
        ),
        SadhanaStep(
          titleEn: 'Living Sanctuary',
          titleHi: 'जीवन्त देवालय',
          titleNe: 'जीवन्त देवालय',
          instructionEn: 'Prepare to enter your next ordinary task as if stepping into a temple.',
          instructionHi: 'अपने अगले साधारण कार्य में देवालय की भाँति आदरपूर्वक प्रवेश करें।',
          instructionNe: 'आफ्नो अर्को साधारण काममा मन्दिरभित्र पसे झैँ आदरपूर्वक प्रवेश गर्नुहोस्।',
          inquiryEn: 'How gently would I move knowing this moment is sacred?',
          inquiryHi: 'इस क्षण को पावन जानकर मेरा आचरण कितना कोमल होगा?',
          inquiryNe: 'यो क्षण पवित्र छ भनी जान्दा मेरो व्यवहार कति कोमल होला?',
          icon: Icons.temple_hindu_outlined,
        ),
      ],
    ),

    // =========================================================================
    // CATEGORY 4: KARMA-YOGA · LIVING INQUIRY IN ACTION
    // =========================================================================
    SadhanaPractice(
      id: 'samatva_karma',
      category: SadhanaCategory.karma,
      icon: Icons.balance_outlined,
      durationMinutes: 5,
      sourceVerseId: 'gita_2_47',
      sourceRefEn: 'Bhagavad Gītā 2.47–48',
      sourceRefHi: 'श्रीमद्भगवद्गीता २.४७–४८',
      sourceRefNe: 'श्रीमद्भगवद्गीता २.४७–४८',
      titleEn: 'Action Without Outcome Anxiety',
      titleHi: 'निष्काम कर्म एवं समत्व',
      titleNe: 'निष्काम कर्म र समत्व',
      traditionTagEn: 'Bhagavad Gītā · Niṣkāma Karma',
      traditionTagHi: 'भगवद्गीता · समत्व योग',
      traditionTagNe: 'भगवद्गीता · समत्व योग',
      subtitleEn: 'Bring wholehearted care to present action while releasing anxiety over fruit.',
      subtitleHi:
          'फल की व्यग्रता छोड़कर वर्तमान कर्तव्य में पूर्ण निष्ठा और समत्व।',
      subtitleNe: 'फलको छटपटी छोडेर वर्तमान कर्तव्यमा पूर्ण निष्ठा र समत्व।',
      essenceEn: 'Stress rarely comes from work itself—it comes from grasping future results while acting now. Karma-Yoga unites wholehearted care with serene inner balance (Samatva).',
      essenceHi: 'थकान कर्म से नहीं, भविष्य के फल को नियंत्रित करने की व्यग्रता से आती है। कर्मयोग वर्तमान प्रयत्न में पूर्ण प्रेम और परिणाम में समत्व जगाता है।',
      essenceNe: 'थकान कामले होइन, भविष्यको फल नियन्त्रण गर्ने छटपटीले आउँछ। कर्मयोगले प्रयत्नमा निष्ठा र परिणाममा समत्व जगाउँछ।',
      sourceInsightEn: 'Your right is to action alone, never to its fruits; established in Yoga, act with evenness of mind.',
      sourceInsightHi: 'तुम्हारा अधिकार कर्म में ही है, फलों में कदापि नहीं; समभाव में स्थित होकर कर्म करो।',
      sourceInsightNe: 'तिम्रो अधिकार कर्ममा मात्र छ, फलमा कहिल्यै होइन; समभावमा रहेर कर्म गर।',
      inquiryQuestionEn: 'Which task today deserves full care without bargaining for applause?',
      inquiryQuestionHi:
          'आज कौन-सा कार्य फल की सौदेबाजी के बिना पूर्ण निष्ठा माँग रहा है?',
      inquiryQuestionNe:
          'आज कुन कामले फलको सौदाबाजीबिना पूर्ण निष्ठा मागिरहेको छ?',
      experiencePromptEn: 'How did separating effort from outcome-anxiety change your steadiness?',
      experiencePromptHi:
          'प्रयत्न को फल-चिन्ता से अलग करने पर मन में कैसी स्थिरता आई?',
      experiencePromptNe:
          'प्रयत्नलाई फल-चिन्ताबाट अलग गर्दा मनमा कस्तो स्थिरता आयो?',
      steps: [
        SadhanaStep(
          titleEn: 'Name One Duty',
          titleHi: 'एक कर्तव्य चुनें',
          titleNe: 'एउटा कर्तव्य रोज्नुहोस्',
          instructionEn: 'Bring to mind one concrete responsibility awaiting your care today.',
          instructionHi: 'आज के किसी एक निश्चित कार्य या उत्तरदायित्व को शांत मन में लाएँ।',
          instructionNe:
              'आजको कुनै एक निश्चित काम वा जिम्मेवारी शान्त मनमा ल्याउनुहोस्।',
          inquiryEn: 'Where has future worry been clouding present care?',
          inquiryHi:
              'भविष्य की चिन्ता कहाँ वर्तमान एकाग्रता को धुँधला कर रही है?',
          inquiryNe: 'भविष्यको चिन्ताले कहाँ वर्तमान एकाग्रता धमिल्याइरहेको छ?',
          icon: Icons.task_alt_rounded,
        ),
        SadhanaStep(
          titleEn: 'Surrender the Verdict',
          titleHi: 'फल का समर्पण',
          titleNe: 'फलको समर्पण',
          instructionEn: 'Outcomes rest on countless unseen factors. Release the verdict before starting.',
          instructionHi: 'परिणाम अनगिनत कारणों के अधीन है। आरम्भ से पूर्व ही फल समर्पित कर दें।',
          instructionNe: 'परिणाम अनगिन्ती कारणमा निर्भर छ। सुरु गर्नुअघि नै फल समर्पण गर्नुहोस्।',
          inquiryEn: 'Is the result mine to command, or only sincere effort?',
          inquiryHi: 'मेरे हाथ में परिणाम है, या केवल सच्चा प्रयत्न?',
          inquiryNe: 'मेरो हातमा नतिजा छ, कि केवल साँचो प्रयत्न?',
          icon: Icons.air_rounded,
        ),
        SadhanaStep(
          titleEn: 'Undivided Care',
          titleHi: 'निर्मल तन्मयता',
          titleNe: 'निर्मल तन्मयता',
          instructionEn: 'Feel how clear and light attention becomes when stripped of result-fear.',
          instructionHi:
              'फल का भय हटते ही ध्यान की स्वच्छता और हल्केपन को अनुभव करें।',
          instructionNe:
              'फलको डर हट्नासाथ ध्यानको स्वच्छता र हलुकापन अनुभव गर्नुहोस्।',
          inquiryEn:
              'How pure is work when no longer treated as a transaction?',
          inquiryHi: 'जब कर्म सौदा न रहे, तो वह कितना शांत हो जाता है?',
          inquiryNe: 'जब कर्म सौदा नरहन्छ, तब त्यो कति शान्त हुन्छ?',
          icon: Icons.auto_awesome_outlined,
        ),
        SadhanaStep(
          titleEn: 'Samatva — Evenness',
          titleHi: 'समत्व में विश्राम',
          titleNe: 'समत्वमा विश्राम',
          instructionEn: 'Meet praise, silence, or correction with the same unshaken inner poise.',
          instructionHi: 'प्रशंसा मिले या सुधार, दोनों को समान आन्तरिक संतुलन से स्वीकारें।',
          instructionNe: 'प्रशंसा मिलोस् वा सुधार, दुवैलाई समान आन्तरिक सन्तुलनले स्वीकार्नुहोस्।',
          inquiryEn: 'Does outer outcome ever alter inner Awareness?',
          inquiryHi: 'क्या बाहरी परिणाम भीतरी साक्षी को बदल सकता है?',
          inquiryNe: 'के बाहिरी परिणामले भित्री साक्षीलाई बदल्न सक्छ?',
          icon: Icons.balance_outlined,
        ),
      ],
    ),
    SadhanaPractice(
      id: 'akartritva',
      category: SadhanaCategory.karma,
      icon: Icons.waves_rounded,
      durationMinutes: 5,
      sourceVerseId: 'gita_3_27',
      sourceRefEn: 'Bhagavad Gītā 3.27',
      sourceRefHi: 'श्रीमद्भगवद्गीता ३.२७',
      sourceRefNe: 'श्रीमद्भगवद्गीता ३.२७',
      titleEn: 'Non-Doership Amid Activity',
      titleHi: 'अकर्तृत्व विवेक साधना',
      titleNe: 'अकर्तृत्व विवेक साधना',
      traditionTagEn: 'Bhagavad Gītā · Akartṛtva-Viveka',
      traditionTagHi: 'भगवद्गीता · अकर्तृत्व बोध',
      traditionTagNe: 'भगवद्गीता · अकर्तृत्व बोध',
      subtitleEn: 'Watch body and mind move by nature’s forces while Awareness remains unentangled.',
      subtitleHi:
          'प्रकृति के गुणों को कार्य करते देख स्वयं को असङ्ग साक्षी जानें।',
      subtitleNe:
          'प्रकृतिका गुणले काम गरेको देखी आफूलाई असङ्ग साक्षी चिन्नुहोस्।',
      essenceEn: 'Weariness springs less from action than from the heavy claim "I alone carry everything." Gītā 3.27 reveals that nature moves all instruments while Awareness effortlessly illumines.',
      essenceHi: 'थकान श्रम से नहीं, "सब मैं ही कर रहा हूँ" के भारी कर्तृत्व-भार से आती है। गीता ३.२७ दिखाती है कि प्रकृति क्रिया करती है और आत्मा शांत प्रकाश है।',
      essenceNe: 'थकान श्रमले होइन, "सब मैले नै गर्दैछु" भन्ने कर्तृत्व-बोझले आउँछ। गीता ३.२७ ले देखाउँछ कि प्रकृतिले क्रिया गर्छ र आत्मा शान्त प्रकाश हो।',
      sourceInsightEn: 'All actions are wrought everywhere by the Guṇas of nature; deluded by ego, one thinks "I am the doer."',
      sourceInsightHi: 'सम्पूर्ण कर्म प्रकृति के गुणों द्वारा होते हैं; अहंकार-विमूढ़ व्यक्ति स्वयं को कर्ता मान लेता है।',
      sourceInsightNe: 'सम्पूर्ण कर्म प्रकृतिका गुणद्वारा हुन्छन्; अहङ्कारले मोहित व्यक्तिले आफूलाई कर्ता ठान्छ।',
      inquiryQuestionEn: 'Does Awareness strain to beat the heart—or does nature move inside stillness?',
      inquiryQuestionHi: 'क्या हृदय धड़काने में चेतना श्रम करती है, या प्रकृति मौन में सहज गतिमान है?',
      inquiryQuestionNe:
          'के मुटु धड्काउन चेतनाले श्रम गर्छ, कि प्रकृति मौनमा स्वतः गतिमान छ?',
      experiencePromptEn: 'What lightened inside when you loosened the heavy sense of doership?',
      experiencePromptHi:
          'कर्तृत्व का भारी अभिमान ढीला छोड़ने पर भीतर क्या हल्का हुआ?',
      experiencePromptNe:
          'कर्तृत्वको भारी अभिमान खुकुलो पार्दा भित्र के हलुका भयो?',
      steps: [
        SadhanaStep(
          titleEn: 'Effortless Life',
          titleHi: 'स्वतः चलती प्राण-क्रिया',
          titleNe: 'स्वतः चल्ने प्राण-क्रिया',
          instructionEn: 'Notice breath, pulse, and hearing happening without egoic command.',
          instructionHi: 'देखें कि श्वास, धड़कन और श्रवण अहंकार के आदेश के बिना चल रहे हैं।',
          instructionNe: 'हेर्नुहोस् श्वास, धड्कन र श्रवण अहङ्कारको आदेशबिना चलिरहेका छन्।',
          inquiryEn:
              'Who conducts ninety-nine percent of my life effortlessly?',
          inquiryHi:
              'जीवन का निन्यानबे प्रतिशत प्रवाह बिना मेरे आदेश कौन चलाता है?',
          inquiryNe: 'जीवनको उनान्सय प्रतिशत प्रवाह मेरो आदेशबिना कसले चलाउँछ?',
          icon: Icons.favorite_outline_rounded,
        ),
        SadhanaStep(
          titleEn: 'Sunlight on the River',
          titleHi: 'नदी पर सूर्य-प्रकाश',
          titleNe: 'नदीमाथि घामको उज्यालो',
          instructionEn: 'Watch breath and sensation move inside stillness like a river under sunlight.',
          instructionHi:
              'शांत चेतना में श्वास और संवेदना को धूप में बहती नदी सा देखें।',
          instructionNe: 'शान्त चेतनामा श्वास र संवेदनालाई घाममा बग्ने नदी झैँ हेर्नुहोस्।',
          inquiryEn: 'Does sunlight labor when the river flows?',
          inquiryHi: 'नदी के बहने से क्या सूर्य के प्रकाश को श्रम होता है?',
          inquiryNe: 'नदी बग्दा के घामको उज्यालोलाई थकान हुन्छ र?',
          icon: Icons.pan_tool_alt_outlined,
        ),
        SadhanaStep(
          titleEn: 'The Late Ego-Claim',
          titleHi: 'अहम् का पश्चात् दावा',
          titleNe: 'अहम्को पछाडिको दाबी',
          instructionEn: 'See how "I did this" arrives after action as just another passing thought.',
          instructionHi: 'देखें कि "मैंने किया" यह दावा क्रिया के बाद उठने वाला एक विचार मात्र है।',
          instructionNe: 'हेर्नुहोस् "मैले गरेँ" भन्ने दाबी क्रियापछि उठ्ने विचार मात्र हो।',
          inquiryEn: 'Can skillful action flow without heavy ego-ownership?',
          inquiryHi: 'क्या कर्तापन के बोझ के बिना कर्म और कुशल नहीं होता?',
          inquiryNe: 'के कर्तापनको बोझबिना कर्म अझ कुशल हुँदैन र?',
          icon: Icons.psychology_outlined,
        ),
        SadhanaStep(
          titleEn: 'Clear Instrument',
          titleHi: 'निर्मल निमित्त',
          titleNe: 'निर्मल निमित्त',
          instructionEn: 'Move like a hollow bamboo flute—attentive, responsive, inwardly unburdened.',
          instructionHi: 'बँसुरी की भाँति सहज निमित्त बनें—सजग और सक्रिय, पर भीतर से निर्भार।',
          instructionNe: 'बाँसुरी झैँ सहज निमित्त बन्नुहोस्—सजग र सक्रिय, तर भित्रबाट निर्भार।',
          inquiryEn: 'How light is duty when the ego steps aside?',
          inquiryHi: 'अहम् के हटते ही कर्तव्य कितना हल्का हो जाता है?',
          inquiryNe: 'अहम् पन्छिँदा कर्तव्य कति हलुका हुन्छ?',
          icon: Icons.wind_power_outlined,
        ),
      ],
    ),
    SadhanaPractice(
      id: 'brahmarpana',
      category: SadhanaCategory.karma,
      icon: Icons.local_dining_outlined,
      durationMinutes: 3,
      sourceVerseId: 'gita_9_27',
      sourceRefEn: 'Bhagavad Gītā 9.27',
      sourceRefHi: 'श्रीमद्भगवद्गीता ९.२७',
      sourceRefNe: 'श्रीमद्भगवद्गीता ९.२७',
      titleEn: 'Every Act as Sacred Offering',
      titleHi: 'ब्रह्मार्पण · समर्पण साधना',
      titleNe: 'ब्रह्मार्पण · समर्पण साधना',
      traditionTagEn: 'Bhagavad Gītā · Yajña-Bhāva',
      traditionTagHi: 'भगवद्गीता · ईश्वरार्पण भाव',
      traditionTagNe: 'भगवद्गीता · ईश्वरार्पण भाव',
      subtitleEn: 'Consecrate eating, working, speaking, and resting as quiet offerings.',
      subtitleHi: 'भोजन, संवाद, कार्य और विश्राम को मौन यज्ञ-अर्पण बनाना।',
      subtitleNe: 'भोजन, संवाद, कार्य र विश्रामलाई मौन यज्ञ-अर्पण बनाउनु।',
      essenceEn: 'Sādhana does not end when you rise from your seat. Gītā 9.27 turns the whole day into contemplation by offering every ordinary act to the Indwelling One.',
      essenceHi: 'साधना आसन छोड़ने पर समाप्त नहीं होती। गीता ९.२७ प्रत्येक साधारण कर्म को अन्तर्यामी ईश्वर को अर्पित कर पूरे दिन को साधना बना देती है।',
      essenceNe: 'साधना आसन छोड्दा सकिँदैन। गीता ९.२७ ले हरेक साधारण कर्मलाई अन्तर्यामी ईश्वरमा अर्पण गरी दिनलाई नै साधना बनाउँछ।',
      sourceInsightEn: 'Whatever you do, eat, offer, give, or endure—offer all of it unto Me.',
      sourceInsightHi:
          'तुम जो करते हो, खाते हो, दान या तप करते हो—वह सब मुझे अर्पण कर दो।',
      sourceInsightNe:
          'तिमी जे गर्छौ, खान्छौ, दान वा तप गर्छौ—त्यो सब मलाई अर्पण गर।',
      inquiryQuestionEn:
          'How does an ordinary task transform when done as a quiet offering?',
      inquiryQuestionHi:
          'अर्पण-भाव जुड़ते ही एक साधारण कार्य का स्वरूप कैसे बदल जाता है?',
      inquiryQuestionNe:
          'अर्पण-भाव जोडिनासाथ साधारण कामको स्वरूप कसरी बदलिन्छ?',
      experiencePromptEn:
          'Which everyday action did you turn into an offering today?',
      experiencePromptHi: 'आज आपने किस दैनिक कर्म को अर्पण-भाव से निभाया?',
      experiencePromptNe:
          'आज तपाईंले कुन दैनिक कर्मलाई अर्पण-भावले निभाउनुभयो?',
      steps: [
        SadhanaStep(
          titleEn: 'Sacred Pause',
          titleHi: 'सजग विराम',
          titleNe: 'सजग विराम',
          instructionEn: 'Pause for one conscious breath before your next meal, message, or task.',
          instructionHi:
              'अगले भोजन, संवाद या कार्य से पूर्व एक सजग श्वास के लिए रुकें।',
          instructionNe:
              'अर्को भोजन, संवाद वा कामअघि एक सजग श्वाससम्म रोकिनुहोस्।',
          inquiryEn: 'Am I moving mechanically, or entering with presence?',
          inquiryHi: 'मैं यंत्रवत् चल रहा हूँ या सजग उपस्थिति से?',
          inquiryNe: 'म यन्त्रवत् चलिरहेछु कि सजग उपस्थितिले?',
          icon: Icons.pause_circle_outline_rounded,
        ),
        SadhanaStep(
          titleEn: 'Idaṁ Na Mama',
          titleHi: 'इदं न मम',
          titleNe: 'इदं न मम',
          instructionEn: 'Dedicate inwardly: "This action and its fruit belong to the Whole, not ego."',
          instructionHi: 'भीतर समर्पित करें: "यह कर्म और फल पूर्ण को अर्पित है, अहम् को नहीं।"',
          instructionNe: 'भित्रै अर्पण गर्नुहोस्: "यो कर्म र फल पूर्णमा अर्पित छ, अहम्लाई होइन।"',
          inquiryEn: 'Does offering diminish joy, or make it luminous?',
          inquiryHi: 'क्या समर्पण आनंद घटाता है, या उसे निर्मल बनाता है?',
          inquiryNe: 'के समर्पणले आनन्द घटाउँछ, कि निर्मल बनाउँछ?',
          icon: Icons.spa_outlined,
        ),
        SadhanaStep(
          titleEn: 'Wholehearted Grace',
          titleHi: 'प्रेमपूर्ण कौशल',
          titleNe: 'प्रेमपूर्ण कौशल',
          instructionEn: 'Perform the smallest act cleanly and gently, as flowers laid on an altar.',
          instructionHi: 'छोटे से छोटे कार्य को वेदी पर रखे पुष्प की भाँति स्वच्छता से करें।',
          instructionNe: 'सानो कामलाई पनि वेदीमा चढाएको फूल झैँ स्वच्छ र प्रेमले गर्नुहोस्।',
          inquiryEn: 'How carefully do I act when care itself is the offering?',
          inquiryHi: 'जब सजगता ही पूजा हो, तो कर्म कितना सुंदर होता है?',
          inquiryNe: 'जब सजगता नै पूजा हो, तब कर्म कति सुन्दर हुन्छ?',
          icon: Icons.volunteer_activism_outlined,
        ),
        SadhanaStep(
          titleEn: 'Clean Release',
          titleHi: 'निर्मल विसर्जन',
          titleNe: 'निर्मल विसर्जन',
          instructionEn: 'When finished, let the act go completely—without pride or replay.',
          instructionHi:
              'कार्य पूर्ण होते ही गर्व या ग्लानि के बिना उसे शांत विदा दें।',
          instructionNe:
              'काम सकिएपछि गर्व वा ग्लानिबिना त्यसलाई शान्त बिदा दिनुहोस्।',
          inquiryEn: 'Can this hour end leaving the heart unburdened?',
          inquiryHi: 'क्या हर कार्य हृदय को हल्का छोड़कर पूर्ण हो सकता है?',
          inquiryNe: 'के हरेक कामले हृदयलाई हलुका छाडेर पूर्णता पाउन सक्छ?',
          icon: Icons.check_circle_outline_rounded,
        ),
      ],
    ),
    SadhanaPractice(
      id: 'titiksha_equanimity',
      category: SadhanaCategory.karma,
      icon: Icons.thermostat_outlined,
      durationMinutes: 5,
      sourceVerseId: 'gita_2_14',
      sourceRefEn: 'Bhagavad Gītā 2.14',
      sourceRefHi: 'श्रीमद्भगवद्गीता २.१४',
      sourceRefNe: 'श्रीमद्भगवद्गीता २.१४',
      titleEn: 'Enduring Passing Weather (Titikṣā)',
      titleHi: 'तितिक्षा · द्वन्द्व-समता',
      titleNe: 'तितिक्षा · द्वन्द्व-समता',
      traditionTagEn: 'Bhagavad Gītā · Titikṣā',
      traditionTagHi: 'भगवद्गीता · तितिक्षा अभ्यास',
      traditionTagNe: 'भगवद्गीता · तितिक्षा अभ्यास',
      subtitleEn: 'Meet comfort and friction, praise and delay as brief seasons passing by.',
      subtitleHi:
          'सुख-दुःख और अनुकूल-प्रतिकूल को बदलते मौसम सा शांत धैर्य से सहना।',
      subtitleNe:
          'सुख-दुःख र अनुकूल-प्रतिकूललाई बदलिँदो मौसम झैँ धैर्यले सहनु।',
      essenceEn: 'Sensory contacts (Mātrā-sparśa) have a beginning and an end. Titikṣā is the quiet dignity that lets discomfort pass without complaint or reactivity.',
      essenceHi: 'इन्द्रिय-स्पर्श आदि और अन्त वाले हैं। बिना शिकायत या उग्र प्रतिक्रिया के प्रतिकूलता को शांत गरिमा से गुजरने देना ही तितिक्षा है।',
      essenceNe: 'इन्द्रिय-स्पर्श आदि र अन्त्य भएका हुन्छन्। गुनासो वा उग्र प्रतिक्रियाबिना प्रतिकूलतालाई शान्त गरिमाले बित्न दिनु नै तितिक्षा हो।',
      sourceInsightEn: 'Sense-contacts bring cold and heat, pleasure and pain; they come and go—endure them calmly.',
      sourceInsightHi: 'मात्रा-स्पर्श सुख-दुःख देने वाले और आने-जाने वाले हैं; उन्हें धीर भाव से सहन करो।',
      sourceInsightNe:
          'मात्रा-स्पर्श सुख-दुःख दिने र आउने-जाने हुन्; तिनलाई धीर भई सहू।',
      inquiryQuestionEn:
          'This friction right now—is it permanent, or already passing away?',
      inquiryQuestionHi:
          'अभी की यह प्रतिकूलता—क्या स्थायी है, या पहले ही बीत रही है?',
      inquiryQuestionNe: 'अहिलेको यो प्रतिकूलता—के स्थायी छ, कि बितेर जाँदैछ?',
      experiencePromptEn:
          'What minor delay or irritation did you meet with Titikṣā today?',
      experiencePromptHi:
          'आज किस छोटी असुविधा या देरी को आपने तितिक्षा से सहा?',
      experiencePromptNe:
          'आज कुन सानो असुविधा वा ढिलाइलाई तितिक्षापूर्वक सहनुभयो?',
      steps: [
        SadhanaStep(
          titleEn: 'Raw Sensation vs. Story',
          titleHi: 'संवेदना और शिकायत में भेद',
          titleNe: 'संवेदना र गुनासोमा भेद',
          instructionEn: 'Notice one mild irritation today. Separate raw sensation from mental complaint.',
          instructionHi: 'किसी छोटी असुविधा में मूल संवेदना को मानसिक शिकायत से अलग देखें।',
          instructionNe:
              'सानो असुविधामा मूल संवेदनालाई मानसिक गुनासोबाट अलग हेर्नुहोस्।',
          inquiryEn:
              'How much is actual sensation, and how much is commentary?',
          inquiryHi: 'इसमें वास्तविक स्पर्श कितना है और मन की कहानी कितनी?',
          inquiryNe: 'यसमा वास्तविक स्पर्श कति छ र मनको कथा कति?',
          icon: Icons.waves_rounded,
        ),
        SadhanaStep(
          titleEn: 'Āgamāpāyinaḥ — Passing',
          titleHi: 'आगमापायिनः · आने-जाने वाला',
          titleNe: 'आगमापायिनः · आउने-जाने',
          instructionEn: 'See clearly: whatever has an arrival also carries its own departure.',
          instructionHi:
              'स्पष्ट जानें: जिसका आगमन हुआ है उसका प्रस्थान भी सुनिश्चित है।',
          instructionNe: 'स्पष्ट जान्नुहोस्: जसको आगमन भएको छ त्यसको प्रस्थान पनि निश्चित छ।',
          inquiryEn: 'Where are the thousand irritations of past years now?',
          inquiryHi: 'बीते वर्षों की अनगिनत छोटी उलझनें आज कहाँ गईं?',
          inquiryNe: 'बितेका वर्षका अनगिन्ती साना उल्झन आज कहाँ गए?',
          icon: Icons.hourglass_bottom_rounded,
        ),
        SadhanaStep(
          titleEn: 'Dignified Stillness',
          titleHi: 'प्रतिक्रिया-रहित धैर्य',
          titleNe: 'प्रतिक्रिया-रहित धैर्य',
          instructionEn: 'Breathe softly three times without snapping back or dramatizing.',
          instructionHi:
              'बिना झुँझलाए तीन शांत श्वास लें और भीतर के बल को अनुभव करें।',
          instructionNe:
              'नझर्किई तीन शान्त श्वास लिनुहोस् र भित्री बल अनुभव गर्नुहोस्।',
          inquiryEn: 'What strength awakens when reactivity is declined?',
          inquiryHi: 'अंधी प्रतिक्रिया छोड़ने पर कैसा आत्मबल जागता है?',
          inquiryNe: 'अन्धो प्रतिक्रिया छोड्दा कस्तो आत्मबल जाग्छ?',
          icon: Icons.shield_outlined,
        ),
        SadhanaStep(
          titleEn: 'Unshaken Across Both',
          titleHi: 'सुख-दुःख में समता',
          titleNe: 'सुख-दुःखमा समता',
          instructionEn: 'Hold the same steady center across comfort and inconvenience alike.',
          instructionHi:
              'अनुकूल और प्रतिकूल दोनों मौसमों में अपने अचल केन्द्र पर टिकें।',
          instructionNe:
              'अनुकूल र प्रतिकूल दुवै मौसममा आफ्नो अचल केन्द्रमा टिकिरहनुहोस्।',
          inquiryEn: 'Does passing weather alter the mountain?',
          inquiryHi: 'बदलता मौसम क्या पर्वत को विचलित कर पाता है?',
          inquiryNe: 'बदलिँदो मौसमले के पर्वतलाई हल्लाउन सक्छ र?',
          icon: Icons.balance_outlined,
        ),
      ],
    ),
    SadhanaPractice(
      id: 'samadarshana',
      category: SadhanaCategory.karma,
      icon: Icons.groups_outlined,
      durationMinutes: 5,
      sourceVerseId: 'gita_6_29',
      sourceRefEn: 'Bhagavad Gītā 6.29 & 6.32',
      sourceRefHi: 'श्रीमद्भगवद्गीता ६.२९ एवं ६.३२',
      sourceRefNe: 'श्रीमद्भगवद्गीता ६.२९ र ६.३२',
      titleEn: 'Equal Vision in All Beings',
      titleHi: 'समदर्शन साधना',
      titleNe: 'समदर्शन साधना',
      traditionTagEn: 'Bhagavad Gītā · Samadarśana',
      traditionTagHi: 'भगवद्गीता · सर्वत्र आत्म-दृष्टि',
      traditionTagNe: 'भगवद्गीता · सर्वत्र आत्म-दृष्टि',
      subtitleEn: 'Recognize the one Self shining behind friend, stranger, and critic alike.',
      subtitleHi:
          'मित्र, अपरिचित और कठिन व्यक्ति—सबके पीछे एक ही चेतना का दर्शन।',
      subtitleNe: 'मित्र, अपरिचित र कठिन व्यक्ति—सबैपछाडि एउटै चेतनाको दर्शन।',
      essenceEn: 'The fragrance of Advaita is Samadarśana: beholding the same stainless Consciousness behind every pair of eyes, meeting the world with fearless warmth.',
      essenceHi: 'अद्वैत की स्वाभाविक सुगन्ध समदर्शन है—हर आँख के पीछे उसी एक चैतन्य को पहचानना और निर्भय करुणा से मिलना।',
      essenceNe: 'अद्वैतको स्वाभाविक सुगन्ध समदर्शन हो—हरेक आँखापछाडि त्यही एउटै चैतन्य चिन्नु र निर्भय करुणाले भेट्नु।',
      sourceInsightEn: 'Seeing the Self in all beings and all beings in the Self, the yogi beholds the Same everywhere.',
      sourceInsightHi: 'सर्वत्र समदर्शी योगी सब भूतों में आत्मा को और आत्मा में सब भूतों को देखता है।',
      sourceInsightNe: 'सर्वत्र समदर्शी योगीले सबै प्राणीमा आत्मा र आत्मामा सबै प्राणी देख्दछ।',
      inquiryQuestionEn: 'If one Consciousness looks through every face today, how shall I listen?',
      inquiryQuestionHi:
          'यदि हर चेहरे से एक ही चेतना देख रही है, तो मेरा संवाद कैसा होगा?',
      inquiryQuestionNe:
          'यदि हरेक अनुहारबाट एउटै चेतना हेरिरहेछ भने, मेरो संवाद कस्तो होला?',
      experiencePromptEn:
          'How did remembering the shared Self soften an interaction today?',
      experiencePromptHi:
          'सबमें एक आत्मा के स्मरण से आज किस व्यवहार में कोमलता आई?',
      experiencePromptNe:
          'सबैमा एउटै आत्माको स्मरणले आज कुन व्यवहारमा कोमलता आयो?',
      steps: [
        SadhanaStep(
          titleEn: 'Three Faces',
          titleHi: 'तीन चेहरे',
          titleNe: 'तीन अनुहार',
          instructionEn: 'Recall one loved person, one neutral stranger, and one difficult person.',
          instructionHi: 'एक प्रियजन, एक अपरिचित और एक कठिन व्यक्ति को शांत स्मरण में लाएँ।',
          instructionNe: 'एक प्रियजन, एक अपरिचित र एक कठिन व्यक्तिलाई शान्त स्मरणमा ल्याउनुहोस्।',
          inquiryEn: 'Notice how quickly the mind divides them into labels.',
          inquiryHi:
              'देखें कि मन कितनी शीघ्रता से उन्हें श्रेणियों में बाँटता है।',
          inquiryNe: 'हेर्नुहोस् मनले कति छिटो तिनलाई श्रेणीमा बाँड्छ।',
          icon: Icons.people_outline_rounded,
        ),
        SadhanaStep(
          titleEn: 'Waves of One Sea',
          titleHi: 'एक सागर की तरंगें',
          titleNe: 'एउटै सागरका छाल',
          instructionEn: 'Conditioning differs like waves, yet the Consciousness awake in all three is One.',
          instructionHi: 'स्वभाव लहरों सा भिन्न है, पर तीनों में जागृत चैतन्य-जल एक ही है।',
          instructionNe:
              'स्वभाव छाल झैँ फरक छ, तर तीनैमा जागृत चैतन्य-जल एउटै हो।',
          inquiryEn: 'Does pure Awareness belong to one personality alone?',
          inquiryHi: 'क्या शुद्ध चेतना किसी एक व्यक्तित्व की निजी संपत्ति है?',
          inquiryNe: 'के शुद्ध चेतना कुनै एक व्यक्तित्वको निजी सम्पत्ति हो र?',
          icon: Icons.waves_rounded,
        ),
        SadhanaStep(
          titleEn: 'Silent Goodwill',
          titleHi: 'मौन मैत्री',
          titleNe: 'मौन मैत्री',
          instructionEn: 'Offer quiet goodwill to all three: "May clarity and peace abide in you."',
          instructionHi: 'तीनों के प्रति शांत शुभेच्छा रखें: "आपमें शांति और बोध प्रकाशमान हो।"',
          instructionNe: 'तीनैप्रति शान्त शुभेच्छा राख्नुहोस्: "तपाईंमा शान्ति र बोध खुलोस्।"',
          inquiryEn: 'What unknots in the heart when resentment is released?',
          inquiryHi: 'द्वेष छूटते ही हृदय की कौन-सी ग्रन्थि खुल जाती है?',
          inquiryNe: 'द्वेष छुट्नासाथ हृदयको कुन गाँठो खुल्छ?',
          icon: Icons.favorite_outline_rounded,
        ),
        SadhanaStep(
          titleEn: 'Non-Separate Gaze',
          titleHi: 'अभिन्न दृष्टि',
          titleNe: 'अभिन्न दृष्टि',
          instructionEn:
              'Carry this equal vision into your very next meeting today.',
          instructionHi:
              'आज की अगली भेंट में यही समदर्शी शांत दृष्टि साथ ले चलें।',
          instructionNe:
              'आजको अर्को भेटमा यही समदर्शी शान्त दृष्टि साथ लैजानुहोस्।',
          inquiryEn: 'How truthful and kind is speech rooted in Oneness?',
          inquiryHi: 'एकत्व में टिकी वाणी कितनी सौम्य और निर्भय होती है?',
          inquiryNe: 'एकत्वमा अडिएको वाणी कति सौम्य र निर्भय हुन्छ?',
          icon: Icons.chat_bubble_outline_rounded,
        ),
      ],
    ),

    // =========================================================================
    // CATEGORY 5: VIVEKA & DETACHMENT · DISCERNMENT & FREEDOM
    // =========================================================================
    SadhanaPractice(
      id: 'nitya_anitya',
      category: SadhanaCategory.viveka,
      icon: Icons.hourglass_empty_rounded,
      durationMinutes: 5,
      sourceVerseId: 'gita_2_16',
      sourceRefEn: 'Bhagavad Gītā 2.16',
      sourceRefHi: 'श्रीमद्भगवद्गीता २.१६',
      sourceRefNe: 'श्रीमद्भगवद्गीता २.१६',
      titleEn: 'Discerning the Real from the Passing',
      titleHi: 'नित्य-अनित्य विवेक',
      titleNe: 'नित्य-अनित्य विवेक',
      traditionTagEn: 'Bhagavad Gītā · Sat-Asat Viveka',
      traditionTagHi: 'भगवद्गीता · सत्-असत् विवेक',
      traditionTagNe: 'भगवद्गीता · सत्-असत् विवेक',
      subtitleEn: 'Weigh passing appearances against the timeless Presence that never fades.',
      subtitleHi:
          'बदलने वाली प्रतीति और कभी न मिटने वाली नित्य सत्ता का स्पष्ट विवेक।',
      subtitleNe:
          'बदलिने प्रतीति र कहिल्यै नमेटिने नित्य सत्ताबीच स्पष्ट विवेक।',
      essenceEn: 'Nitya-Anitya-Vastu-Viveka is the foundational lens of Vedānta: whatever arrives and departs is transient appearance, while that which never ceases to be is Real.',
      essenceHi: 'नित्य-अनित्य विवेक वेदान्त की आधारशिला है: जो आता-जाता है वह अनित्य है, और जिसका कभी अभाव नहीं होता वही एकमात्र सत् है।',
      essenceNe: 'नित्य-अनित्य विवेक वेदान्तको आधारशिला हो: जे आउँछ-जान्छ त्यो अनित्य हो, र जसको कहिल्यै अभाव हुँदैन त्यही सत् हो।',
      sourceInsightEn:
          'The unreal has no enduring being; the Real never ceases to be.',
      sourceInsightHi: 'असत् का स्थायित्व नहीं और सत् का कभी अभाव नहीं होता।',
      sourceInsightNe: 'असत्को स्थायित्व हुँदैन र सत्को कहिल्यै अभाव हुँदैन।',
      inquiryQuestionEn: 'Among all that occupies my mind today, what never changes across time?',
      inquiryQuestionHi:
          'मन को घेरे विषयों में समय के पार वास्तव में क्या अटल है?',
      inquiryQuestionNe: 'मनलाई घेरेका विषयमध्ये समयका पार वास्तवमा के अटल छ?',
      experiencePromptEn:
          'Which worry grew lighter when weighed against what truly endures?',
      experiencePromptHi: 'नित्य-अनित्य की कसौटी पर कौन-सी चिंता हल्की पड़ गई?',
      experiencePromptNe: 'नित्य-अनित्यको कसीमा कुन चिन्ता हलुका बन्यो?',
      steps: [
        SadhanaStep(
          titleEn: 'Weigh One Worry',
          titleHi: 'चिंता की आयु परखें',
          titleNe: 'चिन्ताको आयु जाँच्नुहोस्',
          instructionEn: 'Hold one urgent worry lightly. Ask if it existed five years ago.',
          instructionHi:
              'किसी तात्कालिक चिंता को देखें—क्या यह पाँच वर्ष पहले थी?',
          instructionNe:
              'कुनै ताजा चिन्तालाई हेर्नुहोस्—के यो पाँच वर्षअघि थियो?',
          inquiryEn: 'How brief is what claims total urgency right now?',
          inquiryHi: 'जो अभी सर्वस्व लग रहा है, वह समय में कितना क्षणिक है?',
          inquiryNe: 'जो अहिले सर्वस्व लागिरहेछ, त्यो समयमा कति क्षणिक छ?',
          icon: Icons.history_toggle_off_rounded,
        ),
        SadhanaStep(
          titleEn: 'Changing Stream',
          titleHi: 'परिवर्तनशील धारा',
          titleNe: 'परिवर्तनशील धारा',
          instructionEn: 'Cells, seasons, moods, and roles shift every moment like flowing water.',
          instructionHi:
              'देह, ऋतु, भाव और भूमिकाएँ बहते जल की तरह प्रतिपल बदल रही हैं।',
          instructionNe:
              'शरीर, ऋतु, भाव र भूमिका बग्दो पानी झैँ प्रतिपल बदलिइरहेछन्।',
          inquiryEn: 'Can lasting peace be built upon what constantly shifts?',
          inquiryHi: 'निरन्तर बदलते आधार पर स्थायी शांति कैसे टिकेगी?',
          inquiryNe: 'निरन्तर बदलिने आधारमा स्थायी शान्ति कसरी टिक्ला?',
          icon: Icons.autorenew_rounded,
        ),
        SadhanaStep(
          titleEn: 'Timeless Witness',
          titleHi: 'कूटस्थ साक्षी',
          titleNe: 'कूटस्थ साक्षी',
          instructionEn: 'Turn to the Awareness knowing change—untouched by years, ageless and immediate.',
          instructionHi: 'परिवर्तन को जानने वाली चेतना को देखें—अजन्मा, अजर और सदा वर्तमान।',
          instructionNe:
              'परिवर्तन जान्ने चेतनालाई हेर्नुहोस्—अजन्मा, अजर र सदा वर्तमान।',
          inquiryEn: 'Has the light of Awareness aged a single day?',
          inquiryHi: 'क्या चेतना का प्रकाश कभी एक दिन भी पुराना हुआ है?',
          inquiryNe: 'के चेतनाको प्रकाश कहिल्यै एक दिन पनि पुरानो भयो र?',
          icon: Icons.diamond_outlined,
        ),
        SadhanaStep(
          titleEn: 'Anchor in the Real',
          titleHi: 'नित्य में निष्ठा',
          titleNe: 'नित्यमा निष्ठा',
          instructionEn: 'Care for passing duties lightly, anchoring your peace in what never fades.',
          instructionHi:
              'अनित्य कर्तव्यों को सहज निभाएँ, पर शांति की जड़ नित्य में रखें।',
          instructionNe: 'अनित्य कर्तव्य सहज निभाउनुहोस्, तर शान्तिको जरा नित्यमा राख्नुहोस्।',
          inquiryEn: 'Where am I anchoring my peace today?',
          inquiryHi: 'आज मेरी शांति का आश्रय नित्य है या अनित्य?',
          inquiryNe: 'आज मेरो शान्तिको आश्रय नित्य छ कि अनित्य?',
          icon: Icons.compass_calibration_outlined,
        ),
      ],
    ),
    SadhanaPractice(
      id: 'pancha_kosha_neti',
      category: SadhanaCategory.viveka,
      icon: Icons.layers_clear_outlined,
      durationMinutes: 7,
      sourceVerseId: 'tattvabodha_3_6',
      sourceRefEn: 'Tattvabodhaḥ 3.6',
      sourceRefHi: 'तत्त्वबोध ३.६',
      sourceRefNe: 'तत्त्वबोध ३.६',
      titleEn: 'Peeling the Five Sheaths (Neti-Neti)',
      titleHi: 'पञ्चकोश विवेक · नेति-नेति',
      titleNe: 'पञ्चकोश विवेक · नेति-नेति',
      traditionTagEn: 'Tattvabodha · Pañca-Kośa Viveka',
      traditionTagHi: 'तत्त्वबोध · पञ्चकोश विवेक',
      traditionTagNe: 'तत्त्वबोध · पञ्चकोश विवेक',
      subtitleEn: 'Step back from body, breath, mind, intellect, and veil into the pure Self.',
      subtitleHi:
          'पाँचों कोशों को उपकरण जानकर उनके साक्षी शुद्ध आत्मा में विश्राम।',
      subtitleNe: 'पाँचै कोशलाई उपकरण चिनि तिनको साक्षी शुद्ध आत्मामा विश्राम।',
      essenceEn: 'Calling something "my coat" proves you are distinct from it. Tattvabodha points out we say "my body, my breath, my mind"—revealing the Witness beyond all five sheaths.',
      essenceHi: '"मेरा वस्त्र" कहने से सिद्ध है कि मैं वस्त्र नहीं हूँ। तत्त्वबोध दिखाता है कि शरीर, प्राण, मन और बुद्धि भी "मेरे" दृश्य हैं—मैं इनका साक्षी आत्मा हूँ।',
      essenceNe: '"मेरो लुगा" भन्दा म लुगा होइन भन्ने सिद्ध हुन्छ। तत्त्वबोधले शरीर, प्राण, मन र बुद्धि पनि दृश्य हुन् र म तिनको साक्षी आत्मा हुँ भनी देखाउँछ।',
      sourceInsightEn: '"My body, breath, mind, intellect, and ignorance are known by me—therefore I am none of these."',
      sourceInsightHi: '"शरीर, प्राण, मन, बुद्धि सब मेरे द्वारा ज्ञात हैं—अतः मैं ये नहीं, शुद्ध आत्मा हूँ।"',
      sourceInsightNe: '"शरीर, प्राण, मन, बुद्धि सबै मद्वारा जानिन्छन्—त्यसैले म यी होइन, शुद्ध आत्मा हुँ।"',
      inquiryQuestionEn:
          'If body, breath, and mind are known as "mine", who is the knower?',
      inquiryQuestionHi:
          'जब शरीर, प्राण और मन "मेरे" हैं, तो इन्हें जानने वाला मैं कौन हूँ?',
      inquiryQuestionNe:
          'जब शरीर, प्राण र मन "मेरा" हुन् भने यिनलाई जान्ने म को हुँ?',
      experiencePromptEn:
          'Which of the five sheaths felt clearest to step back from today?',
      experiencePromptHi:
          'पाँच कोशों में से किस से साक्षी होकर अलग होना सबसे सहज लगा?',
      experiencePromptNe:
          'पाँच कोशमध्ये कुनबाट साक्षी भई अलग हुन सबैभन्दा सहज लाग्यो?',
      steps: [
        SadhanaStep(
          titleEn: 'Body & Breath Sheaths',
          titleHi: 'अन्नमय एवं प्राणमय कोश',
          titleNe: 'अन्नमय र प्राणमय कोश',
          instructionEn: 'Feel limbs and breathing as living instruments witnessed within Awareness.',
          instructionHi: 'देह और प्राण की गति को चेतना में ज्ञात होने वाले यंत्र रूप में देखें।',
          instructionNe:
              'देह र प्राणको गतिलाई चेतनामा जानिने यन्त्रका रूपमा हेर्नुहोस्।',
          inquiryEn: 'Am I the garment, or the Awareness wearing it?',
          inquiryHi: 'मैं धारण किया वस्त्र हूँ या उसका ज्ञाता?',
          inquiryNe: 'म लगाइएको वस्त्र हुँ कि त्यसको ज्ञाता?',
          icon: Icons.accessibility_rounded,
        ),
        SadhanaStep(
          titleEn: 'Mental Sheath',
          titleHi: 'मनोमय कोश',
          titleNe: 'मनोमय कोश',
          instructionEn: 'Observe moods, wants, and doubts moving across stillness without becoming them.',
          instructionHi:
              'इच्छा, संदेह और भावों को बिना तादात्म्य किए गुजरते देखें।',
          instructionNe:
              'इच्छा, सन्देह र भावलाई तादात्म्य नगरी बगेको हेर्नुहोस्।',
          inquiryEn: 'Can the knower of mood be trapped inside a mood?',
          inquiryHi: 'भाव को जानने वाला क्या भाव में कैद हो सकता है?',
          inquiryNe: 'भावलाई जान्ने के भावभित्र थुनिन सक्छ र?',
          icon: Icons.psychology_alt_outlined,
        ),
        SadhanaStep(
          titleEn: 'Intellectual Sheath',
          titleHi: 'विज्ञानमय कोश',
          titleNe: 'विज्ञानमय कोश',
          instructionEn: 'See even sharp opinions, certainty, and memory as subtle objects known.',
          instructionHi:
              'बुद्धि के निश्चय, तर्क और स्मृति को भी दृश्य उपकरण मात्र जानें।',
          instructionNe: 'बुद्धिका निश्चय, तर्क र स्मृतिलाई पनि दृश्य उपकरण मात्र जान्नुहोस्।',
          inquiryEn: 'What witnesses both certainty and confusion?',
          inquiryHi: 'निश्चय और संशय दोनों को कौन प्रकाशित कर रहा है?',
          inquiryNe: 'निश्चय र संशय दुवैलाई कसले प्रकाशित गरिरहेछ?',
          icon: Icons.lightbulb_outline_rounded,
        ),
        SadhanaStep(
          titleEn: 'Beyond All Five',
          titleHi: 'पञ्चकोशातीत आत्मा',
          titleNe: 'पञ्चकोशातीत आत्मा',
          instructionEn: 'Even quiet calm is witnessed. Rest as pure, self-shining Ātman—Neti, Neti.',
          instructionHi: 'शांत सुख भी दृश्य है। "नेति-नेति" कर शुद्ध स्वयंप्रकाश आत्मा में ठहरें।',
          instructionNe: 'शान्त सुख पनि दृश्य हो। "नेति-नेति" गरी स्वयंप्रकाश आत्मामा अडिनुहोस्।',
          inquiryEn: 'When all five sheaths are stepped past, what remains?',
          inquiryHi: 'पाँचों आवरण पार करने पर क्या अखंड शेष रहता है?',
          inquiryNe: 'पाँचै आवरण पार गर्दा के अखण्ड शेष रहन्छ?',
          icon: Icons.wb_sunny_outlined,
        ),
      ],
    ),
    SadhanaPractice(
      id: 'nirvana_shatkam',
      category: SadhanaCategory.viveka,
      icon: Icons.auto_awesome_outlined,
      durationMinutes: 5,
      sourceVerseId: 'nirvana_shatkam_1',
      sourceRefEn: 'Nirvāṇa-Ṣaṭkam 1 & 6',
      sourceRefHi: 'निर्वाणषट्कम् १ एवं ६',
      sourceRefNe: 'निर्वाणषट्कम् १ र ६',
      titleEn: 'Cidānandarūpaḥ — Negation & Bliss',
      titleHi: 'निर्वाणषट्कम् · चिदानन्दरूप',
      titleNe: 'निर्वाणषट्कम् · चिदानन्दरूप',
      traditionTagEn: 'Ādi Śaṅkara · Nirvāṇa-Ṣaṭkam',
      traditionTagHi: 'आदि शङ्कर · निर्वाणषट्कम्',
      traditionTagNe: 'आदि शङ्कर · निर्वाणषट्कम्',
      subtitleEn: 'Strip away mind, ego, senses, and fear—resting as auspicious Consciousness-Bliss.',
      subtitleHi:
          'मन, अहंकार और भय का निषेध कर चिदानन्दरूप शिव-स्वभाव में विश्राम।',
      subtitleNe:
          'मन, अहङ्कार र डरको निषेध गरी चिदानन्दरूप शिव-स्वभावमा विश्राम।',
      essenceEn: 'Asked "Who are you?", young Śaṅkara answered with Nirvāṇa-Ṣaṭkam: neither mind, ego, senses, nor elements—pure Consciousness and Bliss am I (Cidānandarūpaḥ Śivo’ham).',
      essenceHi: '"तुम कौन हो?" पूछे जाने पर बाल शङ्कर ने निर्वाणषट्कम् गाया: न मन, न बुद्धि, न इन्द्रिय, न पञ्चभूत—मैं शुद्ध चिदानन्दरूप शिव हूँ।',
      essenceNe: '"तिमी को हौ?" भनी सोधिँदा बाल शङ्करले निर्वाणषट्कम् गाउनुभयो: न मन, न बुद्धि, न इन्द्रिय, न पञ्चभूत—म शुद्ध चिदानन्दरूप शिव हुँ।',
      sourceInsightEn: 'Neither mind, intellect, ego, nor senses am I—I am auspicious Consciousness-Bliss.',
      sourceInsightHi:
          'मनोबुद्ध्यहङ्कारचित्तानि नाहम्—मैं शुद्ध चिदानन्दरूप शिव हूँ।',
      sourceInsightNe:
          'मनोबुद्ध्यहङ्कारचित्तानि नाहम्—म शुद्ध चिदानन्दरूप शिव हुँ।',
      inquiryQuestionEn:
          'Which false label am I ready to set down in Cidānandarūpaḥ today?',
      inquiryQuestionHi:
          'आज कौन-सी झूठी उपाधि चिदानन्द बोध में बिसा देने योग्य है?',
      inquiryQuestionNe: 'आज कुन झूटो उपाधि चिदानन्द बोधमा बिसाउन योग्य छ?',
      experiencePromptEn:
          'Which negation in Nirvāṇa-Ṣaṭkam resonated most deeply within you?',
      experiencePromptHi:
          'निर्वाणषट्कम् की किस पंक्ति ने भीतर सबसे गहरा स्पर्श किया?',
      experiencePromptNe:
          'निर्वाणषट्कम्को कुन पङ्क्तिले भित्र गहिरो स्पर्श गर्‍यो?',
      steps: [
        SadhanaStep(
          titleEn: 'Not Mind or Ego',
          titleHi: 'न मन, न अहंकार',
          titleNe: 'न मन, न अहङ्कार',
          instructionEn: 'Let thoughts, memory, and self-image rise and pass—they are not you.',
          instructionHi: 'विचार, चित्त और अहम्-छवि को आते-जाते देखें—आप ये उपकरण नहीं हैं।',
          instructionNe:
              'विचार, चित्त र अहम्-छवि आउने-जाने हुन्—तपाईं ती उपकरण होइन।',
          inquiryEn: 'Who remains when opinions fall quiet?',
          inquiryHi: 'सारे मत शांत होने पर भीतर कौन शेष रहता है?',
          inquiryNe: 'सबै मत शान्त हुँदा भित्र को शेष रहन्छ?',
          icon: Icons.psychology_outlined,
        ),
        SadhanaStep(
          titleEn: 'Weightless Awareness',
          titleHi: 'पञ्चभूतातीत चेतना',
          titleNe: 'पञ्चभूतातीत चेतना',
          instructionEn: 'Earth, water, fire, air, and senses form the body; Awareness has no form.',
          instructionHi:
              'पञ्चमहाभूत शरीर गढ़ते हैं; चेतना का कोई भार या आकार नहीं।',
          instructionNe:
              'पञ्चमहाभूतले शरीर बनाउँछन्; चेतनाको कुनै तौल वा आकार छैन।',
          inquiryEn: 'Does Awareness age along with the elements?',
          inquiryHi: 'क्या चेतना पञ्चभूतों के साथ कभी जीर्ण होती है?',
          inquiryNe: 'के चेतना पञ्चभूतसँगै कहिल्यै जीर्ण हुन्छ र?',
          icon: Icons.spa_outlined,
        ),
        SadhanaStep(
          titleEn: 'Unborn & Fearless',
          titleHi: 'अजन्मा एवं निर्भय',
          titleNe: 'अजन्मा र निर्भय',
          instructionEn: 'Release fear of loss and division. Pure Consciousness was never born.',
          instructionHi:
              'हानि और भेद का भय छोड़ें—शुद्ध चैतन्य का कभी जन्म ही नहीं हुआ।',
          instructionNe:
              'हानि र भेदको डर छोड्नुहोस्—शुद्ध चैतन्य कहिल्यै जन्मिएकै छैन।',
          inquiryEn: 'What fear can touch the Unborn?',
          inquiryHi: 'जो अजन्मा है, उसे कौन-सा भय स्पर्श कर सकता है?',
          inquiryNe: 'जो अजन्मा छ, त्यसलाई कुन डरले छुन सक्छ?',
          icon: Icons.verified_user_outlined,
        ),
        SadhanaStep(
          titleEn: 'Cidānandarūpaḥ Śivo’ham',
          titleHi: 'चिदानन्दरूपः शिवोऽहम्',
          titleNe: 'चिदानन्दरूपः शिवोऽहम्',
          instructionEn: 'Let the silent truth resonate: pure Consciousness and auspicious Peace am I.',
          instructionHi: 'मौन में अनुभव करें: मैं निराकार, सर्वव्यापी चिदानन्द और कल्याण स्वरूप हूँ।',
          instructionNe: 'मौनमा अनुभव गर्नुहोस्: म निराकार, सर्वव्यापी चिदानन्द र कल्याण स्वरूप हुँ।',
          inquiryEn: 'Rest in the quiet fullness of non-dual peace.',
          inquiryHi: 'अद्वैत शान्ति की सहज पूर्णता में विश्राम करें।',
          inquiryNe: 'अद्वैत शान्तिको सहज पूर्णतामा विश्राम गर्नुहोस्।',
          icon: Icons.auto_awesome_rounded,
        ),
      ],
    ),
    SadhanaPractice(
      id: 'rajju_sarpa',
      category: SadhanaCategory.viveka,
      icon: Icons.lightbulb_outline_rounded,
      durationMinutes: 5,
      sourceVerseId: 'aparokshanubhuti_1_44',
      sourceRefEn: 'Aparokṣānubhūti 1.44',
      sourceRefHi: 'अपरोक्षानुभूति १.४४',
      sourceRefNe: 'अपरोक्षानुभूति १.४४',
      titleEn: 'Lamp on the Rope & Snake',
      titleHi: 'रज्जु-सर्प न्याय विचार',
      titleNe: 'रज्जु-सर्प न्याय विचार',
      traditionTagEn: 'Aparokṣānubhūti · Adhyāsa-Apavāda',
      traditionTagHi: 'अपरोक्षानुभूति · भ्रम-निवृत्ति',
      traditionTagNe: 'अपरोक्षानुभूति · भ्रम-निवृत्ति',
      subtitleEn: 'Bring the steady lamp of inquiry to a mental projection and watch fear dissolve.',
      subtitleHi:
          'कल्पित भय पर विवेक का दीपक डालकर अधिष्ठान की निर्भयता पहचानें।',
      subtitleNe:
          'कल्पित डरमा विवेकको दियो बाली अधिष्ठानको निर्भयता चिन्नुहोस्।',
      essenceEn: 'In dim light a coiled rope triggers real terror as a snake. You need no stick to fight the phantom—one clear lamp reveals only the harmless rope was ever there.',
      essenceHi: 'धुँधलेपन में रस्सी ही साँप दिखकर भय जगाती है। कल्पित साँप से लड़ने की आवश्यकता नहीं—विवेक का एक दीपक दिखाते ही केवल रस्सी शेष रहती है।',
      essenceNe: 'धमिलोमा डोरी नै सर्प देखिएर डर जगाउँछ। कल्पित सर्पसँग लड्नुपर्दैन—विवेकको दियो बाल्नासाथ केवल डोरी बाँकी रहन्छ।',
      sourceInsightEn: 'As a rope appears as a snake when unknown, Consciousness appears as bondage until seen clearly.',
      sourceInsightHi: 'रस्सी के अज्ञान से जैसे सर्प भासित होता है, वैसे ही अविवेक से शुद्ध चेतना में भ्रम दिखता है।',
      sourceInsightNe: 'डोरीको अज्ञानले सर्प भासित भए झैँ अविवेकले शुद्ध चेतनामा भ्रम देखिन्छ।',
      inquiryQuestionEn:
          'Which imagined "snake" dissolves when examined in calm daylight?',
      inquiryQuestionHi:
          'कौन-सा कल्पित भय शांत प्रकाश में देखते ही विलीन हो जाता है?',
      inquiryQuestionNe: 'कुन कल्पित डर शान्त उज्यालोमा हेर्नासाथ बिलाउँछ?',
      experiencePromptEn: 'What fearful projection softened when you held inquiry’s lamp to it?',
      experiencePromptHi:
          'विवेक का प्रकाश डालने पर कौन-सा मानसिक भ्रम शांत हुआ?',
      experiencePromptNe: 'विवेकको उज्यालो पार्दा कुन मानसिक भ्रम शान्त भयो?',
      steps: [
        SadhanaStep(
          titleEn: 'Spot the Projection',
          titleHi: 'धुँधली कल्पना पहचानें',
          titleNe: 'धमिलो कल्पना चिन्नुहोस्',
          instructionEn: 'Notice one fearful assumption or worst-case story active in your mind.',
          instructionHi:
              'मन में चल रही किसी एक काल्पनिक आशंका या भय-कथा को पहचानें।',
          instructionNe:
              'मनमा चलिरहेको कुनै एक काल्पनिक आशङ्का वा डर-कथा चिन्नुहोस्।',
          inquiryEn: 'Is this a present fact, or a story in dim light?',
          inquiryHi: 'यह प्रत्यक्ष तथ्य है, या धुँधले मन की कल्पना?',
          inquiryNe: 'यो प्रत्यक्ष तथ्य हो, कि धमिलो मनको कल्पना?',
          icon: Icons.visibility_outlined,
        ),
        SadhanaStep(
          titleEn: 'Stop Fighting Shadows',
          titleHi: 'छाया से युद्ध रोकें',
          titleNe: 'छायाँसँग लडाइँ रोक्नुहोस्',
          instructionEn: 'Arguing with an illusion feeds it. Pause and raise the quiet lamp of seeing.',
          instructionHi: 'भ्रम से लड़ने पर वह घना होता है। रुककर शांत निरीक्षण का दीप जलाएँ।',
          instructionNe: 'भ्रमसँग लड्दा त्यो बाक्लिन्छ। रोकिएर शान्त निरीक्षणको दियो बाल्नुहोस्।',
          inquiryEn: 'Does an imagined snake need fighting, or clear light?',
          inquiryHi: 'कल्पित साँप के लिए लाठी चाहिए या स्पष्ट प्रकाश?',
          inquiryNe: 'कल्पित सर्पका लागि लट्ठी चाहिन्छ कि स्पष्ट उज्यालो?',
          icon: Icons.flashlight_on_outlined,
        ),
        SadhanaStep(
          titleEn: 'See the Real Ground',
          titleHi: 'वास्तविक अधिष्ठान देखें',
          titleNe: 'वास्तविक अधिष्ठान हेर्नुहोस्',
          instructionEn: 'Look beneath commentary: breath is here, Awareness is here, safe and intact.',
          instructionHi:
              'कहानी के नीचे देखें: यहाँ श्वास है, अक्षुण्ण शांत चेतना है।',
          instructionNe:
              'कथामुनि हेर्नुहोस्: यहाँ श्वास छ, अक्षुण्ण शान्त चेतना छ।',
          inquiryEn: 'What was actually present beneath my fear all along?',
          inquiryHi: 'भय के नीचे पूरे समय वास्तव में क्या उपस्थित था?',
          inquiryNe: 'डरमुनि पूरै समय वास्तवमा के उपस्थित थियो?',
          icon: Icons.wb_incandescent_rounded,
        ),
        SadhanaStep(
          titleEn: 'Never Bitten',
          titleHi: 'सदा अक्षत आत्मा',
          titleNe: 'सदा अक्षत आत्मा',
          instructionEn:
              'Smile gently: the illusory snake leaves zero venom in the rope.',
          instructionHi:
              'सहज मुस्कुराएँ: कल्पित सर्प ने रस्सी को कभी डसा ही नहीं था।',
          instructionNe:
              'सहज मुस्कुराउनुहोस्: कल्पित सर्पले डोरीलाई कहिल्यै डसेकै थिएन।',
          inquiryEn: 'Was Awareness ever wounded by the story it witnessed?',
          inquiryHi: 'जिस कथा को चेतना ने देखा, क्या उससे चेतना आहत हुई?',
          inquiryNe: 'जुन कथा चेतनाले देख्यो, के त्यसले चेतना घाइते भयो र?',
          icon: Icons.sentiment_satisfied_alt_rounded,
        ),
      ],
    ),
    SadhanaPractice(
      id: 'mrid_ghata',
      category: SadhanaCategory.viveka,
      icon: Icons.category_outlined,
      durationMinutes: 5,
      sourceVerseId: 'chandogya_6_1_4',
      sourceRefEn: 'Chāndogya Upaniṣad 6.1.4',
      sourceRefHi: 'छान्दोग्योपनिषद् ६.१.४',
      sourceRefNe: 'छान्दोग्योपनिषद् ६.१.४',
      titleEn: 'Clay Behind All Pots',
      titleHi: 'मृद्-घट विवेक · नाम-रूप के पार',
      titleNe: 'मृद्-घट विवेक · नाम-रूपका पार',
      traditionTagEn: 'Chāndogya · Mṛd-Ghaṭa Nyāya',
      traditionTagHi: 'छान्दोग्य · मृद्-घट न्याय',
      traditionTagNe: 'छान्दोग्य · मृद्-घट न्याय',
      subtitleEn: 'See every changing form, role, and thought as one Reality in varied shapes.',
      subtitleHi: 'मिट्टी के विविध पात्रों की भाँति सब नाम-रूपों में एक ही सत्य का दर्शन।',
      subtitleNe: 'माटोका विविध भाँडा झैँ सबै नाम-रूपमा एउटै सत्यको दर्शन।',
      essenceEn: 'Cup, pitcher, and lamp differ in name and shape (Nāma-Rūpa), yet none weighs an ounce apart from clay. Chāndogya shows all forms rest in one indivisible Reality.',
      essenceHi: 'कुल्हड़, घड़ा और दीपक नाम-रूप में भिन्न हैं, पर मिट्टी से अलग उनका लेशमात्र अस्तित्व नहीं। छान्दोग्य सब रूपों में एक अखंड सत् दिखाता है।',
      essenceNe: 'प्याला, गाग्रो र दियो नाम-रूपमा फरक छन्, तर माटोबाहेक तिनको अस्तित्व छैन। छान्दोग्यले सबै रूपमा एक अखण्ड सत् देखाउँछ।',
      sourceInsightEn: 'By knowing one lump of clay, all clay forms are known; form is a name, clay alone is real.',
      sourceInsightHi: 'एक मिट्टी के पिण्ड को जानने से सब मृण्मय रूप जाने जाते हैं; विकार वाणी मात्र है, मिट्टी ही सत्य है।',
      sourceInsightNe: 'एक डल्लो माटो चिन्दा माटोका सबै रूप चिनिन्छन्; विकार वाणी मात्र हो, माटो नै सत्य हो।',
      inquiryQuestionEn: 'Past changing names and shapes today, what is the one substance in all?',
      inquiryQuestionHi:
          'बदलते नाम-रूप के पार सभी में एक समान मूल तत्त्व क्या है?',
      inquiryQuestionNe: 'बदलिने नाम-रूपका पार सबैमा समान मूल तत्त्व के हो?',
      experiencePromptEn: 'What felt unifying when seeing thoughts and forms as shapes of one Reality?',
      experiencePromptHi:
          'विचारों और रूपों को एक ही सत्ता के आकार देखने पर कैसा अनुभव हुआ?',
      experiencePromptNe:
          'विचार र रूपलाई एउटै सत्ताका आकार देख्दा कस्तो अनुभव भयो?',
      steps: [
        SadhanaStep(
          titleEn: 'Name & Shape',
          titleHi: 'नाम और रूप',
          titleNe: 'नाम र रूप',
          instructionEn: 'Gaze softly at one form nearby. See its name as a practical label.',
          instructionHi: 'पास के किसी आकार को देखें। उसका नाम व्यवहार के लिए दिया गया संकेत है।',
          instructionNe: 'नजिकको कुनै आकार हेर्नुहोस्। त्यसको नाम व्यवहारको सङ्केत मात्र हो।',
          inquiryEn: 'Does renaming a pot change the clay it is made of?',
          inquiryHi: 'पात्र का नाम बदलने से क्या मिट्टी बदल जाती है?',
          inquiryNe: 'भाँडोको नाम फेर्दा के माटो बदलिन्छ र?',
          icon: Icons.label_outline_rounded,
        ),
        SadhanaStep(
          titleEn: 'Unbroken Substance',
          titleHi: 'अखण्ड उपादान',
          titleNe: 'अखण्ड उपादान',
          instructionEn: 'Shapes rise and break, yet the underlying substance neither dies nor splits.',
          instructionHi:
              'आकार बनते-मिटते हैं, पर मूल आधार न टूटता है न जन्म लेता है।',
          instructionNe:
              'आकार बन्छन्-मेटिन्छन्, तर मूल आधार न टुट्छ न जन्मिन्छ।',
          inquiryEn: 'What stays intact even when plans reshape?',
          inquiryHi: 'योजनाओं का आकार बदलने पर भी क्या अखंड रहता है?',
          inquiryNe: 'योजनाको आकार फेरिँदा पनि के अखण्ड रहन्छ?',
          icon: Icons.layers_outlined,
        ),
        SadhanaStep(
          titleEn: 'Thoughts Made of Knowing',
          titleHi: 'चेतना से बने विचार',
          titleNe: 'चेतनाले बनेका विचार',
          instructionEn: 'Joy and worry look opposite, yet both are shaped out of one Consciousness.',
          instructionHi: 'हर्ष और चिंता विपरीत दिखते हैं, पर दोनों एक ही चेतना के दो आकार हैं।',
          instructionNe:
              'हर्ष र चिन्ता विपरित देखिन्छन्, तर दुवै एउटै चेतनाका आकार हुन्।',
          inquiryEn: 'Can any thought stand apart from Consciousness?',
          inquiryHi: 'क्या कोई विचार चेतना से अलग टिक सकता है?',
          inquiryNe: 'के कुनै विचार चेतनाभन्दा अलग टिक्न सक्छ?',
          icon: Icons.bubble_chart_outlined,
        ),
        SadhanaStep(
          titleEn: 'Know One, Know All',
          titleHi: 'एक विज्ञाते सर्वं विज्ञातम्',
          titleNe: 'एक विज्ञाते सर्वं विज्ञातम्',
          instructionEn: 'Rest in the one Awareness within—the quiet substance of all experience.',
          instructionHi: 'भीतर के एक चैतन्य में विश्राम करें—जो समस्त अनुभवों का मूल तत्त्व है।',
          instructionNe: 'भित्रको एक चैतन्यमा विश्राम गर्नुहोस्—जो सबै अनुभवको मूल तत्त्व हो।',
          inquiryEn: 'Where can division remain when all forms are One?',
          inquiryHi: 'सब रूप एक ही सत्य हों, तो द्वैत कहाँ ठहरेगा?',
          inquiryNe: 'सबै रूप एउटै सत्य हुँदा द्वैत कहाँ अडिएला?',
          icon: Icons.all_inclusive_rounded,
        ),
      ],
    ),

    // =========================================================================
    // CLASSICAL METHOD CONTEMPLATIONS (1 PER CATEGORY)
    // =========================================================================
    SadhanaPractice(
      id: 'adhyaropa_apavada',
      category: SadhanaCategory.vichara,
      icon: Icons.layers_clear_outlined,
      durationMinutes: 6,
      sourceVerseId: 'tattvabodha_2_1',
      sourceRefEn: 'Tattva Bodha 2.1',
      sourceRefHi: 'तत्त्वबोध २.१',
      sourceRefNe: 'तत्त्वबोध २.१',
      titleEn: 'Superimposition & Negation (Adhyāropa–Apavāda)',
      titleHi: 'अध्यारोप–अपवाद विचार',
      titleNe: 'अध्यारोप–अपवाद विचार',
      traditionTagEn: 'Tattva Bodha · Classical Deconstruction',
      traditionTagHi: 'तत्त्वबोध · शास्त्रीय अपवाद पद्धति',
      traditionTagNe: 'तत्त्वबोध · शास्त्रीय अपवाद पद्धति',
      subtitleEn: 'Peel away borrowed assumptions gently until only the unborrowed Self remains.',
      subtitleHi:
          'आरोपित उपाधियों का शांत निषेध कर स्वयं-सिद्ध अधिष्ठान का बोध।',
      subtitleNe: 'आरोपित उपाधिको शान्त निषेध गरी स्वयं-सिद्ध अधिष्ठानको बोध।',
      essenceEn: 'Classical Vedānta teaches by Adhyāropa–Apavāda: seeing what has been superimposed upon Reality, then gently withdrawing the attribution until pure Awareness stands self-evident.',
      essenceHi: 'वेदान्त की मूल पद्धति अध्यारोप-अपवाद है: सत्य पर चढ़ाए गए भ्रम को पहचानना और शांत विवेक से हटाना—जिससे स्वयं-सिद्ध आत्मा प्रकाशित रहे।',
      essenceNe: 'वेदान्तको मूल पद्धति अध्यारोप-अपवाद हो: सत्यमाथि आरोपित भ्रम चिनि शान्त विवेकले हटाउनु—जसबाट स्वयं-सिद्ध आत्मा स्पष्ट रहन्छ।',
      sourceInsightEn:
          'The Self alone is real; all else is dependent appearance (Mithyā).',
      sourceInsightHi:
          'आत्मा ही सत्य है; तद्भिन्न समस्त प्रतीति आश्रित (मिथ्या) है।',
      sourceInsightNe:
          'आत्मा नै सत्य हो; त्यसभन्दा भिन्न प्रतीति आश्रित (मिथ्या) हो।',
      inquiryQuestionEn:
          'When every borrowed label is set down, what shines without support?',
      inquiryQuestionHi: 'हर उधार ली गई पहचान हटने पर बिना सहारे कौन चमकता है?',
      inquiryQuestionNe: 'हरेक उधारो पहिचान हट्दा बिना सहारा को चम्किन्छ?',
      experiencePromptEn:
          'Which superimposed label loosened most naturally today?',
      experiencePromptHi: 'अपवाद-विचार में कौन-सी आरोपित धारणा सबसे सहज छूटी?',
      experiencePromptNe: 'अपवाद-विचारमा कुन आरोपित धारणा सबैभन्दा सहज छुट्यो?',
      steps: [
        SadhanaStep(
          titleEn: 'See the Overlay',
          titleHi: 'आरोप को देखें',
          titleNe: 'आरोपलाई हेर्नुहोस्',
          instructionEn: 'Notice one passing state glued onto "I am"—like tired, behind, or proud.',
          instructionHi:
              'सरल "मैं हूँ" पर चिपकाई किसी अस्थायी अवस्था को पहचानें।',
          instructionNe:
              'सरल "म छु" मा टाँसिएको कुनै अस्थायी अवस्थालाई चिन्नुहोस्।',
          inquiryEn:
              'Did this state arrive upon Awareness, or is it my essence?',
          inquiryHi: 'यह अवस्था बाहर से आई है, या मेरा नित्य स्वरूप है?',
          inquiryNe: 'यो अवस्था बाहिरबाट आएको हो, कि मेरो नित्य स्वरूप हो?',
          icon: Icons.filter_none_outlined,
        ),
        SadhanaStep(
          titleEn: 'Borrowed Being',
          titleHi: 'आश्रित प्रतीति',
          titleNe: 'आश्रित प्रतीति',
          instructionEn: 'Like a wave borrowing existence from water, no mood stands without Awareness.',
          instructionHi:
              'जल के आश्रित तरंग की तरह कोई भी भाव चेतना के बिना नहीं टिकता।',
          instructionNe: 'जलमा आश्रित छाल झैँ कुनै भाव चेतनाबिना टिक्न सक्दैन।',
          inquiryEn:
              'Does appearance support Awareness, or Awareness support it?',
          inquiryHi: 'प्रतीति चेतना को थामती है, या चेतना प्रतीति को?',
          inquiryNe: 'प्रतीतिले चेतना थाम्छ, कि चेतनाले प्रतीतिलाई?',
          icon: Icons.balance_outlined,
        ),
        SadhanaStep(
          titleEn: 'Apavāda — Release',
          titleHi: 'अपवाद · शांत निषेध',
          titleNe: 'अपवाद · शान्त निषेध',
          instructionEn: 'Without struggle, loosen the grip: not this tension, not this passing story.',
          instructionHi:
              'बिना संघर्ष पकड़ ढीली करें: न यह तनाव मैं हूँ, न यह क्षणिक कथा।',
          instructionNe:
              'संघर्षबिना पकड खुकुलो पार्नुहोस्: न यो तनाव म हुँ, न यो कथा।',
          inquiryEn: 'What happens to a projection when no longer claimed?',
          inquiryHi: 'स्वामित्व हटते ही आरोपित भ्रम कहाँ ठहरता है?',
          inquiryNe: 'स्वामित्व हट्नासाथ आरोपित भ्रम कहाँ टिक्छ?',
          icon: Icons.layers_clear_outlined,
        ),
        SadhanaStep(
          titleEn: 'Unborrowed Substrate',
          titleHi: 'स्वयं-सिद्ध अधिष्ठान',
          titleNe: 'स्वयं-सिद्ध अधिष्ठान',
          instructionEn: 'Rest in what cannot be negated—the living Presence witnessing all.',
          instructionHi:
              'जिसका निषेध असम्भव है, उसी प्रत्यक्ष साक्षी उपस्थिति में ठहरें।',
          instructionNe: 'जसको निषेध असम्भव छ, त्यही प्रत्यक्ष साक्षी उपस्थितिमा अडिनुहोस्।',
          inquiryEn: 'Can the silent Witness ever be negated by thought?',
          inquiryHi: 'क्या मौन साक्षी का कभी किसी विचार से निषेध सम्भव है?',
          inquiryNe: 'के मौन साक्षीको कुनै विचारद्वारा निषेध सम्भव छ?',
          icon: Icons.wb_twilight_rounded,
        ),
      ],
    ),
    SadhanaPractice(
      id: 'anvaya_vyatireka',
      category: SadhanaCategory.dhyana,
      icon: Icons.timeline_rounded,
      durationMinutes: 6,
      sourceVerseId: 'brihadaranyaka_2_4_5',
      sourceRefEn: 'Bṛhadāraṇyaka Upaniṣad 2.4.5',
      sourceRefHi: 'बृहदारण्यक उपनिषद् २.४.५',
      sourceRefNe: 'बृहदारण्यक उपनिषद् २.४.५',
      titleEn: 'What Stays, What Departs (Anvaya–Vyatireka)',
      titleHi: 'अन्वय–व्यतिरेक ध्यान',
      titleNe: 'अन्वय–व्यतिरेक ध्यान',
      traditionTagEn: 'Bṛhadāraṇyaka · Continuity Inquiry',
      traditionTagHi: 'बृहदारण्यक · अन्वय-व्यतिरेक',
      traditionTagNe: 'बृहदारण्यक · अन्वय-व्यतिरेक',
      subtitleEn: 'Distinguish the unbroken thread of Awareness from every departing chapter.',
      subtitleHi:
          'बदलते अध्यायों के बीच अविच्छिन्न चेतन-सूत्र में शांत स्थिति।',
      subtitleNe: 'बदलिने अध्यायहरूबीच अविच्छिन्न चेतन-सूत्रमा शान्त स्थिति।',
      essenceEn: 'Anvaya–Vyatireka traces what stays constant (Anvaya) while experiences depart (Vyatireka), leading straight to Bṛhadāraṇyaka’s call: hear, reflect, and abide in the Self.',
      essenceHi: 'अन्वय-व्यतिरेक दिखाता है कि अवस्थाएँ विदा होती हैं पर साक्षी सतत रहता है—यही बृहदारण्यक के श्रवण, मनन और निदिध्यासन का हृदय है।',
      essenceNe: 'अन्वय-व्यतिरेकले देखाउँछ कि अवस्थाहरू जान्छन् तर साक्षी सतत रहन्छ—यही बृहदारण्यकको श्रवण, मनन र निदिध्यासनको मर्म हो।',
      sourceInsightEn: 'For the love of the Self is all dear; the Self is to be heard, reflected on, and meditated upon.',
      sourceInsightHi: 'आत्मा के लिए ही सब प्रिय है; आत्मा का श्रवण, मनन और निदिध्यासन करना चाहिए।',
      sourceInsightNe: 'आत्माका लागि नै सब प्रिय छ; आत्माको श्रवण, मनन र निदिध्यासन गर्नुपर्छ।',
      inquiryQuestionEn: 'Across childhood, yesterday, and this breath, what has never departed?',
      inquiryQuestionHi:
          'बचपन, कल और आज की इस श्वास के बीच कौन कभी विदा नहीं हुआ?',
      inquiryQuestionNe:
          'बाल्यकाल, हिजो र आजको यस श्वासबीच को कहिल्यै बिदा भएन?',
      experiencePromptEn: 'What felt steady when resting in the unbroken thread rather than chapters?',
      experiencePromptHi:
          'घटनाओं के बजाय अविच्छिन्न सूत्र में ठहरने पर कैसा अनुभव हुआ?',
      experiencePromptNe:
          'घटनाको सट्टा अविच्छिन्न सूत्रमा अडिँदा कस्तो अनुभव भयो?',
      steps: [
        SadhanaStep(
          titleEn: 'Three Chapters',
          titleHi: 'जीवन के तीन अध्याय',
          titleNe: 'जीवनका तीन अध्याय',
          instructionEn: 'Glance briefly at childhood, years past, and today—every outer detail changed.',
          instructionHi:
              'बचपन, बीते वर्ष और आज को स्मरण करें—हर बाहरी रूप बदल चुका है।',
          instructionNe: 'बाल्यकाल, बितेका वर्ष र आज सम्झनुहोस्—हरेक बाहिरी रूप बदलिसक्यो।',
          inquiryEn: 'Who recognizes all three chapters as known?',
          inquiryHi: 'तीनों अध्यायों को एक साथ जानने वाला कौन है?',
          inquiryNe: 'तीनै अध्यायलाई एकैसाथ जान्ने को हो?',
          icon: Icons.history_toggle_off_rounded,
        ),
        SadhanaStep(
          titleEn: 'Departing Moods',
          titleHi: 'विदा होते भाव',
          titleNe: 'बिदा हुने भाव',
          instructionEn: 'Joys and sorrows arrived and left cleanly, without taking you away.',
          instructionHi:
              'अनेक हर्ष और विषाद आए और आपको साथ लिए बिना शांत हो गए।',
          instructionNe: 'अनेक हर्ष र विषाद आए र तपाईंलाई नलगी शान्त भए।',
          inquiryEn: 'If a state departs while I remain, can it be me?',
          inquiryHi: 'जो चला जाता है और मैं रहता हूँ, क्या वह मेरा स्वरूप है?',
          inquiryNe: 'जे जान्छ र म रहन्छु, के त्यो मेरो स्वरूप हो र?',
          icon: Icons.waves_rounded,
        ),
        SadhanaStep(
          titleEn: 'Unbroken Thread',
          titleHi: 'अविच्छिन्न सूत्र',
          titleNe: 'अविच्छिन्न सूत्र',
          instructionEn: 'Attend to the quiet Awareness present across every state without effort.',
          instructionHi: 'प्रत्येक दशा में बिना प्रयास उपस्थित निर्मल चेतन-सूत्र पर टिकें।',
          instructionNe: 'प्रत्येक अवस्थामा बिना प्रयास उपस्थित निर्मल चेतन-सूत्रमा टिकिरहनुहोस्।',
          inquiryEn: 'Was there ever a moment where Awareness was absent?',
          inquiryHi: 'क्या कभी कोई क्षण इस बोध से रहित रहा है?',
          inquiryNe: 'के कहिल्यै कुनै क्षण यस बोधबाट रहित रह्यो र?',
          icon: Icons.linear_scale_rounded,
        ),
        SadhanaStep(
          titleEn: 'Home in the Self',
          titleHi: 'आत्म-विश्राम',
          titleNe: 'आत्म-विश्राम',
          instructionEn: 'Breathe softly as that constant Presence—the quiet source of all peace.',
          instructionHi: 'उसी नित्य उपस्थिति में शांत श्वास लें—जो समस्त प्रेम और शांति का मूल है।',
          instructionNe: 'त्यही नित्य उपस्थितिमा शान्त श्वास लिनुहोस्—जो समस्त शान्तिको मूल हो।',
          inquiryEn: 'Where does restlessness go when home is recognized?',
          inquiryHi: 'अपना घर पहचान लेते ही भटकाव कहाँ शेष रहता है?',
          inquiryNe: 'आफ्नो घर चिनिसकेपछि भड्काव कहाँ बाँकी रहन्छ?',
          icon: Icons.spa_outlined,
        ),
      ],
    ),
    SadhanaPractice(
      id: 'manana_crucible',
      category: SadhanaCategory.mahavakya,
      icon: Icons.psychology_alt_outlined,
      durationMinutes: 7,
      sourceVerseId: 'brahma_sutra_1_1_1',
      sourceRefEn: 'Brahma Sūtra 1.1.1',
      sourceRefHi: 'ब्रह्मसूत्र १.१.१',
      sourceRefNe: 'ब्रह्मसूत्र १.१.१',
      titleEn: 'Resolving Doubt Through Manana',
      titleHi: 'मनन एवं संशय-निवृत्ति',
      titleNe: 'मनन तथा संशय-निवृत्ति',
      traditionTagEn: 'Brahma Sūtras · Reasoned Reflection',
      traditionTagHi: 'ब्रह्मसूत्र · युक्तियुक्त मनन',
      traditionTagNe: 'ब्रह्मसूत्र · युक्तियुक्त मनन',
      subtitleEn: 'Bring an honest doubt into calm daylight until understanding stands unshaken.',
      subtitleHi:
          'ईमानदार संशय को शांत युक्ति और प्रत्यक्ष अनुभव से निर्मल करें।',
      subtitleNe:
          'इमानदार संशयलाई शान्त युक्ति र प्रत्यक्ष अनुभवले निर्मल पार्नुहोस्।',
      essenceEn: 'Vedānta never asks for blind belief. Manana welcomes honest doubt into clear light and tests it against direct experience until conviction becomes effortless.',
      essenceHi: 'वेदान्त अन्धविश्वास नहीं माँगता। मनन सच्चे संशय को प्रत्यक्ष अनुभव की कसौटी पर परखकर अद्वैत निश्चय को अचल बनाता है।',
      essenceNe: 'वेदान्तले अन्धविश्वास माग्दैन। मननले साँचो संशयलाई प्रत्यक्ष अनुभवमा जाँचेर अद्वैत निश्चयलाई अचल बनाउँछ।',
      sourceInsightEn: 'Athāto Brahmajijñāsā — Now, therefore, the earnest inquiry into infinite Reality.',
      sourceInsightHi:
          'अथातो ब्रह्मजिज्ञासा — अब अनन्त सत्य ब्रह्म की गम्भीर जिज्ञासा।',
      sourceInsightNe:
          'अथातो ब्रह्मजिज्ञासा — अब अनन्त सत्य ब्रह्मको गम्भीर जिज्ञासा।',
      inquiryQuestionEn: 'Does my doubt survive when I inspect the Awareness knowing the doubt?',
      inquiryQuestionHi:
          'संशय को जानने वाली चेतना को देखने पर क्या संशय टिकता है?',
      inquiryQuestionNe: 'संशय जान्ने चेतनालाई हेर्दा के संशय टिकिरहन्छ र?',
      experiencePromptEn:
          'Which honest question did you examine, and what clarity opened?',
      experiencePromptHi: 'आज किस संशय का निरीक्षण किया और क्या स्पष्टता मिली?',
      experiencePromptNe:
          'आज कुन संशयको निरीक्षण गर्नुभयो र के स्पष्टता मिल्यो?',
      steps: [
        SadhanaStep(
          titleEn: 'Honest Doubt',
          titleHi: 'सच्चा पूर्वपक्ष',
          titleNe: 'साँचो पूर्वपक्ष',
          instructionEn: 'Invite one honest question into the open without guilt or haste.',
          instructionHi:
              'बिना संकोच मन के एक वास्तविक संशय को शांत प्रकाश में रखें।',
          instructionNe:
              'बिना संकोच मनको एउटा वास्तविक संशय शान्त उज्यालोमा राख्नुहोस्।',
          inquiryEn: 'What hidden assumption sits beneath this doubt?',
          inquiryHi: 'इस संशय के नीचे कौन-सी अनदेखी मान्यता छिपी है?',
          inquiryNe: 'यस संशयमुनि कुन नदेखिएको मान्यता लुकेको छ?',
          icon: Icons.help_outline_rounded,
        ),
        SadhanaStep(
          titleEn: 'Wave & Ocean',
          titleHi: 'व्यवहार और परमार्थ',
          titleNe: 'व्यवहार र परमार्थ',
          instructionEn: 'Distinguish changing surface waves from the undivided ocean beneath.',
          instructionHi: 'ऊपर टकराती लहरों (व्यवहार) और नीचे अखंड सागर (परमार्थ) का भेद देखें।',
          instructionNe: 'माथि ठोक्किने छाल (व्यवहार) र तलको अखण्ड सागर (परमार्थ) छुट्याउनुहोस्।',
          inquiryEn: 'Do shifting waves ever fracture the ocean’s water?',
          inquiryHi: 'क्या लहरों की हलचल से सागर का जल कभी टूटता है?',
          inquiryNe: 'के छालको हलचलले सागरको पानी कहिल्यै भाँचिन्छ र?',
          icon: Icons.compare_arrows_rounded,
        ),
        SadhanaStep(
          titleEn: 'Direct Verification',
          titleHi: 'प्रत्यक्ष परीक्षण',
          titleNe: 'प्रत्यक्ष परीक्षण',
          instructionEn: 'Notice right now: even doubt itself is clearly known by calm Awareness.',
          instructionHi:
              'अभी देखें: संशय को भी निर्मल चेतना स्पष्ट रूप से जान रही है।',
          instructionNe:
              'अहिले हेर्नुहोस्: संशयलाई पनि निर्मल चेतनाले स्पष्ट जानिरहेछ।',
          inquiryEn: 'Is the knower of confusion ever confused?',
          inquiryHi: 'भ्रम को जानने वाला साक्षी क्या स्वयं भ्रमित है?',
          inquiryNe: 'भ्रमलाई जान्ने साक्षी के आफैँ भ्रमित छ र?',
          icon: Icons.lightbulb_outline_rounded,
        ),
        SadhanaStep(
          titleEn: 'Quiet Conviction',
          titleHi: 'निःसंशय विश्राम',
          titleNe: 'निःसंशय विश्राम',
          instructionEn:
              'Let mental debate subside into silent, self-evident Presence.',
          instructionHi:
              'तर्क को विराम दें और स्वयं-सिद्ध शांत उपस्थिति में ठहर जाएँ।',
          instructionNe:
              'तर्कलाई विश्राम दिई स्वयं-सिद्ध शान्त उपस्थितिमा अडिनुहोस्।',
          inquiryEn: 'How still is the mind when nothing needs defending?',
          inquiryHi: 'जब किसी तर्क की रक्षा न करनी हो, तो मन कितना शांत है?',
          inquiryNe: 'जब कुनै तर्कको बचाउ गर्नु पर्दैन, तब मन कति शान्त छ?',
          icon: Icons.verified_outlined,
        ),
      ],
    ),
    SadhanaPractice(
      id: 'vasana_kshaya',
      category: SadhanaCategory.karma,
      icon: Icons.air_rounded,
      durationMinutes: 5,
      sourceVerseId: 'ashtavakra_gita_10_4',
      sourceRefEn: 'Aṣṭāvakra Gītā 10.4',
      sourceRefHi: 'अष्टावक्र गीता १०.४',
      sourceRefNe: 'अष्टावक्र गीता १०.४',
      titleEn: 'Loosening Subtle Cravings (Vāsanā-Kṣaya)',
      titleHi: 'वासना-क्षय अभ्यास',
      titleNe: 'वासना-क्षय अभ्यास',
      traditionTagEn: 'Jīvanmukti · Dissolving Compulsions',
      traditionTagHi: 'जीवन्मुक्ति · वासना-क्षय',
      traditionTagNe: 'जीवन्मुक्ति · वासना-क्षय',
      subtitleEn:
          'Unfasten fixation on body, public approval, and mere concepts.',
      subtitleHi: 'देह, लोक-प्रशंसा और कोरे शब्द-संग्रह की पकड़ ढीली करना।',
      subtitleNe: 'देह, लोक-प्रशंसा र कोरो शब्द-सङ्ग्रहको पकड खुकुलो पार्नु।',
      essenceEn: 'Living freedom blossoms as three subtle compulsions soften: obsession with body, hunger for approval, and clinging to dry concepts over silent being.',
      essenceHi: 'जीवन्मुक्ति तब खिलती है जब देह-वासना, लोक-वासना और कोरी शास्त्र-वासना की पकड़ शांत मौन में ढीली पड़ जाती है।',
      essenceNe: 'जीवन्मुक्ति तब खुल्छ जब देह-वासना, लोक-वासना र कोरो शास्त्र-वासनाको पकड शान्त मौनमा खुकुलो हुन्छ।',
      sourceInsightEn: 'Bondage is nothing other than craving; its relinquishment is called liberation.',
      sourceInsightHi:
          'वासना ही बन्धन है, और उसका शांत त्याग ही मोक्ष कहलाता है।',
      sourceInsightNe:
          'वासना नै बन्धन हो, र त्यसको शान्त त्याग नै मोक्ष कहलिन्छ।',
      inquiryQuestionEn: 'Which subtle craving for image or approval can I unfasten right now?',
      inquiryQuestionHi:
          'छवि या प्रशंसा की किस सूक्ष्म पकड़ को मैं अभी छोड़ सकता हूँ?',
      inquiryQuestionNe:
          'छवि वा प्रशंसाको कुन सूक्ष्म पकड म अहिले छोड्न सक्छु?',
      experiencePromptEn:
          'Which subtle habit loosened most noticeably during this sitting?',
      experiencePromptHi:
          'इस साधना में कौन-सी सूक्ष्म वासना स्पष्ट दिखकर ढीली हुई?',
      experiencePromptNe:
          'यस साधनामा कुन सूक्ष्म वासना स्पष्ट देखिएर खुकुलो भयो?',
      steps: [
        SadhanaStep(
          titleEn: 'Body-Fixation',
          titleHi: 'देह-वासना',
          titleNe: 'देह-वासना',
          instructionEn: 'Care kindly for the body as a vessel, without shrinking yourself to it.',
          instructionHi: 'शरीर की सहज देखभाल एक पात्र की तरह करें, स्वयं को उसमें सीमित न मानें।',
          instructionNe: 'शरीरको सहज हेरचाह पात्र झैँ गर्नुहोस्, आफूलाई त्यसमा सीमित नठान्नुहोस्।',
          inquiryEn:
              'Can I honor the vessel without mistaking it for the Self?',
          inquiryHi: 'क्या पात्र को मैं माने बिना उसकी देखभाल सम्भव है?',
          inquiryNe: 'के पात्रलाई म नठानीकन त्यसको हेरचाह सम्भव छ?',
          icon: Icons.accessibility_new_rounded,
        ),
        SadhanaStep(
          titleEn: 'Approval-Seeking',
          titleHi: 'लोक-वासना',
          titleNe: 'लोक-वासना',
          instructionEn: 'Watch the urge for praise or fear of opinion melt in quiet honesty.',
          instructionHi:
              'प्रशंसा की लालसा और लोक-भय को शांत ईमानदारी में पिघलते देखें।',
          instructionNe: 'प्रशंसाको लालसा र लोक-भयलाई शान्त इमानदारीमा पग्लिएको हेर्नुहोस्।',
          inquiryEn: 'Who am I when no one is applauding or judging?',
          inquiryHi: 'जब कोई प्रशंसा या निन्दा न करे, तब मैं कौन हूँ?',
          inquiryNe: 'जब कसैले प्रशंसा वा निन्दा गर्दैन, तब म को हुँ?',
          icon: Icons.groups_outlined,
        ),
        SadhanaStep(
          titleEn: 'Concept-Clinging',
          titleHi: 'शास्त्र-वासना',
          titleNe: 'शास्त्र-वासना',
          instructionEn: 'Set down spiritual words too. Look directly at the moon they point to.',
          instructionHi:
              'शब्दों का संग्रह भी बिसा दें; सीधे उस शांत चन्द्रमा को देखें।',
          instructionNe: 'शब्दको सङ्ग्रह पनि बिसाउनुहोस्; सिधै त्यो शान्त चन्द्रमा हेर्नुहोस्।',
          inquiryEn: 'Do I want to collect concepts, or rest in clarity?',
          inquiryHi: 'मुझे विचार बटोरने हैं या प्रत्यक्ष शांति में जीना है?',
          inquiryNe: 'मलाई विचार बटुल्नु छ कि प्रत्यक्ष शान्तिमा जिउनु छ?',
          icon: Icons.auto_stories_outlined,
        ),
        SadhanaStep(
          titleEn: 'Desireless Ease',
          titleHi: 'निःस्पृह सहजता',
          titleNe: 'निःस्पृह सहजता',
          instructionEn: 'Ask nothing from body, world, or mind right now. Breathe in freedom.',
          instructionHi: 'इस क्षण देह, जगत या मन से कुछ न माँगें। सहज मुक्ति में साँस लें।',
          instructionNe: 'यस क्षण देह, संसार वा मनसँग केही नमाग्नुहोस्। सहज मुक्तिमा श्वास लिनुहोस्।',
          inquiryEn: 'Is anything missing in this ungrasping stillness?',
          inquiryHi: 'पकड़-रहित इस मौन में क्या कुछ भी कम है?',
          inquiryNe: 'पकड-रहित यस मौनमा के केही अपूरो छ र?',
          icon: Icons.air_rounded,
        ),
      ],
    ),
    SadhanaPractice(
      id: 'sadhana_chatushtaya',
      category: SadhanaCategory.viveka,
      icon: Icons.compass_calibration_outlined,
      durationMinutes: 6,
      sourceVerseId: 'tattvabodha_1_2',
      sourceRefEn: 'Tattva Bodha 1.2',
      sourceRefHi: 'तत्त्वबोध १.२',
      sourceRefNe: 'तत्त्वबोध १.२',
      titleEn: 'Fourfold Inner Readiness (Sādhana-Chatuṣṭaya)',
      titleHi: 'साधन-चतुष्टय निरीक्षण',
      titleNe: 'साधन-चतुष्टय निरीक्षण',
      traditionTagEn: 'Tattva Bodha · Seeker Qualification',
      traditionTagHi: 'तत्त्वबोध · अन्तःकरण परिपाक',
      traditionTagNe: 'तत्त्वबोध · अन्तःकरण परिपाक',
      subtitleEn: 'Tend the four classical pillars: discernment, dispassion, inner poise, and longing.',
      subtitleHi:
          'विवेक, वैराग्य, षट्-सम्पत्ति और मुमुक्षुत्व का शांत आत्म-निरीक्षण।',
      subtitleNe:
          'विवेक, वैराग्य, षट्-सम्पत्ति र मुमुक्षुत्वको शान्त आत्म-निरीक्षण।',
      essenceEn: 'Ādi Śaṅkara names four living foundations that ripen the mind for Self-knowledge: Viveka, Vairāgya, the sixfold inner quietude, and sincere Mumukṣutva.',
      essenceHi: 'आदि शङ्कराचार्य आत्मज्ञान के लिए अन्तःकरण को पकाने वाले चार आधार बताते हैं: विवेक, वैराग्य, शमादि षट्-सम्पत्ति और सच्ची मुमुक्षुता।',
      essenceNe: 'आदि शङ्कराचार्यले आत्मज्ञानका लागि अन्तःकरण पकाउने चार आधार बताउनुहुन्छ: विवेक, वैराग्य, शमादि षट्-सम्पत्ति र सच्चा मुमुक्षुता।',
      sourceInsightEn: 'Discrimination, dispassion, the sixfold wealth of calm, and longing for freedom form the fourfold readiness.',
      sourceInsightHi:
          'विवेक, वैराग्य, शमादि षट्-सम्पत्ति और मुमुक्षुत्व—ये चार साधन हैं।',
      sourceInsightNe:
          'विवेक, वैराग्य, शमादि षट्-सम्पत्ति र मुमुक्षुत्व—यी चार साधन हुन्।',
      inquiryQuestionEn:
          'Which of these four quiet pillars asks for my care today?',
      inquiryQuestionHi:
          'इन चार स्तम्भों में से आज किसे मेरे शांत पोषण की आवश्यकता है?',
      inquiryQuestionNe:
          'यी चार स्तम्भमध्ये आज कसलाई मेरो शान्त पोषण आवश्यक छ?',
      experiencePromptEn:
          'Which pillar of Sādhana-Chatuṣṭaya spoke most clearly to you today?',
      experiencePromptHi:
          'आज साधन-चतुष्टय का कौन-सा स्तम्भ सबसे अधिक जीवन्त लगा?',
      experiencePromptNe:
          'आज साधन-चतुष्टयको कुन स्तम्भ सबैभन्दा जीवन्त लाग्यो?',
      steps: [
        SadhanaStep(
          titleEn: 'Viveka — Discernment',
          titleHi: 'विवेक',
          titleNe: 'विवेक',
          instructionEn: 'Separate passing circumstance from timeless Awareness with clear eyes.',
          instructionHi: 'बदलती परिस्थितियों को अचल चेतना से निर्मल दृष्टि द्वारा अलग देखें।',
          instructionNe: 'बदलिँदो परिस्थितिलाई अचल चेतनाबाट निर्मल दृष्टिले अलग हेर्नुहोस्।',
          inquiryEn: 'Where am I seeking permanence inside the temporary?',
          inquiryHi: 'मैं किस अस्थायी वस्तु में स्थायी आश्रय ढूँढ रहा हूँ?',
          inquiryNe: 'म कुन अस्थायी वस्तुमा स्थायी आश्रय खोज्दैछु?',
          icon: Icons.flare_outlined,
        ),
        SadhanaStep(
          titleEn: 'Vairāgya — Freedom',
          titleHi: 'वैराग्य',
          titleNe: 'वैराग्य',
          instructionEn: 'Loosen the belief that the next acquisition will finally complete you.',
          instructionHi:
              'यह भ्रम छोड़ें कि कोई अगला बाहरी भोग आपको पूर्ण कर देगा।',
          instructionNe: 'अर्को बाहिरी प्राप्तिले मलाई पूर्ण बनाउँछ भन्ने भ्रम छोड्नुहोस्।',
          inquiryEn: 'What distraction loses power when seen clearly?',
          inquiryHi: 'स्पष्ट देखते ही किस आकर्षण की पकड़ ढीली पड़ती है?',
          inquiryNe: 'स्पष्ट हेर्नासाथ कुन आकर्षणको पकड खुकुलो हुन्छ?',
          icon: Icons.water_drop_outlined,
        ),
        SadhanaStep(
          titleEn: 'Ṣaṭ-Sampatti — Quietude',
          titleHi: 'शमादि षट्-सम्पत्ति',
          titleNe: 'शमादि षट्-सम्पत्ति',
          instructionEn: 'Invite calm mind (Śama), poised senses (Dama), forbearance, and trust.',
          instructionHi: 'मन की शांति (शम), इन्द्रिय-संयम (दम), सहनशीलता और श्रद्धा जगाएँ।',
          instructionNe: 'मनको शान्ति (शम), इन्द्रिय-संयम (दम), सहनशीलता र श्रद्धा जगाउनुहोस्।',
          inquiryEn: 'Which inner treasure would bless today most?',
          inquiryHi: 'इनमें से कौन-सा गुण आज मेरे दिन को संवार देगा?',
          inquiryNe: 'यिनमध्ये कुन गुणले आज मेरो दिन उज्यालो बनाउला?',
          icon: Icons.diamond_outlined,
        ),
        SadhanaStep(
          titleEn: 'Mumukṣutva — Flame of Truth',
          titleHi: 'मुमुक्षुत्व',
          titleNe: 'मुमुक्षुत्व',
          instructionEn: 'Feel the quiet, unforced longing to know yourself completely free.',
          instructionHi:
              'यहीं-अभी स्वयं को पूर्ण मुक्त जानने की शांत अभीप्सा अनुभव करें।',
          instructionNe: 'यहीँ-अहिले आफूलाई पूर्ण मुक्त जान्ने शान्त अभीप्सा अनुभव गर्नुहोस्।',
          inquiryEn: 'What simplifies when freedom matters more than applause?',
          inquiryHi: 'प्रशंसा से ऊपर मुक्ति को रखते ही जीवन कितना सरल होता है?',
          inquiryNe: 'प्रशंसाभन्दा माथि मुक्तिलाई राख्दा जीवन कति सरल हुन्छ?',
          icon: Icons.brightness_7_outlined,
        ),
      ],
    ),
    ..._everydaySadhanas,
  ];
}
