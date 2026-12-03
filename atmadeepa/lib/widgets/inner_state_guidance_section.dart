import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../screens/inner_state_guidance_screen.dart';
import '../services/cloud_asset_manager.dart';
import '../ui_components.dart';
import 'access_notice.dart';

export '../screens/inner_state_guidance_screen.dart';

/// Represents a single interactive step in the 3-step offline self-inquiry flow.
class InnerPracticeStep {
  const InnerPracticeStep({
    required this.labelEn,
    required this.labelHi,
    required this.labelNe,
    required this.tagEn,
    required this.tagHi,
    required this.tagNe,
    required this.bodyEn,
    required this.bodyHi,
    required this.bodyNe,
    required this.icon,
  });

  final String labelEn;
  final String labelHi;
  final String labelNe;
  final String tagEn;
  final String tagHi;
  final String tagNe;
  final String bodyEn;
  final String bodyHi;
  final String bodyNe;
  final IconData icon;

  String labelFor(AppLanguage lang) => switch (lang) {
    AppLanguage.hindi => labelHi,
    AppLanguage.nepali => labelNe,
    AppLanguage.english => labelEn,
  };

  String tagFor(AppLanguage lang) => switch (lang) {
    AppLanguage.hindi => tagHi,
    AppLanguage.nepali => tagNe,
    AppLanguage.english => tagEn,
  };

  String bodyFor(AppLanguage lang) => switch (lang) {
    AppLanguage.hindi => bodyHi,
    AppLanguage.nepali => bodyNe,
    AppLanguage.english => bodyEn,
  };
}

/// Complete data model for each of the 9 Inner States (Navabhava / Antahkarana).
class InnerStateItem {
  const InnerStateItem({
    required this.id,
    required this.titleEn,
    required this.titleHi,
    required this.titleNe,
    required this.fullTitleEn,
    required this.fullTitleHi,
    required this.fullTitleNe,
    required this.badgeEn,
    required this.badgeHi,
    required this.badgeNe,
    required this.acharyaTopicTitleEn,
    required this.sanskrit,
    required this.icon,
    required this.verseId,
    required this.femaleAsset,
    required this.maleAsset,
    required this.lightAccent,
    required this.darkAccent,
    required this.empathyMirrorEn,
    required this.empathyMirrorHi,
    required this.empathyMirrorNe,
    required this.analogyTitleEn,
    required this.analogyTitleHi,
    required this.analogyTitleNe,
    required this.analogyBodyEn,
    required this.analogyBodyHi,
    required this.analogyBodyNe,
    required this.sankalpaSanskrit,
    required this.sankalpaMeaningEn,
    required this.sankalpaMeaningHi,
    required this.sankalpaMeaningNe,
    required this.steps,
    required this.starterPromptsEn,
    required this.starterPromptsHi,
    required this.starterPromptsNe,
  });

  final String id;
  final String titleEn;
  final String titleHi;
  final String titleNe;
  final String fullTitleEn;
  final String fullTitleHi;
  final String fullTitleNe;
  final String badgeEn;
  final String badgeHi;
  final String badgeNe;
  final String acharyaTopicTitleEn;
  final String sanskrit;
  final IconData icon;
  final String verseId;
  final String femaleAsset;
  final String maleAsset;
  final Color lightAccent;
  final Color darkAccent;

  final String empathyMirrorEn;
  final String empathyMirrorHi;
  final String empathyMirrorNe;

  final String analogyTitleEn;
  final String analogyTitleHi;
  final String analogyTitleNe;
  final String analogyBodyEn;
  final String analogyBodyHi;
  final String analogyBodyNe;

  final String sankalpaSanskrit;
  final String sankalpaMeaningEn;
  final String sankalpaMeaningHi;
  final String sankalpaMeaningNe;

  final List<InnerPracticeStep> steps;
  final List<String> starterPromptsEn;
  final List<String> starterPromptsHi;
  final List<String> starterPromptsNe;

  /// Resolves the gender-specific illustration asset.
  /// Uses 'male' ONLY when explicitly set to 'male' in Profile Settings;
  /// defaults to 'female' whenever 'female', 'other', or unset (null).
  String assetForGender(String? gender) {
    if (gender?.trim().toLowerCase() == 'male') {
      return maleAsset;
    }
    return femaleAsset;
  }

  Color accentFor(bool isDark) => isDark ? darkAccent : lightAccent;

  String titleFor(AppLanguage lang) => switch (lang) {
    AppLanguage.hindi => titleHi,
    AppLanguage.nepali => titleNe,
    AppLanguage.english => titleEn,
  };

  String fullTitleFor(AppLanguage lang) => switch (lang) {
    AppLanguage.hindi => fullTitleHi,
    AppLanguage.nepali => fullTitleNe,
    AppLanguage.english => fullTitleEn,
  };

  String badgeFor(AppLanguage lang) => switch (lang) {
    AppLanguage.hindi => badgeHi,
    AppLanguage.nepali => badgeNe,
    AppLanguage.english => badgeEn,
  };

  String empathyFor(AppLanguage lang) => switch (lang) {
    AppLanguage.hindi => empathyMirrorHi,
    AppLanguage.nepali => empathyMirrorNe,
    AppLanguage.english => empathyMirrorEn,
  };

  String analogyTitleFor(AppLanguage lang) => switch (lang) {
    AppLanguage.hindi => analogyTitleHi,
    AppLanguage.nepali => analogyTitleNe,
    AppLanguage.english => analogyTitleEn,
  };

  String analogyBodyFor(AppLanguage lang) => switch (lang) {
    AppLanguage.hindi => analogyBodyHi,
    AppLanguage.nepali => analogyBodyNe,
    AppLanguage.english => analogyBodyEn,
  };

  String sankalpaMeaningFor(AppLanguage lang) => switch (lang) {
    AppLanguage.hindi => sankalpaMeaningHi,
    AppLanguage.nepali => sankalpaMeaningNe,
    AppLanguage.english => sankalpaMeaningEn,
  };

  List<String> starterPromptsFor(AppLanguage lang) => switch (lang) {
    AppLanguage.hindi => starterPromptsHi,
    AppLanguage.nepali => starterPromptsNe,
    AppLanguage.english => starterPromptsEn,
  };

  /// All 9 canonical inner states.
  static List<InnerStateItem> get allStates => kInnerStates;
}

/// The 9 canonical Inner States covering the full Antahkarana spectrum.
const List<InnerStateItem> kInnerStates = [
  // 1. RESTLESS
  InnerStateItem(
    id: 'restless',
    titleEn: 'Restless',
    titleHi: 'अशान्त',
    titleNe: 'अशान्त',
    fullTitleEn: 'Restless & Agitated Mind',
    fullTitleHi: 'अशान्त एवं चञ्चल मन',
    fullTitleNe: 'अशान्त र चञ्चल मन',
    badgeEn: 'Restless · Agitation',
    badgeHi: 'चञ्चल · विक्षेप',
    badgeNe: 'चञ्चल · विक्षेप',
    acharyaTopicTitleEn: 'Restless & Disturbed',
    sanskrit: 'चञ्चल · विक्षेप',
    icon: Icons.air_rounded,
    verseId: 'katha_1_2',
    femaleAsset: 'assets/inner_states/state_restless_female.webp',
    maleAsset: 'assets/inner_states/state_restless_male.webp',
    lightAccent: Color(0xFFB5541E),
    darkAccent: Color(0xFFF09A5E),
    empathyMirrorEn: 'Your mind feels like a wind-swept courtyard where a hundred thoughts pull in different directions at once. Do not fight the wind — step back into the stillness that watches it.',
    empathyMirrorHi: 'आपका मन इस समय हवा के झोंकों से भरे प्रांगण जैसा लग रहा है जहाँ सैकड़ों विचार एक साथ खींच रहे हैं। इस पवन से लड़ें नहीं — उस शान्त द्रष्टा में पीछे हट जाएँ जो इसे देख रहा है।',
    empathyMirrorNe: 'तपाईंको मन अहिले हावाहुरीले भरिएको आँगन जस्तै भएको छ जहाँ सयौं विचारहरू एकैसाथ तानिरहेका छन्। यो वेगसँग नलड्नुहोस् — यसलाई चुपचाप हेर्ने शान्त साक्षीमा विश्राम गर्नुहोस्।',
    analogyTitleEn: 'The Ocean & Its Waves',
    analogyTitleHi: 'समुद्र-तरंग दृष्टान्त · सागर और लहरें',
    analogyTitleNe: 'समुद्र-तरङ्ग दृष्टान्त · महासागर र छालहरू',
    analogyBodyEn: 'In Advaita Vedanta, the mind is compared to the surface of the ocean whipped by passing winds, while your true Self (Atman) is the unfathomable ocean floor. Waves rise, clash, and subside on the surface, yet the deep abyss beneath never trembles. You are the depth, not the foam.',
    analogyBodyHi: 'अद्वैत वेदान्त में मन की तुलना पवन से उठती समुद्री लहरों से की गई है, जबकि आपका वास्तविक स्वरूप (आत्मा) महासागर की अटल गहराई है। सतह पर लहरें उठती और गिरती रहती हैं, किन्तु गहराई कभी कम्पित नहीं होती। आप वह गहराई हैं, फेन नहीं।',
    analogyBodyNe: 'अद्वैत वेदान्तमा मनलाई हावाले उठाएका समुद्री छालहरूसँग तुलना गरिएको छ, जबकि तपाईंको वास्तविक स्वरूप (आत्मा) महासागरको अटल गहिराइ हो। सतहमा छालहरू उठ्छन् र बिलाउँछन्, तर गहिराइ कहिल्यै हल्लिँदैन। तपाईं त्यो गहिराइ हुनुहुन्छ।',
    sankalpaSanskrit: 'अहं निश्चलः साक्षी अस्मि, न तु चञ्चलं मनः।',
    sankalpaMeaningEn:
        'I am the unmoving Witness-Consciousness, not the restless mind.',
    sankalpaMeaningHi: 'मैं अचल साक्षी चेतना हूँ, यह चञ्चल मन नहीं।',
    sankalpaMeaningNe: 'म अचल साक्षी चेतना हुँ, यो चञ्चल मन होइन।',
    steps: [
      InnerPracticeStep(
        labelEn: 'Unclench & Exhale',
        labelHi: 'प्राण-विश्रान्ति · श्वास छोड़ें',
        labelNe: 'प्राण-विश्रान्ति · लामो श्वास छोड्नुहोस्',
        tagEn: 'Breath Awareness',
        tagHi: 'प्राण-संयम',
        tagNe: 'प्राण-संयम',
        bodyEn: 'Drop your shoulders away from your ears. Inhale gently for 4 counts, and exhale slowly for 6 counts — releasing the need to solve everything in this exact second.',
        bodyHi: 'अपने कंधों को ढीला छोड़ दें। ४ गिनती तक कोमल श्वास लें और ६ गिनती तक धीरे-धीरे छोड़ें — अभी इसी क्षण सब कुछ सुलझाने की हड़बड़ी को जाने दें।',
        bodyNe: 'आफ्नो काँधलाई खुकुलो पार्नुहोस्। ४ गन्तीसम्म बिस्तारै श्वास लिनुहोस् र ६ गन्तीसम्म लामो श्वास छोड्नुहोस् — अहिले नै सबै कुरा सुल्झाउनुपर्ने हतारोलाई त्यागिदिनुहोस्।',
        icon: Icons.spa_rounded,
      ),
      InnerPracticeStep(
        labelEn: 'Separate Seer from Seen',
        labelHi: 'दृग्-दृश्य विवेक · द्रष्टा और दृश्य का भेद',
        labelNe: 'दृग्-दृश्य विवेक · द्रष्टा र दृश्यको भेद',
        tagEn: 'Witness Inquiry',
        tagHi: 'साक्षी-विचार',
        tagNe: 'साक्षी-विचार',
        bodyEn: 'Ask inwardly: "How do I know my mind is restless?" Because something silent within you is observing the restlessness. That observer itself is completely still.',
        bodyHi: 'भीतर पूछें: "मुझे कैसे पता कि मेरा मन अशान्त है?" क्योंकि आपके भीतर कोई शान्त तत्त्व इस अशान्ति को देख रहा है। वह देखने वाला स्वयं पूर्णतः स्थिर है।',
        bodyNe: 'भित्रै सोध्नुहोस्: "मेरो मन अशान्त छ भनी मलाई कसरी थाहा भयो?" किनकि तपाईंभीत्रको कुनै शान्त तत्त्वले यो अशान्तिलाई हेरिरहेको छ। त्यो हेर्ने साक्षी आफैँमा पूर्ण शान्त छ।',
        icon: Icons.visibility_rounded,
      ),
      InnerPracticeStep(
        labelEn: 'Choose the Steadying Path',
        labelHi: 'श्रेयो-वरण · स्थिरता का चुनाव',
        labelNe: 'श्रेयो-वरण · स्थिरताको चयन',
        tagEn: 'Steady Anchor',
        tagHi: 'सङ्कल्प',
        tagNe: 'सङ्कल्प',
        bodyEn: 'Instead of chasing ten impulses (Preyas), choose one small, grounding action right now (Shreyas) and give it your undivided, unhurried presence.',
        bodyHi: 'दस आवेगों (प्रेयस्) के पीछे भागने के बजाय, अभी केवल एक छोटा, स्थिर कार्य (श्रेयस्) चुनें और उसे अपनी पूर्ण, धैर्यपूर्ण उपस्थिति दें।',
        bodyNe: 'दशवटा आवेगहरू (प्रेयस्) पछि दौडनुको सट्टा, अहिले एउटै सानो र स्थिर कार्य (श्रेयस्) रोज्नुहोस् र त्यसमा आफ्नो पूर्ण उपस्थिति दिनुहोस्।',
        icon: Icons.auto_awesome_rounded,
      ),
    ],
    starterPromptsEn: [
      'My thoughts are racing nonstop. How do I rest in the Witness?',
      'How do I stop chasing impulsive distractions (Preyas)?',
    ],
    starterPromptsHi: [
      'मेरे विचार बिना रुके दौड़ रहे हैं। मैं साक्षी भाव में कैसे टिकूँ?',
      'मैं क्षणिक भटकाव (प्रेयस्) के पीछे भागना कैसे रोकूँ?',
    ],
    starterPromptsNe: [
      'मेरा विचारहरू निरन्तर दौडिरहेका छन्। म साक्षी भावमा कसरी अडिग रहने?',
      'म क्षणिक भटकाव (प्रेयस्) पछि दौडन कसरी रोक्ने?',
    ],
  ),

  // 2. SORROW
  InnerStateItem(
    id: 'sorrow',
    titleEn: 'Sorrow',
    titleHi: 'शोक',
    titleNe: 'शोक',
    fullTitleEn: 'Grief, Sorrow & Heavy Heart',
    fullTitleHi: 'विषाद, शोक एवं भारी हृदय',
    fullTitleNe: 'विषाद, शोक र भारी मन',
    badgeEn: 'Grief · Sorrow',
    badgeHi: 'विषाद · शोक',
    badgeNe: 'विषाद · शोक',
    acharyaTopicTitleEn: 'Grief & Sorrow',
    sanskrit: 'विषाद · शोक',
    icon: Icons.water_drop_rounded,
    verseId: 'isha_7',
    femaleAsset: 'assets/inner_states/state_sorrow_female.webp',
    maleAsset: 'assets/inner_states/state_sorrow_male.webp',
    lightAccent: Color(0xFF426785),
    darkAccent: Color(0xFF88B4D8),
    empathyMirrorEn: 'When the heart aches with loss or disappointment, even the brightest day feels heavy. Remember that the entire Bhagavad Gita began not in a serene monastery, but from Arjuna\'s tears in Vishada Yoga.',
    empathyMirrorHi: 'जब हृदय किसी क्षति या पीड़ा से भारी होता है, तो उजला दिन भी बोझिल लगता है। स्मरण रखें कि सम्पूर्ण भगवद्गीता का जन्म किसी आश्रम में नहीं, अपितु अर्जुन के अश्रुओं और विषाद-योग से हुआ था।',
    empathyMirrorNe: 'जब मुटु कुनै पीडा वा बिछोडले भारी हुन्छ, उज्यालो दिन पनि बोझिलो लाग्छ। सम्झनुहोस् — सम्पूर्ण भगवद्गीताको प्रारम्भ अर्जुनको आँसु र विषाद-योगबाट नै भएको थियो।',
    analogyTitleEn: 'The Unstained Sky & Rainclouds',
    analogyTitleHi: 'आकाश-मेघ दृष्टान्त · निर्लेप आकाश और बादल',
    analogyTitleNe: 'आकाश-मेघ दृष्टान्त · निर्लेप आकाश र बादल',
    analogyBodyEn: 'Upanishadic wisdom likens your innermost Consciousness (Chidakasha) to the vast sky. Heavy rainclouds gather, pour out their rain, and pass away — yet the sky itself is never soaked, torn, or diminished. Allow the tears to fall without believing that you yourself are broken.',
    analogyBodyHi: 'उपनिषद का ज्ञान आपकी अन्तरात्मा (चिदाकाश) की तुलना विशाल नीले आकाश से करता है। भारी काले बादल घिरते हैं, जल बरसाते हैं और बिखर जाते हैं — किन्तु आकाश कभी भीगता, फटता या घटता नहीं। आंसुओं को बहने दें, पर यह मत मानिए कि आप टूट गए हैं।',
    analogyBodyNe: 'उपनिषद्को ज्ञानले तपाईंको अन्तर्चेतना (चिदाकाश) लाई विशाल आकाशसँग तुलना गर्दछ। गह्रुँगो बादल मडारिन्छ, पानी दर्काउँछ र बिलाउँछ — तर आकाश कहिल्यै भिज्दैन र टुक्रिँदैन। आँसुलाई बग्न दिनुहोस्, तर आफू टुक्रिएको भ्रम नपाल्नुहोस्।',
    sankalpaSanskrit: 'यस्मिन्त्सर्वाणि भूतान्यात्मैवाभूद्विजानतः। तत्र को मोहः कः शोक एकत्वमनुपश्यतः॥',
    sankalpaMeaningEn: 'When one realizes unity with all existence, what delusion or grief can remain?',
    sankalpaMeaningHi: 'जब ज्ञानी सभी भूतों में आत्म-एकत्व देख लेता है, तब कहाँ का मोह और कहाँ का शोक?',
    sankalpaMeaningNe: 'जब ज्ञानीले सबै प्राणीहरूमा आत्म-एकत्व देख्दछ, तब कहाँको मोह र कहाँको शोक?',
    steps: [
      InnerPracticeStep(
        labelEn: 'Permit the Feeling Without Judgment',
        labelHi: 'भाव-स्वीकृति · अश्रु को स्वीकारें',
        labelNe: 'भाव-स्वीकृति · आँसुलाई स्वीकार्नुहोस्',
        tagEn: 'Compassionate Space',
        tagHi: 'करुणा-स्थान',
        tagNe: 'करुणा-स्थान',
        bodyEn: 'Place your hand over your heart. Say gently: "It is natural to grieve; this pain is welcome to be held in silence." Stop forcing yourself to be strong.',
        bodyHi: 'अपना हाथ हृदय पर रखें। कोमलता से कहें: "दुःख होना स्वाभाविक है; यह पीड़ा भी शान्ति में धारण होने के योग्य है।" अपने आप पर कठोर होना बन्द करें।',
        bodyNe: 'आफ्नो हात मुटुमाथि राख्नुहोस्। कोमलतापूर्वक भन्नुहोस्: "दुःख लाग्नु स्वाभाविक हो; यो पीडालाई पनि शान्तिपूर्वक अङ्गाल्न सकिन्छ।" जबर्जस्ती कठोर नबन्नुहोस्।',
        icon: Icons.favorite_rounded,
      ),
      InnerPracticeStep(
        labelEn: 'Remember the Changing Landscape',
        labelHi: 'अनित्य-बोध · परिवर्तनशील संसार',
        labelNe: 'अनित्य-बोध · परिवर्तनशील संसार',
        tagEn: 'Impermanence',
        tagHi: 'विवेक',
        tagNe: 'विवेक',
        bodyEn: 'All emotional storms belong to Prakriti — they arise due to conditions and dissolve in time. What is hurting is a memory or attachment, not the unbounded Self.',
        bodyHi: 'सभी भावनात्मक तूफ़ान प्रकृति के धर्म हैं — वे परिस्थितियों से उठते हैं और समय में विलीन हो जाते हैं। जो आहत हुआ है वह स्मृति या आसक्ति है, आपकी नित्य आत्मा नहीं।',
        bodyNe: 'सबै भावनात्मक आँधीहरू प्रकृतिका रूप हुन् — तिनीहरू कारणवश उत्पन्न हुन्छन् र समयसँगै बिलाउँछन्। जो दुखेको छ त्यो स्मृति वा आसक्ति हो, तपाईंको नित्य आत्मा होइन।',
        icon: Icons.hourglass_empty_rounded,
      ),
      InnerPracticeStep(
        labelEn: 'Offer the Pain to the Divine Whole',
        labelHi: 'ईश्वर-प्रणिधान · सर्व-समर्पण',
        labelNe: 'ईश्वर-प्रणिधान · सर्व-समर्पण',
        tagEn: 'Surrender',
        tagHi: 'समर्पण',
        tagNe: 'समर्पण',
        bodyEn: 'Bow your head and surrender the heavy load into the infinite lap of Ishvara. You do not have to carry the cosmos alone.',
        bodyHi: 'नतमस्तक होकर इस भारी बोझ को ईश्वर की अनन्त गोद में समर्पित कर दें। आपको यह सम्पूर्ण ब्रह्माण्ड अकेले नहीं सम्भालना है।',
        bodyNe: 'शिर झुकाएर यो भारी बोझलाई ईश्वरको अनन्त काखमा सुम्पिदिनुहोस्। तपाईंले सम्पूर्ण ब्रह्माण्ड एक्लै बोक्नुपर्दैन।',
        icon: Icons.volunteer_activism_rounded,
      ),
    ],
    starterPromptsEn: [
      'How can Vedanta help me cope with deep personal grief?',
      'What did Krishna tell Arjuna when he broke down in tears?',
    ],
    starterPromptsHi: [
      'वेदान्त मुझे गहरे व्यक्तिगत शोक से उबरने में कैसे सहायता कर सकता है?',
      'जब अर्जुन आँसुओं से टूट गए थे तब भगवान् श्रीकृष्ण ने क्या कहा था?',
    ],
    starterPromptsNe: [
      'वेदान्तले मलाई गहिरो व्यक्तिगत शोकबाट बाहिर निस्कन कसरी मद्दत गर्छ?',
      'जब अर्जुन आँसुले विह्वल भए, तब श्रीकृष्णले के सम्झाउनुभएको थियो?',
    ],
  ),

  // 3. DOUBT
  InnerStateItem(
    id: 'doubt',
    titleEn: 'Doubt',
    titleHi: 'संशय',
    titleNe: 'संशय',
    fullTitleEn: 'Doubt, Confusion & Indecision',
    fullTitleHi: 'संशय, भ्रम एवं अनिर्णय',
    fullTitleNe: 'संशय, भ्रम र अनिर्णय',
    badgeEn: 'Doubt · Confusion',
    badgeHi: 'संशय · भ्रम',
    badgeNe: 'संशय · भ्रम',
    acharyaTopicTitleEn: 'Doubt & Confusion',
    sanskrit: 'संशय · मोह',
    icon: Icons.help_outline_rounded,
    verseId: 'katha_1_1',
    femaleAsset: 'assets/inner_states/state_doubt_female.webp',
    maleAsset: 'assets/inner_states/state_doubt_male.webp',
    lightAccent: Color(0xFF6B588D),
    darkAccent: Color(0xFFA590D0),
    empathyMirrorEn: 'When two opposing paths pull with equal strength, the intellect spins in paralysis. Doubt is not a failure; it is the spiritual friction that precedes genuine awakening.',
    empathyMirrorHi: 'जब दो विपरीत मार्ग समान शक्ति से खींचते हैं, तो बुद्धि गतिहीन हो जाती है। संशय कोई दुर्बलता नहीं, अपितु वह आध्यात्मिक मंथन है जो सत्य के जागरण से ठीक पहले होता है।',
    empathyMirrorNe: 'जब दुई विपरित मार्गहरूले समान शक्तिले तान्छन्, तब बुद्धि गतिहीन हुन्छ। संशय कुनै असफलता होइन, यो सत्यको प्रस्फुटन हुनुभन्दा अघिको आध्यात्मिक मन्थन हो।',
    analogyTitleEn: 'The Chariot, Charioteer & Reins',
    analogyTitleHi: 'रथ-सारथि दृष्टान्त · बुद्धि और लगाम',
    analogyTitleNe: 'रथ-सारथि दृष्टान्त · बुद्धि र लगाम',
    analogyBodyEn: 'Katha Upanishad compares your body to a chariot, the intellect (Buddhi) to the charioteer, the mind (Manas) to the reins, and senses to wild horses. When the charioteer falls asleep in doubt, the horses pull every which way. Wake up the charioteer with clear discrimination.',
    analogyBodyHi: 'कठोपनिषद् में शरीर को रथ, बुद्धि को सारथि, मन को लगाम और इन्द्रियों को घोड़ों की उपमा दी गई है। जब सारथि संशय में सुस्त हो जाता है, तो घोड़े बेलगाम दौड़ते हैं। विवेक से सारथि को जगाएँ।',
    analogyBodyNe: 'कठोपनिषद्मा शरीरलाई रथ, बुद्धिलाई सारथि, मनलाई लगाम र इन्द्रियहरूलाई घोडाहरूसँग तुलना गरिएको छ। जब सारथि संशयमा निदाउँछ, घोडाहरू अनियन्त्रित हुन्छन्। विवेकले सारथिलाई जगाउनुहोस्।',
    sankalpaSanskrit: 'संशयात्मा विनश्यति। तस्मादज्ञानसम्भूतं हृत्स्थं ज्ञानासिनात्मनः छित्त्वैनं संशयं योगमातिष्ठ॥',
    sankalpaMeaningEn: 'Slash the doubt born of ignorance with the sword of Self-knowledge, and rise into steadfast action.',
    sankalpaMeaningHi: 'अज्ञान से उत्पन्न इस संशय को आत्मज्ञान रूपी तलवार से काटकर निष्काम कर्मयोग में स्थित हो जाएँ।',
    sankalpaMeaningNe: 'अज्ञानबाट उत्पन्न भएको यो संशयलाई आत्मज्ञानरूपी तरवारले काटेर निष्काम कर्मयोगमा स्थिर बन्नुहोस्।',
    steps: [
      InnerPracticeStep(
        labelEn: 'Write Down the Dual Paths',
        labelHi: 'द्वन्द्व-लेखन · विचारों को काग़ज़ पर लाएँ',
        labelNe: 'द्वन्द्व-लेखन · विचारहरूलाई कागजमा उतार्नुहोस्',
        tagEn: 'Clarity Focus',
        tagHi: 'स्पष्टता',
        tagNe: 'स्पष्टता',
        bodyEn: 'Put the conflicting thoughts onto paper. When confusion is kept only in the head, it loops endlessly; on paper, its limits become visible.',
        bodyHi: 'दोनों विरोधी विचारों को काग़ज़ पर स्पष्ट रूप से लिख लें। मन में घूमने पर संशय अनन्त लगता है, काग़ज़ पर उसकी सीमाएँ दिखने लगती हैं।',
        bodyNe: 'दुवै विरोधाभासी विचारहरूलाई कागजमा प्रस्ट लेख्नुहोस्। मनभित्र मात्र घुमिरहँदा संशय अनन्त लाग्छ, कागजमा यसको सीमा देखिन्छ।',
        icon: Icons.edit_note_rounded,
      ),
      InnerPracticeStep(
        labelEn: 'Apply the Shreyas vs. Preyas Test',
        labelHi: 'श्रेयो-प्रेयो विवेक · नचिकेता का नियम',
        labelNe: 'श्रेयो-प्रेयो विवेक · नचिकेताको नियम',
        tagEn: 'Discrimination',
        tagHi: 'विवेक',
        tagNe: 'विवेक',
        bodyEn: 'Ask: "Which option merely flatters short-term comfort (Preyas), and which one leads to lasting spiritual upliftment (Shreyas)?"',
        bodyHi: 'पूछें: "इनमें से कौन सा मार्ग केवल तात्कालिक सुख (प्रेयस्) दे रहा है, और कौन सा मार्ग दीर्घकालिक आत्म-कल्याण (श्रेयस्) की ओर ले जाता है?"',
        bodyNe: 'सोध्नुहोस्: "यीमध्ये कुन बाटोले क्षणिक सुख (प्रेयस्) मात्र दिन्छ, र कुन बाटोले दीर्घकालीन आत्म-कल्याण (श्रेयस्) तर्फ लैजान्छ?"',
        icon: Icons.balance_rounded,
      ),
      InnerPracticeStep(
        labelEn: 'Commit Wholeheartedly to One Action',
        labelHi: 'एकनिष्ठ सङ्कल्प · दृढ़ निश्चय',
        labelNe: 'एकनिष्ठ सङ्कल्प · दृढ निश्चय',
        tagEn: 'Steadfast Step',
        tagHi: 'निष्ठा',
        tagNe: 'निष्ठा',
        bodyEn: 'Gita warns: "For the doubting soul, there is neither this world nor the next." Make the best choice available and surrender the fruits to the divine.',
        bodyHi: 'गीता कहती है कि संशयी कभी पूर्ण फल नहीं पाता। उपलब्ध विकल्पों में से जो सबसे श्रेष्ठ लगे, उस पर निष्ठा से आगे बढ़ें और फल ईश्वर को सौंप दें।',
        bodyNe: 'गीता भन्छ — संशयग्रस्त मानिसले पूर्ण फल पाउँदैन। उपलब्ध विकल्पहरूमध्ये सर्वोत्तम रोजेर अघि बढ्नुहोस् र फल ईश्वरलाई सुम्पिनुहोस्।',
        icon: Icons.arrow_circle_right_rounded,
      ),
    ],
    starterPromptsEn: [
      'How do I distinguish between healthy discernment and paralyzing doubt?',
      'What is the difference between Preyas and Shreyas in Katha Upanishad?',
    ],
    starterPromptsHi: [
      'मैं स्वस्थ विवेक और पंगु बना देने वाले संशय के बीच अन्तर कैसे करूँ?',
      'कठोपनिषद् में श्रेयस् और प्रेयस् के बीच क्या भेद बताया गया है?',
    ],
    starterPromptsNe: [
      'म स्वस्थ विवेक र अलमलमा पार्ने संशयबीच कसरी भिन्नता छुट्याउने?',
      'कठोपनिषद्मा श्रेयस् र प्रेयस् बीच के फरक दर्शाइएको छ?',
    ],
  ),

  // 4. FEAR
  InnerStateItem(
    id: 'fear',
    titleEn: 'Fear',
    titleHi: 'भय',
    titleNe: 'भय',
    fullTitleEn: 'Fear, Anxiety & Dread',
    fullTitleHi: 'भय, चिन्ता एवं आशङ्का',
    fullTitleNe: 'भय, चिन्ता र आशङ्का',
    badgeEn: 'Fear · Anxiety',
    badgeHi: 'भय · उद्वेग',
    badgeNe: 'भय · उद्वेग',
    acharyaTopicTitleEn: 'Fear & Anxiety',
    sanskrit: 'भय · उद्वेग',
    icon: Icons.security_rounded,
    verseId: 'isha_6',
    femaleAsset: 'assets/inner_states/state_fear_female.webp',
    maleAsset: 'assets/inner_states/state_fear_male.webp',
    lightAccent: Color(0xFF6B7280),
    darkAccent: Color(0xFF9CA3AF),
    empathyMirrorEn: 'Fear tightens the chest with imagined catastrophes and vulnerabilities. Yet Brihadaranyaka Upanishad declares: "Fear arises only from the illusion of a second (Dvitiyad vai bhayam bhavati)."',
    empathyMirrorHi: 'भय भविष्य की काल्पनिक आपदाओं से छाती को जकड़ लेता है। किन्तु बृहदारण्यक उपनिषद् घोषणा करता है: "भय केवल दूसरे की कल्पना से ही उत्पन्न होता है (द्वितीयाद्वै भयं भवति)।"',
    empathyMirrorNe: 'भयले भविष्यका काल्पनिक विपत्तिहरूको चिन्ताले मुटु कस्छ। तर बृहदारण्यक उपनिषद् भन्दछ: "आफूबाहेक अर्को छ भन्ने भ्रमबाट नै भय उत्पन्न हुन्छ (द्वितीयाद्वै भयं भवति)।"',
    analogyTitleEn: 'The Rope & The Snake',
    analogyTitleHi: 'रज्जु-सर्प दृष्टान्त · रस्सी और साँप',
    analogyTitleNe: 'रज्जु-सर्प दृष्टान्त · डोरी र सर्प',
    analogyBodyEn: 'In twilight, a harmless coiled rope is mistaken for a venomous snake, causing terror and trembling. When a lamp is brought forth, the snake disappears completely — it was never there. Likewise, when the light of Self-knowledge shines, the phantom of fear dissolves.',
    analogyBodyHi: 'मन्द प्रकाश में ज़मीन पर पड़ी रस्सी को विषैला साँप समझ लिया जाता है, जिससे हृदय काँपने लगता है। जब प्रकाश लाया जाता है, तो साँप तुरन्त मिट जाता है — वह कभी था ही नहीं। ज्ञान के प्रकाश में भय भी ऐसे ही विलीन हो जाता है।',
    analogyBodyNe: 'धमिलो साँझमा डोरीलाई विषालु सर्प ठानेर मानिस थरथर काम्छ। तर जब बत्ती बालिन्छ, सर्प तत्काल हराउँछ — किनकि त्यहाँ सर्प कहिल्यै थिएन। आत्मज्ञानको प्रकाशमा भय पनि यसरी नै बिलाउँछ।',
    sankalpaSanskrit:
        'द्वितीयाद्वै भयं भवति। आत्मन्येवानुपश्यति न विजुगुप्सते॥',
    sankalpaMeaningEn: 'There is only the One without a second; in my true nature, I am fearlessly whole.',
    sankalpaMeaningHi: 'जहाँ केवल एक अद्वैत आत्मतत्त्व है, वहाँ किससे डरना? मैं निर्भय एवं पूर्ण हूँ।',
    sankalpaMeaningNe: 'जहाँ केवल एक अद्वैत आत्मतत्त्व छ, त्यहाँ कसको भय? म निर्भय र पूर्ण छु।',
    steps: [
      InnerPracticeStep(
        labelEn: 'Anchor in the Senses',
        labelHi: 'भूमि-स्पर्श · वर्तमान में लौटें',
        labelNe: 'भूमि-स्पर्श · वर्तमानमा फर्किनुहोस्',
        tagEn: 'Grounding',
        tagHi: 'स्थिरता',
        tagNe: 'स्थिरता',
        bodyEn: 'Feel both soles of your feet firmly pressing into the floor. Touch a physical object. The terrifying thought is in the future; you are completely safe right now.',
        bodyHi: 'अपने दोनों पैरों के तलवों को भूमि पर दृढ़ता से महसूस करें। भयभीत करने वाला विचार भविष्य में है; अभी इस वर्तमान क्षण में आप सर्वथा सुरक्षित हैं।',
        bodyNe: 'आफ्ना दुवै खुट्टा भुइँमा बलियोसँग टेकेको महसुस गर्नुहोस्। डर लाग्दो विचार भविष्यको कल्पना हो; अहिले यो वर्तमान क्षणमा तपाईं पूर्ण रूपमा सुरक्षित हुनुहुन्छ।',
        icon: Icons.touch_app_rounded,
      ),
      InnerPracticeStep(
        labelEn: 'Investigate the Threat',
        labelHi: 'अधिष्ठान-विचार · प्रकाश जलाएँ',
        labelNe: 'अधिष्ठान-विचार · ज्ञानको बत्ती बाल्नुहोस्',
        tagEn: 'Self-Inquiry',
        tagHi: 'आत्मविचार',
        tagNe: 'आत्मविचार',
        bodyEn: 'Ask: "Can any circumstance harm Consciousness itself?" Fire cannot burn It, water cannot wet It. What is threatened is only an ego-image.',
        bodyHi: 'पूछें: "क्या कोई सांसारिक परिस्थिति मेरी आत्मा को हानि पहुँचा सकती है?" नैनं छिन्दन्ति शस्त्राणि। जो आहत होने के भय में है, वह केवल एक नश्वर अहंकार है।',
        bodyNe: 'सोध्नुहोस्: "के कुनै बाहिरी परिस्थितिले आत्मचेतनालाई चोट पुर्याउन सक्छ?" नैनं छिन्दन्ति शस्त्राणि। भयभीत भएको वस्तु केवल एउटा नश्वर अहङ्कार हो।',
        icon: Icons.search_rounded,
      ),
      InnerPracticeStep(
        labelEn: 'Rest in Abhaya (Fearlessness)',
        labelHi: 'अभय-प्रतिष्ठा · अद्वैत में विश्राम',
        labelNe: 'अभय-प्रतिष्ठा · अद्वैतमा विश्राम',
        tagEn: 'Total Trust',
        tagHi: 'अभय',
        tagNe: 'अभय',
        bodyEn: 'Rest your awareness in the changeless witness behind the heartbeat. Abhaya is not bravery; it is the realization of non-duality.',
        bodyHi: 'हृदय की धड़कन के पीछे स्थित उस निश्चल साक्षी में विश्राम करें। अभय कोई साहस नहीं, अपितु अद्वैत स्वरूप का साक्षात्कार है।',
        bodyNe: 'मुटुको धड्कन पछाडिको निश्चल साक्षीमा विश्राम गर्नुहोस्। अभय कुनै जबर्जस्ती साहस होइन, यो अद्वैत स्वरूपको प्रत्यक्ष अनुभूति हो।',
        icon: Icons.shield_rounded,
      ),
    ],
    starterPromptsEn: [
      'Why does Vedanta say that fear comes from seeing duality?',
      'How can the rope-and-snake analogy calm my anxiety right now?',
    ],
    starterPromptsHi: [
      'वेदान्त ऐसा क्यों कहता है कि भय द्वैत दृष्टि से उत्पन्न होता है?',
      'रज्जु-सर्प दृष्टान्त अभी इस क्षण मेरी चिन्ता को कैसे शान्त कर सकता है?',
    ],
    starterPromptsNe: [
      'वेदान्तले भय द्वैत दृष्टिबाट उत्पन्न हुन्छ किन भन्छ?',
      'डोरी र सर्पको दृष्टान्तले अहिले नै मेरो चिन्ता कसरी हटाउन सक्छ?',
    ],
  ),

  // 5. ANGER
  InnerStateItem(
    id: 'anger',
    titleEn: 'Anger',
    titleHi: 'क्रोध',
    titleNe: 'क्रोध',
    fullTitleEn: 'Anger, Frustration & Resentment',
    fullTitleHi: 'क्रोध, क्षोभ एवं अमर्ष',
    fullTitleNe: 'क्रोध, क्षोभ र रिस',
    badgeEn: 'Anger · Irritation',
    badgeHi: 'क्रोध · अमर्ष',
    badgeNe: 'क्रोध · अमर्ष',
    acharyaTopicTitleEn: 'Anger & Resentment',
    sanskrit: 'क्रोध · अमर्ष',
    icon: Icons.local_fire_department_rounded,
    verseId: 'gita_2_47',
    femaleAsset: 'assets/inner_states/state_anger_female.webp',
    maleAsset: 'assets/inner_states/state_anger_male.webp',
    lightAccent: Color(0xFFC43828),
    darkAccent: Color(0xFFF87171),
    empathyMirrorEn: 'Anger surges like a sudden fire when expectations are shattered or boundaries feel violated. Vedanta asks you not to suppress the flame, but to see who is being burned by holding onto the coals.',
    empathyMirrorHi: 'जब अपेक्षाएँ टूटती हैं तो क्रोध दावाग्नि की भाँति भड़क उठता है। वेदान्त आपसे अंगारे को दबाने के लिए नहीं कहता, अपितु यह दिखाता है कि जलते हुए अंगारे को हाथ में पकड़ने वाला स्वयं ही पहले जलता है।',
    empathyMirrorNe: 'जब अपेक्षाहरू टुट्छन्, तब रिस डढेलो जस्तै दन्किन्छ। वेदान्तले आगोलाई जबर्जस्ती दबाउन भन्दैन, तर जलिरहेको कोइला हातमा लिने मानिस नै पहिले डढ्छ भन्ने विवेक जगाउँछ।',
    analogyTitleEn: 'The Boiling Water & The Reflection',
    analogyTitleHi: 'उबलता जल दृष्टान्त · कलुष जल और प्रतिबिम्ब',
    analogyTitleNe: 'उम्लिएको पानी दृष्टान्त · निर्मल जल र प्रतिबिम्ब',
    analogyBodyEn: 'When water is boiling and agitated, it cannot reflect the face of the onlooker. Likewise, when anger boils the mind, discrimination (Viveka) is clouded and wisdom is lost. Let the water cool; clarity returns on its own.',
    analogyBodyHi: 'जब जल खौलता और हिलता रहता है, तो उसमें अपना मुख प्रतिबिम्बित नहीं हो सकता। इसी प्रकार जब मन में क्रोध उबलता है, तो विवेक का दर्पण धुंधला हो जाता है। जल को शान्त होने दें; स्पष्टता अपने आप लौट आएगी।',
    analogyBodyNe: 'जब पानी उम्लिएर छचल्किन्छ, त्यसमा आफ्नो अनुहार देख्न सकिँदैन। त्यसै गरी जब मनमा रिस उम्लिन्छ, विवेकको ऐना धमिलिन्छ। पानीलाई सेलाउन दिनुहोस्; स्पष्टता आफैँ फर्किन्छ।',
    sankalpaSanskrit: 'क्रोधाद्भवति संमोहः संमोहात्स्मृतिविभ्रमः। स्मृतिभ्रंशाद् बुद्धिनाशो बुद्धिनाशात्प्रणश्यति॥',
    sankalpaMeaningEn: 'From anger arises delusion, from delusion loss of memory, and from that ruin of intellect. I master anger through equanimity.',
    sankalpaMeaningHi: 'क्रोध से मोह, मोह से स्मृतिभ्रम और बुद्धिनाश होता है। मैं समत्व भाव से क्रोध पर विजय पाता हूँ।',
    sankalpaMeaningNe: 'रिसबाट भ्रम, भ्रमबाट स्मृतिनाश र बुद्धिनाश हुन्छ। म समत्व भावले रिसलाई जित्दछु।',
    steps: [
      InnerPracticeStep(
        labelEn: 'Pause the Reaction',
        labelHi: 'प्रतिक्रिया-विराम · पवित्र अन्तराल',
        labelNe: 'प्रतिक्रिया-विराम · पवित्र विश्राम',
        tagEn: 'Sacred Gap',
        tagHi: 'संयम',
        tagNe: 'संयम',
        bodyEn: 'Before answering, texting, or reacting, take three slow, conscious breaths. Create a sacred pause between the spark and the explosion.',
        bodyHi: 'बोलने, सन्देश भेजने या प्रतिक्रिया देने से पहले तीन दीर्घ, सचेत श्वास लें। चिंगारी और विस्फोट के मध्य एक पवित्र अन्तराल निर्मित करें।',
        bodyNe: 'बोल्न वा प्रतिक्रिया दिनुभन्दा अघि तीनपटक लामो र सचेत श्वास लिनुहोस्। झिल्का र विष्फोटको बीचमा एउटा पवित्र विराम सिर्जना गर्नुहोस्।',
        icon: Icons.pause_circle_rounded,
      ),
      InnerPracticeStep(
        labelEn: 'Trace the Root Desire',
        labelHi: 'कामना-मूल विचार · अपेक्षा की पहचान',
        labelNe: 'कामना-मूल विचार · अपेक्षाको पहिचान',
        tagEn: 'Root Inquiry',
        tagHi: 'काम-क्रोध विवेक',
        tagNe: 'काम-क्रोध विवेक',
        bodyEn: 'Gita 2.62 teaches that anger arises from blocked desire or attachment. Ask honestly: "What expectation was obstructed here? Can I accept reality as it is?"',
        bodyHi: 'गीता बताती है कि अवरुद्ध कामना से ही क्रोध जन्म लेता है। निष्कपटता से पूछें: "मेरी कौन सी इच्छा यहाँ बाधित हुई? क्या मैं यथार्थ को स्वीकार कर सकता हूँ?"',
        bodyNe: 'गीता सिकाउँछ — अपेक्षाहरूमा अवरोध आउँदा नै रिस जन्मिन्छ। इमानदारीसाथ सोध्नुहोस्: "यहाँ मेरो कुन चाहना रोकियो? के म यथार्थलाई स्वीकार्न सक्छु?"',
        icon: Icons.psychology_rounded,
      ),
      InnerPracticeStep(
        labelEn: 'Cultivate Maitri (Benevolence)',
        labelHi: 'मैत्री-भावना · अज्ञान पर करुणा',
        labelNe: 'मैत्री-भावना · अज्ञानमा करुणा',
        tagEn: 'Equanimity',
        tagHi: 'मैत्री',
        tagNe: 'मैत्री',
        bodyEn: 'Recognize that the person who provoked you is acting from their own ignorance and confusion. Wish them clarity instead of wishing them harm.',
        bodyHi: 'स्मरण रखें कि जिसने आपको उकसाया, वह स्वयं अपने अज्ञान और आन्तरिक कलह से पीड़ित है। उसके प्रति द्वेष रखने के बजाय उसे सद्बुद्धि की शुभकामना दें।',
        bodyNe: 'बुझ्नुहोस् — जसले तपाईंलाई उत्तेजित पार्यो, ऊ आफैँ अज्ञान र भ्रमको सिकार भएको छ। उसप्रति बदलाको भावना राख्नुको साटो सद्बुद्धिको कामना गर्नुहोस्।',
        icon: Icons.sentiment_satisfied_rounded,
      ),
    ],
    starterPromptsEn: [
      'How do I dismantle intense anger before saying something hurtful?',
      'What is the Vedantic link between desire (Kama) and anger (Krodha)?',
    ],
    starterPromptsHi: [
      'कुछ अप्रिय बोलने से पहले मैं तीव्र क्रोध को कैसे शान्त करूँ?',
      'वेदान्त में कामना (काम) और क्रोध के बीच क्या सम्बन्ध बताया गया है?',
    ],
    starterPromptsNe: [
      'केही नराम्रो बोल्नुअगावै म तीव्र रिसलाई कसरी शान्त पारूँ?',
      'वेदान्तमा कामना (काम) र रिस (क्रोध) बीच के सम्बन्ध दर्शाइएको छ?',
    ],
  ),

  // 6. LONELY
  InnerStateItem(
    id: 'lonely',
    titleEn: 'Lonely',
    titleHi: 'एकाकी',
    titleNe: 'एकाकी',
    fullTitleEn: 'Loneliness, Isolation & Longing',
    fullTitleHi: 'एकाकिता, विरह एवं अकेलापन',
    fullTitleNe: 'एकाकिता, विरह र एक्लोपन',
    badgeEn: 'Lonely · Solitude',
    badgeHi: 'एकाकिता · विरह',
    badgeNe: 'एकाकिता · विरह',
    acharyaTopicTitleEn: 'Loneliness & Solitude',
    sanskrit: 'एकाकिता · विरह',
    icon: Icons.nights_stay_rounded,
    verseId: 'isha_6',
    femaleAsset: 'assets/inner_states/state_lonely_female.webp',
    maleAsset: 'assets/inner_states/state_lonely_male.webp',
    lightAccent: Color(0xFF3B7A57),
    darkAccent: Color(0xFF6EE7B7),
    empathyMirrorEn: 'Feeling unseen or disconnected — even in a crowded world — creates a quiet ache in the heart. Vedanta gently transforms painful loneliness into luminous solitude (Ekanta) by revealing your unbreakable kinship with all existence.',
    empathyMirrorHi: 'भीड़ भरी दुनिया में भी किसी के द्वारा न समझे जाने का अनुभव हृदय में मन्द पीड़ा जगाता है। वेदान्त इस एकाकिता को आत्म-साक्षात्कार के पावन एकान्त (एकान्त-रस) में बदल देता है।',
    empathyMirrorNe: 'भीडभाडयुक्त संसारमा पनि एक्लो र उपेक्षित महसुस हुनुले मनमा पीडा दिन्छ। वेदान्तले यो पीडादायी एक्लोपनलाई सबै प्राणीहरूसँगको नित्य सम्बन्ध देखाएर परम एकान्तको आनन्दमा बदलिदिन्छ।',
    analogyTitleEn: 'The Clay Pot & The Space Within',
    analogyTitleHi: 'घटाकाश-महाकाश दृष्टान्त · घट और अनन्त गगन',
    analogyTitleNe: 'घटाकाश-महाकाश दृष्टान्त · घैँटो र अनन्त आकाश',
    analogyBodyEn: 'A small clay pot believes the space inside itself is isolated and separate from the vast sky outside. But when the pot breaks, where does the inner space go? It was never separate; only the clay wall created the boundary. Dissolve the imaginary boundary of ego.',
    analogyBodyHi: 'मिट्टी का एक छोटा घड़ा सोचता है कि उसके भीतर का आकाश (घटाकाश) बाहर के अनन्त आकाश से अलग और अकेला है। किन्तु जब घड़ा फूटता है तो भीतर का आकाश कहाँ जाता है? वह कभी अलग था ही नहीं। अहङ्कार की इस काल्पनिक दीवार को गिरा दें।',
    analogyBodyNe: 'माटाको सानो घैँटोले सोच्दछ कि उसको भित्रको आकाश (घटाकाश) बाहिरको अनन्त आकाशबाट छुट्टिएको छ। तर जब घैँटो फुट्छ, भित्रको आकाश कहाँ जान्छ? त्यो त कहिल्यै छुट्टिएकै थिएन। अहङ्कारको यो भ्रमपूर्ण पर्खाल भत्काइदिनुहोस्।',
    sankalpaSanskrit: 'यस्तु सर्वाणि भूतान्यात्मन्येवानुपश्यति। सर्वभूतेषु चात्मानं ततो न विजुगुप्सते॥',
    sankalpaMeaningEn: 'One who sees all beings in the Self and the Self in all beings never feels isolated or alienated.',
    sankalpaMeaningHi: 'जो सभी प्राणियों को अपनी आत्मा में और अपनी आत्मा को सभी प्राणियों में देखता है, वह कभी अकेला या अलग-थलग नहीं रह सकता।',
    sankalpaMeaningNe: 'जसले सबै प्राणीहरूलाई आफ्नो आत्मामा र आफ्नो आत्मालाई सबै प्राणीहरूमा देख्दछ, ऊ कहिल्यै एक्लो हुन सक्दैन।',
    steps: [
      InnerPracticeStep(
        labelEn: 'Atma-Maitri · Be Your Own Warm Companion',
        labelHi: 'आत्म-मैत्री · स्वयं के सच्चे सखा बनें',
        labelNe: 'आत्म-मैत्री · आफ्नै सच्चा साथी बन्नुहोस्',
        tagEn: 'True Friend',
        tagHi: 'आत्म-सखा',
        tagNe: 'आत्म-सखा',
        bodyEn: 'Bhagavad Gita 6.5 teaches: "Let a person lift oneself by oneself; the Self alone is the friend of the self." Speak to yourself right now with the warmth you would offer a dear friend.',
        bodyHi: 'गीता कहती है: "मनुष्य अपने द्वारा अपना उद्धार करे; आत्मा ही आत्मा का मित्र है।" इस समय स्वयं से उसी स्नेह से बात करें जो आप अपने परम मित्र को देते।',
        bodyNe: 'गीता ६.५ भन्दछ: "आफ्नो उद्धार आफैँ गर; आत्मा नै आत्माको सच्चा मित्र हो।" अहिले आफैँसँग त्यही स्नेह र आत्मीयतापूर्वक संवाद गर्नुहोस् जो तपाईं कुनै प्रिय साथीलाई दिनुहुन्थ्यो।',
        icon: Icons.favorite_border_rounded,
      ),
      InnerPracticeStep(
        labelEn: 'Prakriti-Sambandha · Feel the Living World Around You',
        labelHi: 'प्रकृति-सम्बन्ध · चैतन्य का स्पर्श',
        labelNe: 'प्रकृति-सम्बन्ध · जीवन्त प्रकृतिको स्पर्श',
        tagEn: 'Universal Self',
        tagHi: 'सर्वभूतात्मभाव',
        tagNe: 'सर्वभूतात्मभाव',
        bodyEn: 'Look at the sunlight, the sky, or a tree outside. The same Prana breathing in you is moving the wind and shining in the sun — you have never been cast out of the universe.',
        bodyHi: 'खिड़की से बाहर धूप, नीले आकाश या किसी वृक्ष को देखें। जो प्राण आपके भीतर श्वास ले रहा है, वही सूर्य में चमक रहा है और वायु को गति दे रहा है — आप इस ब्रह्माण्ड से कभी विलग नहीं हुए।',
        bodyNe: 'झ्यालबाहिरको घाम, आकाश वा रुखलाई हेर्नुहोस्। जुन प्राण तपाईंमा श्वास बनिरहेको छ, त्यही हावामा बगिरहेको छ — तपाईं यस ब्रह्माण्डबाट कहिल्यै टाढिनुभएको छैन।',
        icon: Icons.forest_rounded,
      ),
      InnerPracticeStep(
        labelEn: 'Ekanta-Rasa · Turn Loneliness into Sacred Solitude',
        labelHi: 'एकान्त-रस · आत्म-पूर्णता में स्थिति',
        labelNe: 'एकान्त-रस · आत्म-पूर्णतामा विश्राम',
        tagEn: 'Inner Fullness',
        tagHi: 'एकान्त',
        tagNe: 'एकान्त',
        bodyEn: 'Loneliness feels: "I am missing someone outside." Solitude (Ekanta) discovers: "I am in the presence of my own infinite Consciousness within."',
        bodyHi: 'अकेलापन कहता है: "मुझे बाहर किसी की कमी है।" पावन एकान्त कहता है: "मैं अपने ही भीतर अनन्त चेतना की सान्निध्य में परिपूर्ण हूँ।"',
        bodyNe: 'एक्लोपनले भन्छ: "मलाई बाहिर कसैको अभाव छ।" पावन एकान्तले साक्षात्कार गराउँछ: "म आफ्नै अन्तर्चेतनाको उपस्थितिमा परिपूर्ण छु।"',
        icon: Icons.auto_awesome_rounded,
      ),
    ],
    starterPromptsEn: [
      'How does Vedanta transform loneliness into blissful solitude (Ekanta)?',
      'What does Gita 6.5 mean when it says the Self is the friend of the self?',
    ],
    starterPromptsHi: [
      'वेदान्त अकेलेपन को आनन्दमय एकान्त में कैसे रूपान्तरित करता है?',
      'गीता ६.५ के अनुसार आत्मा ही आत्मा का मित्र कैसे बनती है?',
    ],
    starterPromptsNe: [
      'वेदान्तले एक्लोपनलाई आनन्दमय एकान्तमा कसरी बदल्छ?',
      'गीता ६.५ मा भनिएको "आत्मा नै आत्माको मित्र हो" को वास्तविक अर्थ के हो?',
    ],
  ),

  // 7. WEARY
  InnerStateItem(
    id: 'weary',
    titleEn: 'Weary',
    titleHi: 'क्लान्त',
    titleNe: 'क्लान्त',
    fullTitleEn: 'Weariness, Burnout & Exhaustion',
    fullTitleHi: 'क्लान्ति, अवसाद एवं थकावट',
    fullTitleNe: 'क्लान्ति, थकान र शिथिलता',
    badgeEn: 'Weary · Burnout',
    badgeHi: 'क्लम · अवसाद',
    badgeNe: 'क्लम · थकान',
    acharyaTopicTitleEn: 'Weariness & Burnout',
    sanskrit: 'क्लम · अवसाद',
    icon: Icons.battery_charging_full_rounded,
    verseId: 'mandukya_7',
    femaleAsset: 'assets/inner_states/state_weary_female.webp',
    maleAsset: 'assets/inner_states/state_weary_male.webp',
    lightAccent: Color(0xFF78716C),
    darkAccent: Color(0xFFA8A29E),
    empathyMirrorEn: 'When doing, striving, and performing have drained every drop of vitality, the soul cries out for true rest. True rest is not merely sleep; it is laying down the burden of being the independent "doer" (Kartritva).',
    empathyMirrorHi: 'जब निरन्तर दौड़-भाग और कर्तापन ने जीवनी शक्ति को निचोड़ दिया हो, तो आत्मा विश्राम की पुकार करती है। सच्चा विश्राम केवल नींद नहीं, अपितु "मैं सब कुछ कर रहा हूँ" के अहंकार-भार को नीचे रख देना है।',
    empathyMirrorNe: 'जब निरन्तरको दौडधुप र कर्तापनले शरीर र मन गलेको हुन्छ, तब आत्माले विश्राम खोज्छ। वास्तविक विश्राम केवल सुत्नु मात्र होइन, "सबै मैले नै गर्नुपर्छ" भन्ने अहङ्कारको भारी बिसाउनु हो।',
    analogyTitleEn: 'The Tired Porter & The Luggage',
    analogyTitleHi: 'भारवाही दृष्टान्त · रेल और सिर का बोझ',
    analogyTitleNe: 'भारिया दृष्टान्त · रेलगाडी र टाउकोको भारी',
    analogyBodyEn: 'A traveler boards a speeding train with a heavy sack on his head. Out of habit, he keeps carrying the weight on his neck throughout the journey until a wise passenger laughs: "The train is carrying both you and the sack! Put it down on the floor." Put your luggage down.',
    analogyBodyHi: 'एक यात्री भारी गठरी सिर पर लादे तेज़ चलती रेल में चढ़ जाता है। वह पूरी यात्रा सिर पर बोझ उठाए खड़ा रहता है, जब तक सहयात्री हँसकर नहीं कहता: "रेल तुम्हें और तुम्हारे बोझ दोनों को ले जा रही है! इसे फ़र्श पर रख दो।" अपने मन का बोझ उतार दें।',
    analogyBodyNe: 'एउटा यात्रु भारी बोकेर तीव्र गतिमा गुडिरहेको रेलमा चढ्छ र पुरै यात्रा टाउकोमै भारी बोकेर उभिरहन्छ। अर्को यात्रुले भन्छ: "रेलले तिमी र तिम्रो भारी दुवैलाई बोकिरहेको छ! यसलाई भुइँमा राख।" आफ्नो मानसिक भारी बिसाउनुहोस्।',
    sankalpaSanskrit: 'शान्तं शिवमद्वैतं चतुर्थं मन्यन्ते स आत्मा स विज्ञेयः।',
    sankalpaMeaningEn: 'I rest in the unconditioned fourth state (Turiya) — peaceful, auspicious, and non-dual.',
    sankalpaMeaningHi: 'मैं शान्त, शिव और अद्वैत स्वरूप तुरीय आत्मतत्त्व में विश्राम पाता हूँ।',
    sankalpaMeaningNe:
        'म शान्त, कल्याणकारी र अद्वैत तुरीय आत्मतत्त्वमा विश्राम गर्दछु।',
    steps: [
      InnerPracticeStep(
        labelEn: 'Release the Role of Doer',
        labelHi: 'अकर्तृत्व-विश्राम · कर्तापन का विसर्जन',
        labelNe: 'अकर्तृत्व-विश्राम · कर्तापनको विसर्जन',
        tagEn: 'Surrender Action',
        tagHi: 'अकर्तृत्व',
        tagNe: 'अकर्तृत्व',
        bodyEn: 'Close your eyes for two minutes and consciously whisper: "For the next two minutes, I have nothing to achieve, nowhere to reach, and no role to play."',
        bodyHi: 'दो मिनट के लिए आँखें बन्द करें और कहें: "अगले दो मिनट के लिए मुझे कुछ सिद्ध नहीं करना है, कहीं पहुँचना नहीं है और कोई मुखौटा नहीं पहनना है।"',
        bodyNe: 'दुई मिनेटका लागि आँखा चिम्लनुहोस् र भन्नुहोस्: "अबको दुई मिनेटसम्म मैले केही पाउनु छैन, कतै पुग्नु छैन र कुनै भूमिका निर्वाह गर्नु छैन।"',
        icon: Icons.airline_seat_recline_extra_rounded,
      ),
      InnerPracticeStep(
        labelEn: 'Recharge at the Source',
        labelHi: 'नित्य-तृप्ति · आत्म-स्रोतः से पोषण',
        labelNe: 'नित्य-तृप्ति · आत्म-स्रोतबाट पोषण',
        tagEn: 'Deep Stillness',
        tagHi: 'तुरीय',
        tagNe: 'तुरीय',
        bodyEn: 'Sense the silent Consciousness that remains effortless even when the physical brain and body are depleted. Drink from that uncaused spring.',
        bodyHi: 'उस साक्षी चेतना का अनुभव करें जो शरीर और मस्तिष्क के थक जाने पर भी नित्य-ऊर्जावान और निष्कलंक रहती है।',
        bodyNe: 'त्यो साक्षी चेतनालाई महसुस गर्नुहोस् जो शरीर र मस्तिष्क गल्दा पनि सधैँ अथाक र निर्मल रहन्छ।',
        icon: Icons.waterfall_chart_rounded,
      ),
      InnerPracticeStep(
        labelEn: 'Practice Sattvic Simplicity',
        labelHi: 'प्रत्याहार · इन्द्रिय-विश्राम',
        labelNe: 'प्रत्याहार · इन्द्रिय-विश्राम',
        tagEn: 'Energy Guard',
        tagHi: 'प्रत्याहार',
        tagNe: 'प्रत्याहार',
        bodyEn: 'Say "no" to non-essential obligations today. Protect your spiritual prana by gently withdrawing the senses from endless digital noise.',
        bodyHi: 'आज अनावश्यक उत्तरदायित्वों को विनम्रता से \'ना\' कहें। डिजिटल शोर से इन्द्रियों को समेटकर अपने प्राण की रक्षा करें।',
        bodyNe: 'आज अनावश्यक कामहरूलाई \'हुँदैन\' भन्न सिक्नुहोस्। डिजिटल कोलाहलबाट इन्द्रियहरूलाई फर्काएर आफ्नो ऊर्जा जोगाउनुहोस्।',
        icon: Icons.do_not_disturb_on_rounded,
      ),
    ],
    starterPromptsEn: [
      'How does dropping doership (Kartritva) ease burnout?',
      'How can I remain active in life without becoming spiritually exhausted?',
    ],
    starterPromptsHi: [
      'अहंकारयुक्त कर्तापन छोड़ने से मानसिक थकान कैसे दूर होती है?',
      'संसार में कर्म करते हुए भी मैं आध्यात्मिक रूप से थकावट से कैसे बचूँ?',
    ],
    starterPromptsNe: [
      'कर्तापनको भारी बिसाउँदा मानसिक थकान कसरी मेटिन्छ?',
      'कर्मक्षेत्रमा सक्रिय रहँदा पनि आध्यात्मिक रूपमा नथाक्ने उपाय के हो?',
    ],
  ),

  // 8. PEACE
  InnerStateItem(
    id: 'peace',
    titleEn: 'Peace',
    titleHi: 'शान्त',
    titleNe: 'शान्त',
    fullTitleEn: 'Peace, Stillness & Equanimity',
    fullTitleHi: 'शान्ति, स्तब्धता एवं समत्व',
    fullTitleNe: 'शान्ति, स्थिरता र समत्व',
    badgeEn: 'Peace · Stillness',
    badgeHi: 'शान्ति · उपशम',
    badgeNe: 'शान्ति · उपशम',
    acharyaTopicTitleEn: 'Peace & Stillness',
    sanskrit: 'शान्ति · उपशम',
    icon: Icons.self_improvement_rounded,
    verseId: 'isha_1',
    femaleAsset: 'assets/inner_states/state_peace_female.webp',
    maleAsset: 'assets/inner_states/state_peace_male.webp',
    lightAccent: Color(0xFF2E7D32),
    darkAccent: Color(0xFF81C784),
    empathyMirrorEn: 'Peace is not an elusive prize to be hunted down in the outer world; it is the original, unconditioned nature of your own Being. When noise and grasping cease, peace shines effortlessly.',
    empathyMirrorHi: 'शान्ति कोई बाहरी वस्तु नहीं जिसे कहीं से प्राप्त करना पड़े; यह आपकी चेतना का सहज, स्वाभाविक स्वरूप है। जब दौड़ना और पकड़ना रुकता है, तो शान्ति स्वतः प्रकाशित हो जाती है।',
    empathyMirrorNe: 'शान्ति बाहिरी संसारबाट खोजेर ल्याउने वस्तु होइन; यो तपाईंको आफ्नै चेतनाको मूल स्वरूप हो। जब चाहना र छटपटी रोकिन्छ, शान्ति आफैँ झल्कन्छ।',
    analogyTitleEn: 'The Still Forest Pool',
    analogyTitleHi: 'निष्कम्प सरोवर दृष्टान्त · शान्त जल और तलहटी',
    analogyTitleNe: 'शान्त तलाउ दृष्टान्त · कञ्चन पानी र मोती',
    analogyBodyEn: 'When leaves stop falling and the breeze settles, a forest pond becomes so crystal still that you can see pearls resting on the sandy bed. When the modifications of mind subside, the Atman shines in Its pristine glory.',
    analogyBodyHi: 'जब हवा थम जाती है, तो वन का सरोवर इतना स्थिर और स्वच्छ हो जाता है कि उसकी तलहटी में पड़े कंकड़ भी स्पष्ट दिखने लगते हैं। जब मन की वृत्तियाँ शान्त होती हैं, तो आत्मा अपने विशुद्ध स्वरूप में चमक उठती है।',
    analogyBodyNe: 'जब बतास रोकिन्छ, वनको तलाउ यति शान्त र कञ्चन बन्छ कि पिँधमा रहेका वस्तुहरू छर्लङ्ग देखिन्छन्। जब मनका तरङ्गहरू शान्त हुन्छन्, आत्मा आफ्नै तेजमा चम्किन्छ।',
    sankalpaSanskrit:
        'शान्तं शिवमद्वैतम्। ॐ पूर्णमदः पूर्णमिदं पूर्णात्पूर्णमुदच्यते॥',
    sankalpaMeaningEn:
        'Peace is my natural state; I abide in undisturbed serenity.',
    sankalpaMeaningHi:
        'शान्ति मेरा स्वाभाविक स्वरूप है; मैं नित्य शान्त और अविचल हूँ।',
    sankalpaMeaningNe:
        'शान्ति मेरो स्वाभाविक स्वरूप हो; म नित्य शान्त र निश्चल छु।',
    steps: [
      InnerPracticeStep(
        labelEn: 'Bathe in the Present Silence',
        labelHi: 'मौन-निमज्जन · ध्वनियों के बीच का मौन',
        labelNe: 'मौन-निमज्जन · आवाजहरूबीचको मौन',
        tagEn: 'Silent Witness',
        tagHi: 'मौन',
        tagNe: 'मौन',
        bodyEn: 'Listen to the silence between the sounds in the room. That background silence has no age, no problems, and no hurry. Rest in it.',
        bodyHi: 'कक्ष में सुनाई दे रही ध्वनियों के बीच उपस्थित मौन को सुनें। उस मौन की न कोई आयु है, न कोई समस्या, न कोई हतारो। उसी में स्थित हो जाएँ।',
        bodyNe: 'कोठामा सुनिने आवाजहरूको बीचको मौनतालाई सुन्नुहोस्। त्यो मौनताको कुनै उमेर छैन, कुनै समस्या छैन, कुनै हतार छैन। त्यसमा विश्राम गर्नुहोस्।',
        icon: Icons.hearing_rounded,
      ),
      InnerPracticeStep(
        labelEn: 'Cultivate Samatva (Equanimity)',
        labelHi: 'समत्व-योग · सुख-दुःख में एकरसता',
        labelNe: 'समत्व-योग · सुख-दुःखमा एकरसता',
        tagEn: 'Balance',
        tagHi: 'समत्व',
        tagNe: 'समत्व',
        bodyEn: 'Notice praise and blame, gain and loss, hot and cold. Greet both sides of life with the same gracious, unshakable smile.',
        bodyHi: 'प्रशंसा और निन्दा, लाभ और हानि — दोनों को जीवन की बहती धारा मानकर साक्षी भाव से मुस्कराते हुए देखें।',
        bodyNe: 'प्रशंसा र निन्दा, लाभ र हानि — दुवैलाई जीवनको बग्दो खोला सम्झेर साक्षी भावले हेर्नुहोस्।',
        icon: Icons.swap_horiz_rounded,
      ),
      InnerPracticeStep(
        labelEn: 'Radiate Peace Outward',
        labelHi: 'शान्ति-प्रसार · सर्व-कल्याण की प्रार्थना',
        labelNe: 'शान्ति-प्रसार · सर्व-कल्याणको प्रार्थना',
        tagEn: 'Universal Peace',
        tagHi: 'शान्ति-मन्त्र',
        tagNe: 'शान्ति-मन्त्र',
        bodyEn: 'Silently repeat: "Om Shanti, Shanti, Shanti." Wish peace to every creature north, south, east, and west without exception.',
        bodyHi: 'मन ही मन जपें: "ॐ शान्तिः शान्तिः शान्तिः।" समस्त दिशाओं के प्रत्येक जीव के लिए बिना शर्त शान्ति की कामना करें।',
        bodyNe: 'मनमनै दोहोर्याउनुहोस्: "ॐ शान्तिः शान्तिः शान्तिः।" सबै दिशाका सम्पूर्ण प्राणीहरूका लागि निशर्त शान्तिको कामना गर्नुहोस्।',
        icon: Icons.public_rounded,
      ),
    ],
    starterPromptsEn: [
      'How can I maintain inner peace when surrounded by external chaos?',
      'What is the Vedantic definition of Shanti (supreme peace)?',
    ],
    starterPromptsHi: [
      'बाहरी कोलाहल के बीच भी मैं आन्तरिक शान्ति कैसे बनाए रखूँ?',
      'वेदान्त में परम शान्ति की क्या परिभाषा दी गई है?',
    ],
    starterPromptsNe: [
      'बाहिरी कोलाहलका बीच पनि म आन्तरिक शान्ति कसरी कायम राख्ने?',
      'वेदान्तमा परम शान्तिको वास्तविक स्वरूप के हो?',
    ],
  ),

  // 9. GRATEFUL
  InnerStateItem(
    id: 'grateful',
    titleEn: 'Grateful',
    titleHi: 'कृतज्ञ',
    titleNe: 'कृतज्ञ',
    fullTitleEn: 'Gratitude, Reverence & Inner Fullness',
    fullTitleHi: 'कृतज्ञता, श्रद्धा एवं पूर्णता',
    fullTitleNe: 'कृतज्ञता, श्रद्धा र पूर्णता',
    badgeEn: 'Gratitude · Fullness',
    badgeHi: 'कृतज्ञता · पूर्णता',
    badgeNe: 'कृतज्ञता · पूर्णता',
    acharyaTopicTitleEn: 'Gratitude & Fullness',
    sanskrit: 'कृतज्ञता · पूर्णता',
    icon: Icons.wb_sunny_rounded,
    verseId: 'tattvabodha_001',
    femaleAsset: 'assets/inner_states/state_grateful_female.webp',
    maleAsset: 'assets/inner_states/state_grateful_male.webp',
    lightAccent: Color(0xFFC07A10),
    darkAccent: Color(0xFFFBBF24),
    empathyMirrorEn: 'When the heart overflows with gratitude, the illusion of lack is dissolved. Gratitude is the recognition that every breath, every teaching, and every challenge is a gift from the cosmic order (Rita).',
    empathyMirrorHi: 'जब हृदय कृतज्ञता से भर उठता है, तो अभाव का सारा भ्रम मिट जाता है। कृतज्ञता यह स्वीकार करना है कि प्रत्येक श्वास, प्रत्येक ज्ञान और प्रत्येक चुनौती ईश्वर का वरदान है।',
    empathyMirrorNe: 'जब मन कृतज्ञताले भरिन्छ, अभावको सम्पूर्ण भ्रम बिलाउँछ। कृतज्ञता भनेको प्रत्येक श्वास, ज्ञान र चुनौती ईश्वरीय व्यवस्थाको उपहार हो भनी स्वीकार्नु हो।',
    analogyTitleEn: 'Purnam: The Infinite Whole',
    analogyTitleHi: 'पूर्ण-मन्त्र दृष्टान्त · अखण्ड पूर्णता',
    analogyTitleNe: 'पूर्ण-मन्त्र दृष्टान्त · अखण्ड पूर्णता',
    analogyBodyEn: 'The ancient Shanti mantra sings: "That is Full, This is Full; from Fullness comes Fullness. When Fullness is subtracted from Fullness, Fullness alone remains." You are not an empty vessel needing to be filled; you are fullness itself.',
    analogyBodyHi: 'उपनिषद् गाता है: "वह पूर्ण है, यह भी पूर्ण है; पूर्ण से पूर्ण ही प्रकट होता है। पूर्ण में से पूर्ण निकाल लेने पर भी पूर्ण ही शेष रहता है।" आप खाली पात्र नहीं, साक्षात् पूर्णता हैं।',
    analogyBodyNe: 'उपनिषद् भन्दछ: "त्यो पूर्ण छ, यो पनि पूर्ण छ; पूर्णबाट पूर्ण नै निस्कन्छ। पूर्णबाट पूर्ण निकाल्दा पनि पूर्ण नै बाँकी रहन्छ।" तपाईं रित्तो भाँडो होइन, साक्षात् पूर्णता हुनुहुन्छ।',
    sankalpaSanskrit: 'ॐ पूर्णमदः पूर्णमिदं पूर्णात्पूर्णमुदच्यते। पूर्णस्य पूर्णमादाय पूर्णमेवावशिष्यते॥',
    sankalpaMeaningEn:
        'I am full, complete, and deeply grateful for this sacred moment.',
    sankalpaMeaningHi:
        'मैं नित्य पूर्ण हूँ और इस पावन क्षण के प्रति अगाध रूप से कृतज्ञ हूँ।',
    sankalpaMeaningNe:
        'म नित्य पूर्ण छु र यस पवित्र क्षणप्रति हृदयदेखि कृतज्ञ छु।',
    steps: [
      InnerPracticeStep(
        labelEn: 'Count Three Unearned Blessings',
        labelHi: 'अयाचित-अनुग्रह · तीन अनमोल उपहार',
        labelNe: 'अयाचित-अनुग्रह · तीन अमूल्य उपहार',
        tagEn: 'Recognition',
        tagHi: 'अनुग्रह',
        tagNe: 'अनुग्रह',
        bodyEn: 'Name three gifts you did nothing to earn: the beating heart, the morning light, and the wisdom of the sages that reached you across millennia.',
        bodyHi: 'तीन ऐसे वरदानों का स्मरण करें जिनके लिए आपने कोई मूल्य नहीं चुकाया: यह धड़कता हृदय, प्रातःकाल का प्रकाश और ऋषियों का अमर ज्ञान।',
        bodyNe: 'ती तीनवटा उपहार सम्झनुहोस् जसका लागि तपाईंले कुनै मूल्य चुकाउनुपरेको छैन: यो धड्किरहेको मुटु, बिहानीको घाम र ऋषिहरूको ज्ञान।',
        icon: Icons.card_giftcard_rounded,
      ),
      InnerPracticeStep(
        labelEn: 'Shift from Lack to Abundance',
        labelHi: 'पूर्णता-बोध · अभाव से परिपूर्णता',
        labelNe: 'पूर्णता-बोध · अभावबाट परिपूर्णता',
        tagEn: 'Inner Fullness',
        tagHi: 'पूर्णत्व',
        tagNe: 'पूर्णत्व',
        bodyEn: 'Whenever mind whispers "I need more to be complete," answer with: "Consciousness in me is already whole; nothing real is missing."',
        bodyHi: 'जब भी मन कहे "मुझे पूर्ण होने के लिए और चाहिए," तो उत्तर दें: "मुझमें स्थित आत्मा पहले से ही पूर्ण है; कुछ भी अधूरा नहीं।"',
        bodyNe: 'जब मनले भन्छ "मलाई पूर्ण हुन अझै केही चाहिन्छ," तब भन्नुहोस्: "मभित्रको आत्मा पहिल्यै पूर्ण छ; केही अपूरो छैन।"',
        icon: Icons.all_inclusive_rounded,
      ),
      InnerPracticeStep(
        labelEn: 'Perform a Dedication of Gratitude',
        labelHi: 'यज्ञ-भाव · कर्म का समर्पण',
        labelNe: 'यज्ञ-भाव · कर्मको समर्पण',
        tagEn: 'Offering',
        tagHi: 'यज्ञ',
        tagNe: 'यज्ञ',
        bodyEn: 'Dedicate the best effort of your day as an offering (Yajna) to the divine reality that sustains every atom of creation.',
        bodyHi: 'आज के अपने सर्वश्रेष्ठ कर्म को उस विराट शक्ति के प्रति कृतज्ञता की आहुति (यज्ञ) के रूप में समर्पित कर दें।',
        bodyNe: 'आजको आफ्नो उत्कृष्ट कर्मलाई यस सृष्टिलाई धान्ने विराट शक्तिको पाउमा कृतज्ञताको भेटी (यज्ञ) को रूपमा चढाउनुहोस्।',
        icon: Icons.volunteer_activism_rounded,
      ),
    ],
    starterPromptsEn: [
      'What is the philosophical meaning of the Purnamadah Shanti mantra?',
      'How does practicing gratitude lead directly to Self-realization?',
    ],
    starterPromptsHi: [
      'पूर्णमदः पूर्णमिदम् शान्ति मन्त्र का तात्त्विक अर्थ क्या है?',
      'कृतज्ञता का भाव मनुष्य को आत्म-साक्षात्कार तक कैसे पहुँचाता है?',
    ],
    starterPromptsNe: [
      'पूर्णमदः पूर्णमिदम् मन्त्रको तात्त्विक रहस्य के हो?',
      'कृतज्ञताको साधनाले आत्म-साक्षात्कारको ढोका कसरी खोल्छ?',
    ],
  ),
];

/// Minimal, elegant Inner State Wheel Section for the Home Page.
/// Features the continuously orbiting Bhava-Chakra wheel and a clean preview card below.
class InnerStateWheelSection extends StatefulWidget {
  const InnerStateWheelSection({super.key, required this.app});

  final AppController app;

  @override
  State<InnerStateWheelSection> createState() => _InnerStateWheelSectionState();
}

class _InnerStateWheelSectionState extends State<InnerStateWheelSection>
    with TickerProviderStateMixin {
  late final AnimationController _orbitController;
  late final AnimationController _snapController;

  double _wheelAngle = math.pi / 2;
  double _snapStartAngle = math.pi / 2;
  double _snapTargetAngle = math.pi / 2;

  int? _selectedIndex = 0;

  bool get _isTestEnv =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();

    _orbitController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 48),
    )..addListener(_onOrbitTick);

    _snapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    )..addListener(_onSnapTick);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!_isTestEnv && !MediaQuery.disableAnimationsOf(context)) {
        _orbitController.repeat();
      }
    });
  }

  void _onOrbitTick() {
    if (_snapController.isAnimating || !mounted) return;
    setState(() {
      _wheelAngle = (_wheelAngle + 0.0022) % (2 * math.pi);
    });
  }

  void _onSnapTick() {
    if (!mounted) return;
    final t = Curves.easeOutCubic.transform(_snapController.value);
    setState(() {
      _wheelAngle = _snapStartAngle + (_snapTargetAngle - _snapStartAngle) * t;
    });
  }

  @override
  void dispose() {
    _orbitController.dispose();
    _snapController.dispose();
    super.dispose();
  }

  void _selectStateIndex(int index) {
    final count = kInnerStates.length;
    final step = (2 * math.pi) / count;
    final desiredMod = (math.pi / 2 - index * step) % (2 * math.pi);
    final currentMod = _wheelAngle % (2 * math.pi);

    double delta = desiredMod - currentMod;
    if (delta > math.pi) delta -= 2 * math.pi;
    if (delta < -math.pi) delta += 2 * math.pi;

    setState(() {
      _selectedIndex = index;
      _snapStartAngle = _wheelAngle;
      _snapTargetAngle = _wheelAngle + delta;
    });

    if (_isTestEnv || MediaQuery.disableAnimationsOf(context)) {
      setState(() {
        _wheelAngle = _snapTargetAngle;
      });
    } else {
      _snapController.forward(from: 0).then((_) {
        if (mounted &&
            !_isTestEnv &&
            !MediaQuery.disableAnimationsOf(context)) {
          _orbitController.repeat();
        }
      });
    }
  }

  int _frontMostIndex() {
    final count = kInnerStates.length;
    final step = (2 * math.pi) / count;
    int bestIdx = 0;
    double bestSin = -2.0;
    for (int i = 0; i < count; i++) {
      final theta = _wheelAngle + i * step;
      final s = math.sin(theta);
      if (s > bestSin) {
        bestSin = s;
        bestIdx = i;
      }
    }
    return bestIdx;
  }

  void _openDedicatedSanctuaryScreen(
    BuildContext context,
    InnerStateItem state,
    String gender,
    AppLanguage lang,
    bool isDark,
  ) {
    if (widget.app.isLimitedAccessMode) {
      showFeatureUnavailableSheet(
        context: context,
        app: widget.app,
        feature: RestrictedFeature.innerState,
      );
      return;
    }
    Navigator.of(context).push(
      AtmaPageRoute<void>(
        builder: (_) =>
            InnerStateGuidanceScreen(app: widget.app, initialStateId: state.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.app, widget.app.auth]),
      builder: (context, _) {
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        final lang = widget.app.uiLanguage;
        final gender = widget.app.effectiveGender;
        final focusedIndex = _selectedIndex ?? _frontMostIndex();
        final focusedState = kInnerStates[focusedIndex];
        final accent = focusedState.accentFor(isDark);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Clean minimal section header without toggle pills
            SectionLabel(context.tr('INNER STATE & GUIDANCE')),
            const SizedBox(height: 12),

            // Dynamic Rotating Inner State Wheel (Bhava-Chakra)
            _buildRotatingWheel(
              context: context,
              isDark: isDark,
              lang: lang,
              gender: gender,
              focusedIndex: focusedIndex,
              focusedState: focusedState,
              accent: accent,
            ),

            const SizedBox(height: 12),

            // Minimal Preview Card on Home Screen
            _buildMinimalHomePreviewCard(
              context: context,
              state: focusedState,
              isDark: isDark,
              lang: lang,
              gender: gender,
              accent: accent,
            ),
          ],
        );
      },
    );
  }

  /// Builds the dynamic rotating Bhava-Chakra wheel.
  Widget _buildRotatingWheel({
    required BuildContext context,
    required bool isDark,
    required AppLanguage lang,
    required String gender,
    required int focusedIndex,
    required InnerStateItem focusedState,
    required Color accent,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final wheelSize = maxW.clamp(300.0, 360.0);
        final center = Offset(wheelSize / 2, wheelSize / 2);
        final orbitRadius = wheelSize * 0.355;
        final innerRadius = wheelSize * 0.19;
        final hubRadius = wheelSize * 0.17;
        final count = kInnerStates.length;
        final stepAngle = (2 * math.pi) / count;
        final focusedAngle = _wheelAngle + focusedIndex * stepAngle;

        return Center(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: (_) {
              _snapController.stop();
            },
            onPanUpdate: (details) {
              final dx = details.localPosition.dx - center.dx;
              final dy = details.localPosition.dy - center.dy;
              final dist = math.sqrt(dx * dx + dy * dy);
              if (dist < 24) return;
              final deltaAngle =
                  (details.delta.dx * (-dy) + details.delta.dy * dx) /
                  (dist * dist * 1.15);
              setState(() {
                _wheelAngle = (_wheelAngle + deltaAngle) % (2 * math.pi);
                _selectedIndex = _frontMostIndex();
              });
            },
            onPanEnd: (_) {
              if (!_isTestEnv && !MediaQuery.disableAnimationsOf(context)) {
                _orbitController.repeat();
              }
            },
            child: SizedBox(
              width: wheelSize,
              height: wheelSize,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  // Ambient radial glow behind wheel
                  Container(
                    width: wheelSize * 0.88,
                    height: wheelSize * 0.88,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          accent.withValues(alpha: isDark ? 0.18 : 0.13),
                          AtmaColors.gold.withValues(
                            alpha: isDark ? 0.06 : 0.05,
                          ),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.58, 1.0],
                      ),
                    ),
                  ),

                  // Sacred Mandala & Concentric Orbital Rings Painter
                  CustomPaint(
                    size: Size(wheelSize, wheelSize),
                    painter: BhavaChakraPainter(
                      wheelAngle: _wheelAngle,
                      nodeCount: count,
                      accentColor: accent,
                      isDark: isDark,
                      orbitRadius: orbitRadius,
                      innerRadius: innerRadius,
                      focusedAngle: focusedAngle,
                    ),
                  ),

                  // Center Focal Hub: Tap to open full screen sanctuary
                  GestureDetector(
                    onTap: () {
                      _openDedicatedSanctuaryScreen(
                        context,
                        focusedState,
                        gender,
                        lang,
                        isDark,
                      );
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.easeOutCubic,
                      width: hubRadius * 2,
                      height: hubRadius * 2,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: accent.withValues(
                              alpha: isDark ? 0.38 : 0.25,
                            ),
                            blurRadius: 24,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ClipOval(
                            child: CloudAssetManager.instance.buildImage(
                              assetPath: focusedState.assetForGender(gender),
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                color: accent.withValues(alpha: 0.2),
                                child: Icon(
                                  focusedState.icon,
                                  color: accent,
                                  size: 36,
                                ),
                              ),
                            ),
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.15),
                                  Colors.black.withValues(alpha: 0.72),
                                ],
                                stops: const [0.0, 0.52, 1.0],
                              ),
                            ),
                          ),
                          Positioned(
                            left: 8,
                            right: 8,
                            bottom: 12,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  focusedState.titleFor(lang),
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFFFFE5A3),
                                    letterSpacing: 0.3,
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  context.tr('Tap to Expand'),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white.withValues(alpha: 0.90),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Orbiting 9 Inner State Nodes — Concentric to the orbital rings
                  for (int i = 0; i < count; i++)
                    _buildOrbitingNode(
                      context: context,
                      index: i,
                      state: kInnerStates[i],
                      center: center,
                      orbitRadius: orbitRadius,
                      stepAngle: stepAngle,
                      isFocused: i == focusedIndex,
                      gender: gender,
                      lang: lang,
                      isDark: isDark,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildOrbitingNode({
    required BuildContext context,
    required int index,
    required InnerStateItem state,
    required Offset center,
    required double orbitRadius,
    required double stepAngle,
    required bool isFocused,
    required String gender,
    required AppLanguage lang,
    required bool isDark,
  }) {
    final theta = _wheelAngle + index * stepAngle;
    final x = center.dx + orbitRadius * math.cos(theta);
    final y = center.dy + orbitRadius * math.sin(theta);
    final depthFactor = (math.sin(theta) + 1.0) / 2.0;
    final nodeSize = 46.0 + depthFactor * 16.0;
    final accent = state.accentFor(isDark);
    const boxWidth = 96.0;

    return Positioned(
      left: x - boxWidth / 2,
      top: y - nodeSize / 2,
      width: boxWidth,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _selectStateIndex(index),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: isFocused ? 1.15 : 1.0,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutBack,
              child: Container(
                width: nodeSize,
                height: nodeSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isFocused
                        ? accent
                        : accent.withValues(alpha: 0.35 + depthFactor * 0.40),
                    width: isFocused ? 2.8 : 1.6,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isFocused
                          ? accent.withValues(alpha: 0.50)
                          : Colors.black.withValues(
                              alpha: isDark ? 0.35 : 0.12,
                            ),
                      blurRadius: isFocused ? 14 : 6,
                      spreadRadius: isFocused ? 2 : 0,
                    ),
                  ],
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ClipOval(
                      child: CloudAssetManager.instance.buildImage(
                        assetPath: state.assetForGender(gender),
                        fit: BoxFit.cover,
                        width: nodeSize,
                        height: nodeSize,
                      ),
                    ),
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        padding: const EdgeInsets.all(3.5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: accent,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.3),
                              blurRadius: 3,
                            ),
                          ],
                        ),
                        child: Icon(
                          state.icon,
                          size: (10 + depthFactor * 3.5).clamp(10.0, 13.5),
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 3),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1D1714).withValues(alpha: 0.90)
                    : Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isFocused
                      ? accent
                      : AtmaColors.muted(context).withValues(alpha: 0.2),
                  width: isFocused ? 1.2 : 0.6,
                ),
              ),
              child: Text(
                state.titleFor(lang),
                maxLines: 1,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isFocused ? FontWeight.w700 : FontWeight.w600,
                  color: isFocused
                      ? accent
                      : (isDark
                            ? Colors.white.withValues(alpha: 0.88)
                            : Colors.black.withValues(alpha: 0.88)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Minimal Preview Card matching the user's home screen screenshot:
  /// Hero Picture + Active Language Badge + Expand Button + Heading.
  Widget _buildMinimalHomePreviewCard({
    required BuildContext context,
    required InnerStateItem state,
    required bool isDark,
    required AppLanguage lang,
    required String gender,
    required Color accent,
  }) {
    final theme = Theme.of(context);
    final assetPath = state.assetForGender(gender);
    final surfaceBg = isDark
        ? const Color(0xFF211B17)
        : const Color(0xFFFFFAF2);

    return InkWell(
      onTap: () =>
          _openDedicatedSanctuaryScreen(context, state, gender, lang, isDark),
      borderRadius: BorderRadius.circular(24),
      child: Container(
        key: ValueKey('preview_guidance_${state.id}_$gender'),
        decoration: BoxDecoration(
          color: surfaceBg,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: accent.withValues(alpha: isDark ? 0.30 : 0.18),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: isDark ? 0.18 : 0.10),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.05),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Expressive Vedic Anime Hero Art Banner
            AspectRatio(
              aspectRatio: 16 / 9.2,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CloudAssetManager.instance.buildImage(
                    assetPath: assetPath,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: accent.withValues(alpha: 0.18),
                      child: Center(
                        child: Icon(state.icon, size: 48, color: accent),
                      ),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.45),
                          Colors.transparent,
                          isDark
                              ? const Color(0xFF211B17)
                              : const Color(0xFFFFFAF2),
                        ],
                        stops: const [0.0, 0.45, 1.0],
                      ),
                    ),
                  ),
                  // Top-left State Badge in active language
                  Positioned(
                    top: 12,
                    left: 14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5.5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.58),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            state.icon,
                            size: 13,
                            color: const Color(0xFFFFDF94),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            state.titleFor(lang),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFFFEAB5),
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Top-right Expand Button
                  Positioned(
                    top: 10,
                    right: 12,
                    child: _HeroIconBadge(
                      icon: Icons.open_in_full_rounded,
                      tooltip: context.tr('Open Sanctuary View'),
                      onTap: () => _openDedicatedSanctuaryScreen(
                        context,
                        state,
                        gender,
                        lang,
                        isDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Heading below Picture matching user screenshot
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      state.fullTitleFor(lang),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: accent.withValues(alpha: 0.8),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroIconBadge extends StatelessWidget {
  const _HeroIconBadge({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.52),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Tooltip(
          message: tooltip,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, size: 16, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

/// Custom painter rendering the 3 concentric mandala orbits, spokes,
/// and apex marker strictly sharing the same center and radii as orbiting nodes.
class BhavaChakraPainter extends CustomPainter {
  const BhavaChakraPainter({
    required this.wheelAngle,
    required this.nodeCount,
    required this.accentColor,
    required this.isDark,
    required this.orbitRadius,
    required this.innerRadius,
    this.focusedAngle,
  });

  final double wheelAngle;
  final int nodeCount;
  final Color accentColor;
  final bool isDark;
  final double orbitRadius;
  final double innerRadius;
  final double? focusedAngle;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRingRadius = orbitRadius * 1.22;

    // 1. Concentric Ring 1: Inner guide ring
    final innerPaint = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.08)
          : Colors.black.withValues(alpha: 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawCircle(center, innerRadius, innerPaint);

    // 2. Concentric Ring 2: Primary node orbital ring
    final orbitPaint = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.16)
          : Colors.black.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(center, orbitRadius, orbitPaint);

    // 3. Concentric Ring 3: Outer containment boundary
    final outerPaint = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.06)
          : Colors.black.withValues(alpha: 0.04)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawCircle(center, outerRingRadius, outerPaint);

    // 4. Radiating spokes connecting hub to orbital ring
    final spokePaint = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.07)
          : Colors.black.withValues(alpha: 0.05)
      ..strokeWidth = 0.9;

    final stepAngle = (2 * math.pi) / nodeCount;
    for (int i = 0; i < nodeCount; i++) {
      final angle = wheelAngle + i * stepAngle;
      final start = Offset(
        center.dx + innerRadius * math.cos(angle),
        center.dy + innerRadius * math.sin(angle),
      );
      final end = Offset(
        center.dx + orbitRadius * math.cos(angle),
        center.dy + orbitRadius * math.sin(angle),
      );
      canvas.drawLine(start, end, spokePaint);
    }

    // 5. Highlight apex arc on orbital ring around focused node
    if (focusedAngle != null) {
      final apexPaint = Paint()
        ..color = accentColor.withValues(alpha: 0.70)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round;

      final arcRect = Rect.fromCircle(center: center, radius: orbitRadius);
      canvas.drawArc(
        arcRect,
        focusedAngle! - (math.pi / 16),
        math.pi / 8,
        false,
        apexPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant BhavaChakraPainter oldDelegate) =>
      oldDelegate.wheelAngle != wheelAngle ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.isDark != isDark ||
      oldDelegate.orbitRadius != orbitRadius ||
      oldDelegate.innerRadius != innerRadius ||
      oldDelegate.focusedAngle != focusedAngle;
}
