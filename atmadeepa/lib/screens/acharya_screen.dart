import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../content_catalog.dart';
import '../services/acharya_service.dart';
import '../services/cloud_asset_manager.dart';
import '../services/dipti_credit_service.dart';
import '../ui_components.dart';
import '../widgets/access_notice.dart';
import '../widgets/inner_state_guidance_section.dart';
import '../widgets/dipa_widgets.dart';
import 'login_screen.dart';
import '../widgets/ai_request_feedback.dart';
import '../widgets/ai_safety_widgets.dart';
import '../widgets/floated_voice_recording_sheet.dart';

enum AcharyaMode { inquiry, innerGuidance }

class AcharyaSessionState {
  AcharyaSessionState({
    required this.satsangText,
    required this.innerStateText,
    required this.satsangScrollOffset,
    required this.innerScrollOffset,
    required this.mode,
    required this.selectedTopicId,
    required this.selectedStreamId,
    required this.contextVisible,
  });

  final String satsangText;
  final String innerStateText;
  final double satsangScrollOffset;
  final double innerScrollOffset;
  final AcharyaMode mode;
  final String selectedTopicId;
  final String selectedStreamId;
  final bool contextVisible;
}

class InnerStateTopic {
  const InnerStateTopic({
    required this.id,
    required this.icon,
    required this.en,
    required this.hi,
    required this.ne,
    required this.sanskrit,
    required this.greetingEn,
    required this.greetingHi,
    required this.greetingNe,
    required this.starterPromptsEn,
    required this.starterPromptsHi,
    required this.starterPromptsNe,
  });

  final String id;
  final IconData icon;
  final String en;
  final String hi;
  final String ne;
  final String sanskrit;
  final String greetingEn;
  final String greetingHi;
  final String greetingNe;
  final List<String> starterPromptsEn;
  final List<String> starterPromptsHi;
  final List<String> starterPromptsNe;

  String title(AppLanguage lang) => switch (lang) {
    AppLanguage.hindi => hi,
    AppLanguage.nepali => ne,
    AppLanguage.english => en,
  };

  String greeting(AppLanguage lang) => switch (lang) {
    AppLanguage.hindi => greetingHi,
    AppLanguage.nepali => greetingNe,
    AppLanguage.english => greetingEn,
  };

  List<String> starters(AppLanguage lang) => switch (lang) {
    AppLanguage.hindi => starterPromptsHi,
    AppLanguage.nepali => starterPromptsNe,
    AppLanguage.english => starterPromptsEn,
  };
}

class AcharyaScreen extends StatefulWidget {
  const AcharyaScreen({
    super.key,
    required this.app,
    this.verseId,
    this.initialMode,
    this.initialTopicId,
    this.initialQuestion,
    this.inquiryLanguage,
    this.quizFollowUp = false,
  });
  final AppController app;
  final String? verseId;
  final String? initialMode;
  final String? initialTopicId;
  final String? initialQuestion;
  final AppLanguage? inquiryLanguage;
  final bool quizFollowUp;
  @override
  State<AcharyaScreen> createState() => _AcharyaScreenState();
}

class _AcharyaScreenState extends State<AcharyaScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final satsangInput = TextEditingController();
  final satsangFocus = FocusNode();
  final satsangScroll = ScrollController();

  final innerInput = TextEditingController();
  final innerFocus = FocusNode();
  final innerScroll = ScrollController();
  double _lastSatsangScrollOffset = 0.0;
  double _lastInnerScrollOffset = 0.0;
  bool _satsangHasMoreBelow = false;
  bool _innerHasMoreBelow = false;
  bool _scrollStateUpdateScheduled = false;

  TextEditingController get input =>
      currentMode == AcharyaMode.innerGuidance ? innerInput : satsangInput;
  FocusNode get inputFocus =>
      currentMode == AcharyaMode.innerGuidance ? innerFocus : satsangFocus;
  ScrollController get scroll =>
      currentMode == AcharyaMode.innerGuidance ? innerScroll : satsangScroll;

  bool contextVisible = true;
  AppController get app => widget.app;

  AcharyaMode currentMode = AcharyaMode.inquiry;
  String selectedTopicId = 'restless';
  bool _isListening = false;

  static const List<InnerStateTopic> innerStateTopics = [
    InnerStateTopic(
      id: 'restless',
      icon: Icons.waves_rounded,
      en: 'Restless & Disturbed',
      hi: 'अशान्त · विक्षेप',
      ne: 'अशान्त · विक्षेप',
      sanskrit: 'विक्षेपः (अशान्तिः)',
      greetingEn: 'Dear seeker, I sense the restless waves in your mind. What is happening within you right now? What event or racing thought has stirred this agitation? Share freely with me, and we will explore its roots together.',
      greetingHi: 'प्रिय साधक, मैं तुम्हारे मन की अशान्त तरंगों को अनुभव कर रहा हूँ। इस समय तुम्हारे भीतर क्या घट रहा है? किस विचार या घटना ने तुम्हें विचलित किया है? मुझे विस्तार से बताओ, हम साथ मिलकर इसके मूल तक चलेंगे।',
      greetingNe: 'प्रिय साधक, म तिम्रो मनको अशान्त तरङ्गहरू अनुभव गरिरहेको छु। अहिले तिम्रो भित्र के भइरहेको छ? कस्तो सोच वा घटनाले तिमीलाई विचलित बनाएको छ? मलाई विस्तारमा बताऊ, हामी सँगै यसको जरासम्म पुग्नेछौं।',
      starterPromptsEn: [
        'My mind is racing and cannot settle',
        'Something did not go as planned, causing anxiety',
        'How do I witness restlessness without getting caught in it?',
      ],
      starterPromptsHi: [
        'मन बहुत चंचल है, एकाग्र नहीं हो पा रहा',
        'कुछ चाहा था जो पूरा नहीं हुआ, बेचैनी है',
        'साक्षी भाव में मन की अशान्ति को कैसे देखें?',
      ],
      starterPromptsNe: [
        'मन धेरै चञ्चल छ, एकाग्र हुन सकेको छैन',
        'केही कुरा सोचेजस्तो भएन, मनमा हतार छ',
        'साक्षी भावमा मनको अशान्ति कसरी हेर्ने?',
      ],
    ),
    InnerStateTopic(
      id: 'sorrow',
      icon: Icons.cloud_outlined,
      en: 'Grief & Sorrow',
      hi: 'विषाद · शोक',
      ne: 'विषाद · शोक',
      sanskrit: 'विषादः (शोकः)',
      greetingEn: 'Dear seeker, I feel the heavy sorrow and burden in your heart. Tell me, what is truly happening within you today? Has a loss, disappointment, or loneliness weighed upon your mind? Speak freely with me.',
      greetingHi: 'प्रिय साधक, मैं तुम्हारे हृदय के विषाद और भारीपन को अनुभव कर रहा हूँ। मुझे बताओ, आज तुम्हारे भीतर वास्तव में क्या घट रहा है? क्या किसी वियोग, असफलता या अकेलेपन ने तुम्हें घेर रखा है? अपनी पूरी बात मुझसे साझा करो।',
      greetingNe: 'प्रिय साधक, म तिम्रो हृदयको विषाद र भारीपन महसुस गर्दैछु। मलाई भन, आज तिम्रो भित्र वास्तवमा के भइरहेको छ? के कुनै वियोग, असफलता वा दुःखले तिम्रो मन थिचेको छ? आफ्नो मनको सम्पूर्ण भार मलाई खोल।',
      starterPromptsEn: [
        'I feel deeply weighed down by sorrow and loneliness',
        'Grief over a past loss or regret keeps replaying',
        'How does Vedanta guide us beyond grief into the Atman?',
      ],
      starterPromptsHi: [
        'मुझे बहुत अकेलापन और उदासी महसूस हो रही है',
        'किसी पुरानी घटना या क्षति का दुख मन में गड़ा है',
        'वेदान्त शोक से मुक्ति का क्या उपाय बताता है?',
      ],
      starterPromptsNe: [
        'मलाई धेरै एक्लोपन र उदासी महसुस भइरहेको छ',
        'कुनै पुरानो घटना वा क्षतिको दुःख मनमा गढेको छ',
        'वेदान्तले शोकबाट मुक्तिको के उपाय देखाउँछ?',
      ],
    ),
    InnerStateTopic(
      id: 'doubt',
      icon: Icons.wb_twilight_rounded,
      en: 'Doubt & Delusion',
      hi: 'संशय · मोह',
      ne: 'संशय · मोह',
      sanskrit: 'संशयः (मोहः)',
      greetingEn: 'Dear seeker, doubt and delusion often cloud the light of discernment. What dilemma or confusion are you experiencing right now? What decision or circumstance has stirred uncertainty in your mind? Let us examine it together.',
      greetingHi: 'प्रिय साधक, संशय और मोह कभी-कभी विवेक की दृष्टि को ढक लेते हैं। तुम इस समय किस असमंजस या द्वंद्व में हो? किस निर्णय या परिस्थिति ने तुम्हारे भीतर यह शंका उत्पन्न की है? मुझे विस्तार से बताओ।',
      greetingNe: 'प्रिय साधक, संशय र मोहले कहिलेकाहीँ विवेकको दृष्टि धुमिल बनाउँछ। तिमी अहिले कस्तो दोधार वा अन्योलमा छौ? कुन निर्णय वा परिस्थितिले तिम्रो मनमा शङ्का जन्माइरहेको छ? मलाई विस्तारमा बताऊ।',
      starterPromptsEn: [
        'I am conflicted about a major life choice',
        'I have existential doubts about truth and spiritual liberation',
        'How does discrimination (Viveka) dissolve doubt?',
      ],
      starterPromptsHi: [
        'मैं जीवन के सही मार्ग और निर्णय को लेकर असमंजस में हूँ',
        'क्या आत्म-साक्षात्कार सच में संभव है, या मैं भ्रम में हूँ?',
        'संशय का निवारण कैसे करें?',
      ],
      starterPromptsNe: [
        'म जीवनको सही मार्ग र निर्णयबारे दोधारमा छु',
        'के आत्म-साक्षात्कार साँच्चै सम्भव छ, वा म भ्रममा छु?',
        'संशयको निवारण कसरी गर्ने?',
      ],
    ),
    InnerStateTopic(
      id: 'fear',
      icon: Icons.nightlight_round,
      en: 'Fear & Anxiety',
      hi: 'भय · चिन्ता',
      ne: 'भय · चिन्ता',
      sanskrit: 'भयम् (चिन्ता)',
      greetingEn: 'Dear seeker, fear and anxiety are projections of an imagined tomorrow. What fear has taken root within you? What are you afraid of losing, or what unknown outcome threatens your peace? Share your fear with me.',
      greetingHi: 'प्रिय साधक, भय और चिन्ता भविष्य की काल्पनिक छायाएँ हैं। तुम्हारे भीतर किस डर ने घर कर रखा है? क्या खो जाने का भय है, या कौन सा अज्ञात कल तुम्हें सता रहा है? अपने डर का कारण मुझे बताओ।',
      greetingNe: 'प्रिय साधक, भय र चिन्ता भविष्यको छाया मात्र हुन्। तिम्रो भित्र कुन डरले जरा गाडेको छ? के गुम्ला भन्ने भय छ, वा कुन अज्ञात भविष्यले तिमीलाई त्रसित बनाइरहेको छ? मलाई आफ्नो डरको बारेमा बताऊ।',
      starterPromptsEn: [
        'I feel overwhelmed by fear of an uncertain future',
        'Anxious thoughts keep anticipating worst-case scenarios',
        'How does recognizing the non-dual Self reveal Abhaya (fearlessness)?',
      ],
      starterPromptsHi: [
        'भविष्य और अनिश्चितता का भारी डर लग रहा है',
        'स्वास्थ्य, परिवार या सुरक्षा की निरंतर चिंता सता रही है',
        'अभय (भय-मुक्ति) का वेदान्ती रहस्य क्या है?',
      ],
      starterPromptsNe: [
        'भविष्य र अनिश्चितताको ठूलो त्रास छ',
        'स्वास्थ्य, परिवार वा सुरक्षाको निरन्तर चिन्ता लाग्छ',
        'अभय (भय-मुक्ति) को वेदान्ती रहस्य के हो?',
      ],
    ),
    InnerStateTopic(
      id: 'anger',
      icon: Icons.local_fire_department_outlined,
      en: 'Anger & Frustration',
      hi: 'क्रोध · असन्तोष',
      ne: 'क्रोध · असन्तोष',
      sanskrit: 'क्रोधः (अमर्षः)',
      greetingEn: 'Dear seeker, anger flares when reality clashes with our expectations. Who or what has stirred this frustration or resentment in you? Did something happen contrary to your desire? Share your thoughts with me, and we will calmly look at its root.',
      greetingHi: 'प्रिय साधक, क्रोध तब जन्म लेता है जब हमारी इच्छा और परिस्थिति में टकराव होता है। तुम्हें किसकी या किस बात की इतनी जलन या असन्तोष है? क्या तुम्हारी अपेक्षा पूरी नहीं हुई? मुझे बताओ, हम इस आवेश के मूल को समझेंगे।',
      greetingNe: 'प्रिय साधक, क्रोध तब उठ्छ जब हाम्रो अपेक्षा र वास्तविकताको बीचमा द्वन्द्व हुन्छ। तिमीलाई कसको वा कुन कुराको कारण यति रिस र असन्तोष उठेको छ? के तिम्रो इच्छा विपरीत केही भयो? मलाई भन, हामी यसको मूल पत्ता लगाउनेछौं।',
      starterPromptsEn: [
        'Someone’s unfair actions caused deep anger and bitterness',
        'Frustration over broken expectations and inability to control outcomes',
        'How do I witness anger without reacting destructively?',
      ],
      starterPromptsHi: [
        'किसी के व्यवहार से मुझे गहरा आघात और क्रोध पहुँचा है',
        'मेरी इच्छा और योजनाएँ बार-बार टूट रही हैं',
        'क्रोध को साक्षी भाव में कैसे रूपान्तरित करें?',
      ],
      starterPromptsNe: [
        'कसैको व्यवहारले मलाई गहिरो चोट र रिस दिएको छ',
        'मेरो इच्छा र योजना बारम्बार असफल भइरहेको छ',
        'क्रोधलाई साक्षी भावमा कसरी रूपान्तरण गर्ने?',
      ],
    ),
    InnerStateTopic(
      id: 'peace',
      icon: Icons.spa_outlined,
      en: 'Peace & Stillness',
      hi: 'शान्ति · उपशम',
      ne: 'शान्ति · उपशम',
      sanskrit: 'शान्तिः (उपशमः)',
      greetingEn: 'Dear seeker, peace and quietness of mind are sacred blessings. What stillness or ease are you tasting within right now? Would you like to anchor this quietness as the abiding Witness? Share your experience with me.',
      greetingHi: 'प्रिय साधक, मन की शान्ति और ठहराव एक पावन स्थिति है। इस समय तुम्हारे भीतर कैसी सहजता और शान्ति का अनुभव हो रहा है? क्या तुम इस शान्ति को साक्षी भाव में और अधिक गहरा करना चाहते हो? अपनी अनुभूति साझा करो।',
      greetingNe: 'प्रिय साधक, मनको शान्ति र उपशम एक पवित्र अवस्था हो। अहिले तिम्रो भित्र कस्तो सन्तुष्टि वा शान्त भाव अनुभव भइरहेको छ? के तिमी यस शान्तिलाई साक्षी भावमा अझ गहिरो बनाउन चाहन्छौ? मलाई आफ्नो अनुभूति सुनाऊ।',
      starterPromptsEn: [
        'How can I sustain this inner stillness amidst daily demands?',
        'My mind is quiet now; how do I deepen into resting as Awareness?',
        'What is the contemplation on Satchidananda?',
      ],
      starterPromptsHi: [
        'मैं इस शान्त स्थिति को दिनभर के कार्यों में कैसे स्थिर रखूँ?',
        'इस समय मन ठहरा हुआ है, आत्मा में विश्राम कैसे लें?',
        'सच्चिदानन्द स्वरूप का ध्यान कैसे करें?',
      ],
      starterPromptsNe: [
        'म यो शान्त अवस्थालाई दिनहुँको काममा कसरी स्थिर राखूँ?',
        'अहिले मन स्थिर छ, आत्माको स्वरूपमा कसरी विश्राम लिने?',
        'सच्चिदानन्द स्वरूपको ध्यान कसरी गर्ने?',
      ],
    ),
    InnerStateTopic(
      id: 'lonely',
      icon: Icons.nights_stay_outlined,
      en: 'Loneliness & Isolation',
      hi: 'एकाकीपन · सूनापन',
      ne: 'एक्लोपन · शून्यता',
      sanskrit: 'एकाकित्वम् (अद्वैतम्)',
      greetingEn: 'Dear seeker, feeling isolated or unseen can weigh quietly upon the soul. Are you experiencing loneliness or feeling separated from others? Speak with me; in the vision of Advaita, the space in your heart is seamless with the whole universe.',
      greetingHi: 'प्रिय साधक, अकेलापन या उपेक्षित महसूस होना मन को बोझिल कर देता है। क्या तुम एकाकीपन या दूसरों से दूरी अनुभव कर रहे हो? मुझसे कहो; अद्वैत की दृष्टि में तुम्हारे हृदय का आकाश सम्पूर्ण सृष्टि से अभिन्न है।',
      greetingNe: 'प्रिय साधक, एक्लोपन वा कसैले नबुझेको महसुस हुँदा मन उदास हुन्छ। के तिमी एक्लोपन वा अरूबाट टाढा भएको महसुस गर्दैछौ? मलाई भन; अद्वैतको दृष्टिमा तिम्रो मुटुको आकाश सम्पूर्ण ब्रह्माण्डसँग अभिन्न छ।',
      starterPromptsEn: [
        'I feel painfully lonely and disconnected from people',
        'How does Vedanta transform loneliness into sacred solitude (Ekānta)?',
        'What does the Upanishad mean by "Brahman is without a second"?',
      ],
      starterPromptsHi: [
        'मुझे बहुत अकेलापन और सबसे अलगाव महसूस हो रहा है',
        'वेदान्त अकेलेपन को पावन एकान्त (एकान्त-रस) में कैसे बदलता है?',
        'उपनिषद् के "अद्वितीय ब्रह्म" का वास्तविक अनुभव क्या है?',
      ],
      starterPromptsNe: [
        'मलाई धेरै एक्लोपन र सबैबाट अलग्गिएको महसुस भइरहेको छ',
        'वेदान्तले एक्लोपनलाई पावन एकान्त (एकान्त-रस) मा कसरी बदल्छ?',
        'उपनिषद्को "अद्वितीय ब्रह्म" को वास्तविक अनुभूति के हो?',
      ],
    ),
    InnerStateTopic(
      id: 'weary',
      icon: Icons.battery_3_bar_rounded,
      en: 'Exhaustion & Burnout',
      hi: 'थकान · क्लान्ति',
      ne: 'थकान · क्लान्ति',
      sanskrit: 'श्रमः (विश्रान्तिः)',
      greetingEn: 'Dear seeker, constant striving drains the intellect and the body. What heavy responsibilities or worries are you carrying right now? Set the psychological baggage down for a moment and let us look at resting in pure Being.',
      greetingHi: 'प्रिय साधक, निरन्तर दौड़-भाग बुद्धि और शरीर दोनों को थका देती है। इस समय तुम पर किस जिम्मेदारी या चिन्ता का भारी बोझ है? थोड़ी देर के लिए इस मानसिक गठरी को नीचे रख दो; हम साक्षी भाव में विश्राम करना सीखेंगे।',
      greetingNe: 'प्रिय साधक, निरन्तरको दौडधुपले बुद्धि र शरीर दुवैलाई गलाउँछ। अहिले तिमीमाथि कुन जिम्मेवारी वा चिन्ताको गह्रौँ भारी छ? केही क्षणका लागि यो मानसिक भारी बिसाऊ; हामी साक्षी भावमा विश्राम गर्न सिक्नेछौं।',
      starterPromptsEn: [
        'I feel emotionally exhausted and burned out from daily pressures',
        'How do I work sincerely without carrying the anxious burden of doership (Kartritva)?',
        'Teach me how to find deep rest in the Witness (Turiya)',
      ],
      starterPromptsHi: [
        'मैं दैनिक तनाव और भागदौड़ से पूरी तरह थक चुका हूँ',
        'कर्तृत्व के अहंकार और चिंता के बिना कर्म कैसे करें?',
        'तुरीय चेतना में सच्चा विश्राम कैसे प्राप्त करें?',
      ],
      starterPromptsNe: [
        'म दैनिक तनाव र दौडधुपबाट पूर्ण रूपमा थकित छु',
        'कर्तापनको अहङ्कार र चिन्ताबिना कर्म कसरी गर्ने?',
        'तुरीय चेतनामा साँचो विश्राम कसरी पाउने?',
      ],
    ),
    InnerStateTopic(
      id: 'grateful',
      icon: Icons.wb_sunny_rounded,
      en: 'Gratitude & Reverence',
      hi: 'कृतज्ञता · पूर्णता',
      ne: 'कृतज्ञता · पूर्णता',
      sanskrit: 'कृतज्ञता (पूर्णत्वम्)',
      greetingEn: 'Dear seeker, gratitude is the golden threshold where the sense of lack disappears and the heart recognizes fullness (Pūrṇatva). What grace, insight, or blessing are you thankful for today? Let us celebrate this fullness together.',
      greetingHi: 'प्रिय साधक, कृतज्ञता वह पावन द्वार है जहाँ अभाव की भावना मिट जाती है और हृदय पूर्णता (पूर्णत्व) का अनुभव करता है। आज तुम किस कृपा, ज्ञान या उपहार के लिए आभारी हो? आओ, मिलकर इस पूर्णता का उत्सव मनाएँ।',
      greetingNe: 'प्रिय साधक, कृतज्ञता त्यो पवित्र द्वार हो जहाँ अभावको भावना मेटिन्छ र हृदयले पूर्णता (पूर्णत्व) महसुस गर्दछ। आज तिमी कुन कृपा, ज्ञान वा उपहारका लागि आभारी छौ? आऊ, मिलेर यस पूर्णताको उत्सव मनाऔं।',
      starterPromptsEn: [
        'My heart is full of gratitude today; how do I deepen this reverence?',
        'How does Vedanta explain the peace of Pūrṇam (Wholeness)?',
        'How do I turn grateful awareness into unconditional devotion and Self-knowledge?',
      ],
      starterPromptsHi: [
        'आज मेरा हृदय गहरी कृतज्ञता से भरा है; इस श्रद्धा को और गहरा कैसे करूँ?',
        'वेदान्त "पूर्णमदः पूर्णमिदम्" का क्या रहस्य समझाता है?',
        'कृतज्ञता को आत्म-विचार और निष्काम भक्ति में कैसे बदलें?',
      ],
      starterPromptsNe: [
        'आज मेरो मन गहिरो कृतज्ञताले भरिएको छ; यो श्रद्धालाई अझ गहिरो कसरी बनाउने?',
        'वेदान्तले "पूर्णमदः पूर्णमिदम्" को के रहस्य सम्झाउँछ?',
        'कृतज्ञतालाई आत्म-विचार र निष्काम भक्तिमा कसरी बदल्ने?',
      ],
    ),
    InnerStateTopic(
      id: 'freeform',
      icon: Icons.psychology_outlined,
      en: 'Speak My Mind',
      hi: 'मन की बात',
      ne: 'मेरो मनको कुरा',
      sanskrit: 'आत्मानुसन्धानम्',
      greetingEn: 'Dear seeker, I am fully here with you. Whatever is unfolding in your mind—a feeling, an event, or an unspoken burden—speak freely. Tell me, what is actually happening within you today?',
      greetingHi: 'प्रिय साधक, मैं यहाँ तुम्हारी बात सुनने के लिए पूर्ण रूप से उपस्थित हूँ। तुम्हारे मन में जो कुछ भी चल रहा है—कोई भावना, कोई घटना या अनकहा दर्द—निःसंकोच मुझसे कहो। मुझे बताओ, आज तुम्हारे भीतर क्या घट रहा है?',
      greetingNe: 'प्रिय साधक, म यहाँ तिम्रो कुरा सुन्न पूर्ण उपस्थित छु। तिम्रो मनमा जे चलिरहेको छ—चाहे त्यो कुनै भावना होस्, घटना होस् वा मौन पीडा—निःसङ्कोच मलाई भन। मलाई बताऊ, आज तिम्रो भित्र के भइरहेको छ?',
      starterPromptsEn: [
        'I want to understand who I truly am beyond this identity',
        'So many tangled thoughts and feelings are stirring today',
        'I seek guidance on discovering lasting inner freedom',
      ],
      starterPromptsHi: [
        'मुझे जीवन का अर्थ और अपना वास्तविक स्वरूप समझना है',
        'आज मेरे मन में बहुत सी बातें एक साथ चल रही हैं',
        'मैं अपने अन्तर्मन का गहरा मार्गदर्शन चाहता हूँ',
      ],
      starterPromptsNe: [
        'मलाई जीवनको अर्थ र मेरो वास्तविक स्वरूप बुझ्नु छ',
        'आज मेरो मनमा धेरै कुराहरू एकसाथ चलिरहेका छन्',
        'म आफ्नो अन्तर्मनको गहिरो मार्गदर्शन चाहन्छु',
      ],
    ),
  ];

  String selectedStreamId = 'all';

  static const List<({String id, String en, String hi, String ne})>
  vedantaStreams = [
    (id: 'all', en: 'All Vedānta', hi: 'सभी वेदान्त', ne: 'सबै वेदान्त'),
    (id: 'upanishads', en: 'Upaniṣads', hi: 'उपनिषद्', ne: 'उपनिषद्'),
    (id: 'gita', en: 'Bhagavad Gītā', hi: 'भगवद्गीता', ne: 'भगवद्गीता'),
    (
      id: 'prakarana',
      en: 'Prakaraṇa Granthas',
      hi: 'प्रकरणग्रन्थ',
      ne: 'प्रकरणग्रन्थ',
    ),
    (id: 'sutras', en: 'Brahma Sūtras', hi: 'ब्रह्मसूत्र', ne: 'ब्रह्मसूत्र'),
  ];

  static const List<
    ({
      String streamId,
      String tagEn,
      String tagHi,
      String tagNe,
      String titleEn,
      String titleHi,
      String titleNe,
      String promptEn,
      String promptHi,
      String promptNe,
    })
  >
  vedantaInquiries = [
    (
      streamId: 'gita',
      tagEn: 'Bhagavad Gītā',
      tagHi: 'भगवद्गीता',
      tagNe: 'भगवद्गीता',
      titleEn: 'How to act without attachment to results? (Niṣkāma Karma)',
      titleHi: 'फल की आसक्ति के बिना कर्म कैसे करें? (निष्काम कर्म)',
      titleNe: 'फलको आसक्ति बिना कर्म कसरी गर्ने? (निष्काम कर्म)',
      promptEn: 'According to Bhagavad Gītā 2.47, how do we perform our duty with full excellence without anxiety over results?',
      promptHi: 'भगवद्गीता २.४७ के अनुसार, परिणाम की चिन्ता किए बिना पूर्ण निष्ठा से स्वधर्म का पालन कैसे करें?',
      promptNe: 'भगवद्गीता २.४७ अनुसार परिणामको चिन्ता नगरी पूर्ण निष्ठाका साथ स्वधर्मको पालन कसरी गर्ने?',
    ),
    (
      streamId: 'upanishads',
      tagEn: 'Kena Upaniṣad',
      tagHi: 'केनोपनिषद्',
      tagNe: 'केनोपनिषद्',
      titleEn: 'Who is the Seer behind the mind and eyes?',
      titleHi: 'मन और नेत्रों के पीछे वास्तविक द्रष्टा कौन है?',
      titleNe: 'मन र आँखापछाडिको वास्तविक द्रष्टा को हो?',
      promptEn: 'Who is the ultimate Seer behind the eyes and Knower behind the mind according to the Kena Upaniṣad?',
      promptHi: 'केनोपनिषद् के अनुसार नेत्रों के पीछे द्रष्टा और मन के पीछे वास्तविक ज्ञाता कौन है?',
      promptNe: 'केनोपनिषद् अनुसार आँखापछाडिको द्रष्टा र मनपछाडिको वास्तविक ज्ञाता को हो?',
    ),
    (
      streamId: 'upanishads',
      tagEn: 'Māṇḍūkya Upaniṣad',
      tagHi: 'माण्डूक्योपनिषद्',
      tagNe: 'माण्डूक्योपनिषद्',
      titleEn: 'What is Turīya beyond waking, dream & deep sleep?',
      titleHi: 'जाग्रत, स्वप्न और सुषुप्ति से परे तुरीय क्या है?',
      titleNe: 'जाग्रत, स्वप्न र सुषुप्तिभन्दा परको तुरीय अवस्था के हो?',
      promptEn: 'How does the Māṇḍūkya Upaniṣad reveal Turīya—pure Consciousness witnessing waking, dream, and deep sleep?',
      promptHi: 'माण्डूक्योपनिषद् जाग्रत, स्वप्न और सुषुप्ति के साक्षी तुरीय (शुद्ध चैतन्य) को कैसे प्रकाशित करता है?',
      promptNe: 'माण्डूक्योपनिषद्ले जाग्रत, स्वप्न र सुषुप्तिको साक्षी तुरीय (शुद्ध चैतन्य) लाई कसरी स्पष्ट पार्छ?',
    ),
    (
      streamId: 'prakarana',
      tagEn: 'Tattvabodha',
      tagHi: 'तत्त्वबोध',
      tagNe: 'तत्त्वबोध',
      titleEn: 'Who am I beyond the five sheaths (Pañcakośa)?',
      titleHi: 'पञ्चकोश से परे "मैं कौन हूँ" (कोऽहम्) का विचार',
      titleNe: 'पञ्चकोशभन्दा पर "म को हुँ" (कोऽहम्) को आत्म-विचार',
      promptEn: 'How does Ādi Śaṅkarācārya’s Tattvabodha guide the seeker through Pañcakośa Viveka to realize the Ātman?',
      promptHi: 'आदि शंकराचार्य कृत तत्त्वबोध पञ्चकोश विवेक द्वारा आत्मा के साक्षात्कार का मार्गदर्शन कैसे करता है?',
      promptNe: 'आदि शंकराचार्यको तत्त्वबोधले पञ्चकोश विवेकद्वारा आत्म-साक्षात्कारको मार्ग कसरी देखाउँछ?',
    ),
    (
      streamId: 'prakarana',
      tagEn: 'Vivekacūḍāmaṇi',
      tagHi: 'विवेकचूडामणि',
      tagNe: 'विवेकचूडामणि',
      titleEn: 'How to discriminate the Eternal from the transient?',
      titleHi: 'नित्य और अनित्य वस्तु का विवेक कैसे जागृत करें?',
      titleNe: 'नित्य र अनित्य वस्तुको विवेक कसरी जागृत गर्ने?',
      promptEn: 'According to Vivekacūḍāmaṇi, what is Nityānitya-vastu-viveka and how is it practiced in daily life?',
      promptHi: 'विवेकचूडामणि के अनुसार नित्यानित्यवस्तुविवेक क्या है और दैनिक जीवन में इसका अभ्यास कैसे करें?',
      promptNe: 'विवेकचूडामणि अनुसार नित्यानित्यवस्तुविवेक के हो र दैनिक जीवनमा यसको अभ्यास कसरी गर्ने?',
    ),
    (
      streamId: 'prakarana',
      tagEn: 'Dṛg-Dṛśya-Viveka',
      tagHi: 'दृग्-दृश्य-विवेक',
      tagNe: 'दृग्-दृश्य-विवेक',
      titleEn: 'How to abide as the Witness (Sākṣī) of thoughts?',
      titleHi: 'विचारों के साक्षी (द्रष्टा) भाव में कैसे स्थित रहें?',
      titleNe: 'विचारहरूको साक्षी (द्रष्टा) भावमा कसरी स्थिर रहने?',
      promptEn: 'How does Dṛg-Dṛśya-Viveka distinguish the changeless Seer (Dṛg) from the changing mind and world (Dṛśya)?',
      promptHi: 'दृग्-दृश्य-विवेक परिवर्तनशील मन और जगत (दृश्य) से अपरिवर्तनशील द्रष्टा (दृग्) को कैसे अलग करता है?',
      promptNe: 'दृग्-दृश्य-विवेकले परिवर्तनशील मन र जगत (दृश्य) बाट अपरिवर्तनशील द्रष्टा (दृग्) लाई कसरी छुट्याउँछ?',
    ),
    (
      streamId: 'sutras',
      tagEn: 'Brahma Sūtras',
      tagHi: 'ब्रह्मसूत्र',
      tagNe: 'ब्रह्मसूत्र',
      titleEn: 'What is Brahmajijñāsā & the fourfold qualification?',
      titleHi: 'अथातो ब्रह्मजिज्ञासा और साधन चतुष्टय क्या हैं?',
      titleNe: 'अथातो ब्रह्मजिज्ञासा र साधन चतुष्टय के हुन्?',
      promptEn: 'What is the meaning of the opening aphorism "Athāto Brahmajijñāsā" in the Brahma Sūtras and what prepares a seeker for it?',
      promptHi: 'ब्रह्मसूत्र के प्रथम सूत्र "अथातो ब्रह्मजिज्ञासा" का क्या अर्थ है और इसके लिए साधन चतुष्टय क्यों आवश्यक है?',
      promptNe: 'ब्रह्मसूत्रको प्रथम सूत्र "अथातो ब्रह्मजिज्ञासा" को अर्थ के हो र यसका लागि साधन चतुष्टय किन आवश्यक छ?',
    ),
  ];

  AppLanguage get effectiveLanguage {
    if (widget.inquiryLanguage != null) return widget.inquiryLanguage!;
    if (widget.verseId != null) return app.readingLanguage;
    return app.uiLanguage;
  }

  String _num(dynamic input) {
    final str = input.toString();
    if (effectiveLanguage == AppLanguage.english) return str;
    return NepaliDateService.toDevanagariDigits(str);
  }

  String _tr(
    BuildContext context, {
    required String en,
    required String hi,
    required String ne,
  }) {
    return switch (effectiveLanguage) {
      AppLanguage.hindi => hi,
      AppLanguage.nepali => ne,
      AppLanguage.english => en,
    };
  }

  @override
  void initState() {
    super.initState();
    final saved =
        (app.navDirection == NavDirection.back &&
            app.acharyaSessionState is AcharyaSessionState)
        ? app.acharyaSessionState as AcharyaSessionState
        : null;

    if (saved != null) {
      currentMode = saved.mode;
      selectedTopicId = saved.selectedTopicId;
      selectedStreamId = saved.selectedStreamId;
      contextVisible = saved.contextVisible;
      _lastSatsangScrollOffset = saved.satsangScrollOffset;
      _lastInnerScrollOffset = saved.innerScrollOffset;
      if (saved.satsangText.isNotEmpty) {
        satsangInput.text = saved.satsangText;
      }
      if (saved.innerStateText.isNotEmpty) {
        innerInput.text = saved.innerStateText;
      }
      if (currentMode == AcharyaMode.innerGuidance) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _ensureInnerStateGreetingSeeded();
        });
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (satsangScroll.hasClients && saved.satsangScrollOffset > 0) {
          satsangScroll.jumpTo(
            saved.satsangScrollOffset.clamp(
              0.0,
              satsangScroll.position.maxScrollExtent,
            ),
          );
        }
        if (innerScroll.hasClients && saved.innerScrollOffset > 0) {
          innerScroll.jumpTo(
            saved.innerScrollOffset.clamp(
              0.0,
              innerScroll.position.maxScrollExtent,
            ),
          );
        }
        _checkScrollPositions();
      });
    } else {
      app.acharyaSessionState = null;
      if (widget.initialQuestion != null) {
        satsangInput.text = widget.initialQuestion!;
      }

      final routeId = widget.verseId ?? widget.app.route.id;
      final isExplicitInner =
          widget.initialMode == 'innerGuidance' ||
          (routeId != null &&
              (routeId.startsWith('inner_state:') ||
                  routeId.startsWith('mood:')));

      if (isExplicitInner) {
        currentMode = AcharyaMode.innerGuidance;
        final raw =
            widget.initialTopicId ??
            widget.app.activeInnerStateTopicId ??
            routeId?.replaceFirst('inner_state:', '').replaceFirst('mood:', '');
        if (raw != null && raw.isNotEmpty && raw != 'default') {
          selectedTopicId = raw;
        }
        _ensureInnerStateGreetingSeeded();
      } else {
        currentMode = AcharyaMode.inquiry;
      }
    }

    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: currentMode == AcharyaMode.innerGuidance ? 1 : 0,
    );
    _tabController.addListener(_onTabChanged);

    satsangInput.addListener(_onTextChanged);
    satsangFocus.addListener(_onTextChanged);
    innerInput.addListener(_onTextChanged);
    innerFocus.addListener(_onTextChanged);
    satsangScroll.addListener(_onSatsangScroll);
    innerScroll.addListener(_onInnerScroll);
    app.speechRecognition.addListener(_onSpeechRecognitionChanged);
  }

  @override
  void didUpdateWidget(covariant AcharyaScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialQuestion != oldWidget.initialQuestion &&
        widget.initialQuestion != null) {
      satsangInput.text = widget.initialQuestion!;
    }
    final newRouteId = widget.verseId ?? widget.app.route.id;
    final oldRouteId = oldWidget.verseId;
    if (newRouteId != oldRouteId ||
        widget.initialMode != oldWidget.initialMode ||
        widget.initialTopicId != oldWidget.initialTopicId) {
      final isExplicitInner =
          widget.initialMode == 'innerGuidance' ||
          (newRouteId != null &&
              (newRouteId.startsWith('inner_state:') ||
                  newRouteId.startsWith('mood:')));
      if (isExplicitInner) {
        currentMode = AcharyaMode.innerGuidance;
        final raw =
            widget.initialTopicId ??
            widget.app.activeInnerStateTopicId ??
            newRouteId
                ?.replaceFirst('inner_state:', '')
                .replaceFirst('mood:', '');
        if (raw != null && raw.isNotEmpty && raw != 'default') {
          selectedTopicId = raw;
        }
        _ensureInnerStateGreetingSeeded();
        if (_tabController.index != 1) {
          _tabController.animateTo(1);
        }
      } else if (newRouteId == null) {
        currentMode = AcharyaMode.inquiry;
        if (_tabController.index != 0) {
          _tabController.animateTo(0);
        }
      }
    }
  }

  void _saveSessionState() {
    if (app.navDirection == NavDirection.modalDown &&
        app.route.destination != Destination.acharya) {
      return;
    }
    if (satsangScroll.hasClients) {
      _lastSatsangScrollOffset = satsangScroll.offset;
    }
    if (innerScroll.hasClients) {
      _lastInnerScrollOffset = innerScroll.offset;
    }
    app.acharyaSessionState = AcharyaSessionState(
      satsangText: satsangInput.text,
      innerStateText: innerInput.text,
      satsangScrollOffset: _lastSatsangScrollOffset,
      innerScrollOffset: _lastInnerScrollOffset,
      mode: currentMode,
      selectedTopicId: selectedTopicId,
      selectedStreamId: selectedStreamId,
      contextVisible: contextVisible,
    );
  }

  void _onTabChanged() {
    final targetMode = _tabController.index == 1
        ? AcharyaMode.innerGuidance
        : AcharyaMode.inquiry;
    if (currentMode != targetMode && mounted) {
      setState(() {
        currentMode = targetMode;
        if (currentMode == AcharyaMode.innerGuidance) {
          _ensureInnerStateGreetingSeeded();
        }
      });
      _saveSessionState();
    }
  }

  void _onSpeechRecognitionChanged() {
    if (mounted) {
      if (_isListening != app.speechRecognition.isListening) {
        setState(() => _isListening = app.speechRecognition.isListening);
      }
    }
  }

  Future<void> _toggleListening() async {
    final target = currentMode == AcharyaMode.innerGuidance
        ? innerInput
        : satsangInput;
    final focus = currentMode == AcharyaMode.innerGuidance
        ? innerFocus
        : satsangFocus;
    await _openVoiceRecordingSheet(target, focus);
  }

  Future<void> _openVoiceRecordingSheet(
    TextEditingController targetController,
    FocusNode targetFocus,
  ) async {
    HapticFeedback.mediumImpact();
    if (app.speechRecognition.isListening) {
      await app.speechRecognition.stopListening();
    }
    targetFocus.unfocus();

    if (!mounted) return;
    final generatedText = await FloatedVoiceRecordingSheet.show(
      context: context,
      app: app,
      initialLanguage: effectiveLanguage,
    );

    if (!mounted) return;
    if (generatedText != null) {
      final spoken = generatedText.trim();
      if (spoken.isNotEmpty) {
        final existing = targetController.text.trimRight();
        final combined = existing.isEmpty ? spoken : '$existing $spoken';
        targetController.value = TextEditingValue(
          text: combined,
          selection: TextSelection.collapsed(offset: combined.length),
        );
        setState(() {});
      }
    }
    targetFocus.requestFocus();
  }

  void _ensureInnerStateGreetingSeeded() {
    if (app.pendingInnerStateInquiry != null && innerInput.text.isEmpty) {
      innerInput.text = app.pendingInnerStateInquiry!;
      app.pendingInnerStateInquiry = null;
    }
    if (app.innerStateConversation.isEmpty ||
        (app.innerStateConversation.length == 1 &&
            app.innerStateConversation.first['isGreeting'] == true &&
            app.innerStateConversation.first['topic'] != selectedTopicId)) {
      app.innerStateConversation.clear();
      final topic = innerStateTopics.firstWhere(
        (t) => t.id == selectedTopicId,
        orElse: () => innerStateTopics.first,
      );
      final timestamp = DateTime.now();
      app.innerStateConversation.add({
        'id': 'inner_greeting_${timestamp.microsecondsSinceEpoch}',
        'isUser': false,
        'text': topic.greeting(effectiveLanguage),
        'topic': topic.id,
        'timestamp': timestamp.toIso8601String(),
        'isGreeting': true,
        'dipaOffered': 0,
        'dipaRemaining': app.diptiBalance,
      });
      _scrollDown(isInner: true);
    }
  }

  void _selectInnerStateTopic(String topicId) {
    if (selectedTopicId == topicId) return;
    HapticFeedback.lightImpact();
    setState(() {
      selectedTopicId = topicId;
      app.activeInnerStateTopicId = topicId;
      final topic = innerStateTopics.firstWhere(
        (t) => t.id == topicId,
        orElse: () => innerStateTopics.first,
      );
      app.activeInnerStateTopicTitle = topic.title(effectiveLanguage);

      if (app.innerStateConversation.length <= 1 &&
          (app.innerStateConversation.isEmpty ||
              app.innerStateConversation.first['isGreeting'] == true)) {
        app.innerStateConversation.clear();
        final timestamp = DateTime.now();
        app.innerStateConversation.add({
          'id': 'inner_greeting_${timestamp.microsecondsSinceEpoch}',
          'isUser': false,
          'text': topic.greeting(effectiveLanguage),
          'topic': topic.id,
          'timestamp': timestamp.toIso8601String(),
          'isGreeting': true,
          'dipaOffered': 0,
          'dipaRemaining': app.diptiBalance,
        });
      } else {
        final timestamp = DateTime.now();
        app.innerStateConversation.add({
          'id': 'inner_greeting_${timestamp.microsecondsSinceEpoch}',
          'isUser': false,
          'text': topic.greeting(effectiveLanguage),
          'topic': topic.id,
          'timestamp': timestamp.toIso8601String(),
          'isGreeting': true,
          'dipaOffered': 0,
          'dipaRemaining': app.diptiBalance,
        });
      }
    });
    _saveSessionState();
    _scrollDown(isInner: true);
  }

  void _onTextChanged() {
    _saveSessionState();
    if (mounted) setState(() {});
  }

  void _scheduleScrollStateUpdate() {
    if (!mounted || _scrollStateUpdateScheduled) return;
    _scrollStateUpdateScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollStateUpdateScheduled = false;
      if (!mounted) return;
      _updateSatsangScrollState();
      _updateInnerScrollState();
    });
  }

  void _updateSatsangScrollState() {
    if (!satsangScroll.hasClients) return;
    final pos = satsangScroll.position;
    final max = pos.maxScrollExtent;
    final current = pos.pixels;
    final hasMore = max > 16 && (max - current) > 20;
    if (_satsangHasMoreBelow != hasMore && mounted) {
      setState(() => _satsangHasMoreBelow = hasMore);
    }
  }

  void _updateInnerScrollState() {
    if (!innerScroll.hasClients) return;
    final pos = innerScroll.position;
    final max = pos.maxScrollExtent;
    final current = pos.pixels;
    final hasMore = max > 16 && (max - current) > 20;
    if (_innerHasMoreBelow != hasMore && mounted) {
      setState(() => _innerHasMoreBelow = hasMore);
    }
  }

  void _onSatsangScroll() {
    if (satsangScroll.hasClients) {
      _lastSatsangScrollOffset = satsangScroll.offset;
      _saveSessionState();
    }
    _scheduleScrollStateUpdate();
  }

  void _onInnerScroll() {
    if (innerScroll.hasClients) {
      _lastInnerScrollOffset = innerScroll.offset;
      _saveSessionState();
    }
    _scheduleScrollStateUpdate();
  }

  void _checkScrollPositions() {
    if (!mounted) return;
    _updateSatsangScrollState();
    _updateInnerScrollState();
  }

  @override
  void dispose() {
    _saveSessionState();
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    satsangInput.removeListener(_onTextChanged);
    satsangFocus.removeListener(_onTextChanged);
    innerInput.removeListener(_onTextChanged);
    innerFocus.removeListener(_onTextChanged);
    app.speechRecognition.removeListener(_onSpeechRecognitionChanged);
    app.speechRecognition.stopListening();
    satsangScroll.removeListener(_onSatsangScroll);
    innerScroll.removeListener(_onInnerScroll);
    satsangInput.dispose();
    satsangFocus.dispose();
    satsangScroll.dispose();
    innerInput.dispose();
    innerFocus.dispose();
    innerScroll.dispose();
    super.dispose();
  }

  void _usePrompt(String prompt, {bool isInner = false}) {
    final targetInput = isInner || currentMode == AcharyaMode.innerGuidance
        ? innerInput
        : satsangInput;
    targetInput
      ..text = prompt
      ..selection = TextSelection.collapsed(offset: prompt.length);
  }

  void _confirmClearChat(BuildContext context, {required bool isInnerState}) {
    showGlassDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isInnerState
              ? _tr(
                  context,
                  en: 'Clear Inner Guidance Chat?',
                  hi: 'मनःस्थिति संवाद साफ करें?',
                  ne: 'मनस्थिति संवाद खाली गर्नुहोस्?',
                )
              : _tr(
                  context,
                  en: 'Clear Scripture Satsang Chat?',
                  hi: 'शास्त्र चर्चा चैट साफ करें?',
                  ne: 'शास्त्र चर्चा च्याट खाली गर्नुहोस्?',
                ),
        ),
        content: Text(
          _tr(
            context,
            en: 'This will reset the active chat so you can begin a new inquiry.',
            hi: 'यह वर्तमान संवाद को साफ कर देगा ताकि आप नया विचार आरम्भ कर सकें।',
            ne: 'यसले हालको च्याट खाली गर्नेछ ताकि तपाईं नयाँ छलफल सुरु गर्न सक्नुहुनेछ।',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              _tr(context, en: 'Cancel', hi: 'रद्द करें', ne: 'रद्द गर्नुहोस्'),
            ),
          ),
          AtmaFilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              if (isInnerState) {
                app.clearInnerStateConversation();
                _ensureInnerStateGreetingSeeded();
              } else {
                app.clearConversation();
              }
            },
            child: Text(
              _tr(context, en: 'Clear', hi: 'साफ करें', ne: 'खाली गर्नुहोस्'),
            ),
          ),
        ],
      ),
    );
  }

  void _showRequireLoginDialog() {
    showGlassDialog<void>(
      context: context,
      builder: (d) => AlertDialog(
        title: Row(
          children: const [
            DipaIcon(size: 22),
            SizedBox(width: 10),
            AtmaText('Sign In Required'),
          ],
        ),
        content: const AtmaText(
          'To converse with Ātmā Acharya and receive the 48 Dipas blessing, please sign in. Your offerings and inquiries are securely preserved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: const AtmaText('Cancel'),
          ),
          AtmaFilledButton(
            onPressed: () {
              Navigator.pop(d);
              Navigator.of(context).push(
                AtmaPageRoute<void>(
                  builder: (ctx) => LoginScreen(app: app, isPushed: true),
                ),
              );
            },
            child: const AtmaText('Sign In / Register'),
          ),
        ],
      ),
    );
  }

  Future<void> _send(Passage? verse) async {
    if (!app.auth.isAuthenticated) {
      _showRequireLoginDialog();
      return;
    }
    final question = satsangInput.text.trim();
    if (question.isEmpty || app.satsangSending) return;
    if (AcharyaService.containsCrisisSignal(question)) {
      await _handleCrisisInput(question, isInner: false, verse: verse);
      return;
    }
    if (!app.aiReady) {
      if (!mounted) return;
      app.satsangFailure = AcharyaFailureKind.other;
      app.satsangChatError = _tr(
        context,
        en: 'Acharya-AI is not configured or ready. Please check AI Settings or Dipa balance.',
        hi: 'आचार्य-AI अभी तैयार नहीं है। कृपया AI सेटिंग्स या दीप शेष जाँचें।',
        ne: 'आचार्य-AI अहिले तयार छैन। कृपया AI सेटिङ वा दीप मौज्दात जाँच गर्नुहोस्।',
      );
      setState(() {});
      return;
    }
    final confirmed = await confirmDipaOffering(
      context: context,
      app: app,
      action: widget.quizFollowUp
          ? DiptiAction.quizFollowUp
          : DiptiAction.acharyaChat,
    );
    if (!confirmed || !mounted) return;
    if (app.connectivity.isOffline) {
      if (!mounted) return;
      app.satsangFailure = AcharyaFailureKind.offline;
      app.satsangChatError = _tr(
        context,
        en: 'Acharya-AI is unavailable offline. Please check your internet connection and try again.',
        hi: 'आचार्य-AI ऑफ़लाइन उपलब्ध नहीं है। कृपया अपना इंटरनेट कनेक्शन जाँचें और पुनः प्रयास करें।',
        ne: 'आचार्य-AI अफलाइन उपलब्ध छैन। कृपया आफ्नो इन्टरनेट जडान जाँच गरी पुनः प्रयास गर्नुहोस्।',
      );
      setState(() {});
      final retry = await showAiRequestFailureDialog(
        context,
        kind: AcharyaFailureKind.offline,
      );
      if (retry && mounted) {
        await app.connectivity.checkConnection();
        if (mounted) await _send(verse);
      }
      return;
    }
    satsangFocus.unfocus();
    FocusScope.of(context).unfocus();
    satsangInput.clear();
    final pending = app.sendInquiry(
      question,
      verse: contextVisible ? verse : null,
      scriptureScope: selectedStreamId,
      responseLanguage: widget.inquiryLanguage ?? effectiveLanguage,
      quizFollowUp: widget.quizFollowUp,
    );
    _scrollDown(isInner: false);
    final success = await pending;
    if (!mounted) return;
    if (!success) {
      if (satsangInput.text.trim().isEmpty) {
        satsangInput.text = question;
      }
      final failure = app.satsangFailure;
      if ((failure == AcharyaFailureKind.offline ||
              failure == AcharyaFailureKind.timeout) &&
          context.mounted) {
        final retry = await showAiRequestFailureDialog(context, kind: failure!);
        if (retry && mounted) await _send(verse);
      }
    }
    if (!mounted) return;
    satsangFocus.unfocus();
    FocusScope.of(context).unfocus();
  }

  void _cancelInquiry({required bool isInner}) {
    HapticFeedback.lightImpact();
    final restored = app.cancelAiInquiry(isInner: isInner);
    final target = isInner ? innerInput : satsangInput;
    if (target.text.trim().isEmpty &&
        restored != null &&
        restored.trim().isNotEmpty) {
      target.text = restored;
      target.selection = TextSelection.fromPosition(
        TextPosition(offset: target.text.length),
      );
    }
    _saveSessionState();
    if (mounted) setState(() {});
  }

  Future<void> _sendInnerState() async {
    if (!app.auth.isAuthenticated) {
      _showRequireLoginDialog();
      return;
    }
    final message = innerInput.text.trim();
    if (message.isEmpty || app.innerSending) return;
    if (AcharyaService.containsCrisisSignal(message)) {
      await _handleCrisisInput(message, isInner: true);
      return;
    }
    if (!app.aiReady) {
      if (!mounted) return;
      app.innerFailure = AcharyaFailureKind.other;
      app.innerChatError = _tr(
        context,
        en: 'Acharya-AI is not configured or ready. Please check AI Settings or Dipa balance.',
        hi: 'आचार्य-AI अभी तैयार नहीं है। कृपया AI सेटिंग्स या दीप शेष जाँचें।',
        ne: 'आचार्य-AI अहिले तयार छैन। कृपया AI सेटिङ वा दीप मौज्दात जाँच गर्नुहोस्।',
      );
      setState(() {});
      return;
    }
    final confirmed = await confirmDipaOffering(
      context: context,
      app: app,
      action: DiptiAction.innerGuidance,
    );
    if (!confirmed || !mounted) return;
    if (app.connectivity.isOffline) {
      if (!mounted) return;
      app.innerFailure = AcharyaFailureKind.offline;
      app.innerChatError = _tr(
        context,
        en: 'Acharya-AI is unavailable offline. Please check your internet connection and try again.',
        hi: 'आचार्य-AI ऑफ़लाइन उपलब्ध नहीं है। कृपया अपना इंटरनेट कनेक्शन जाँचें और पुनः प्रयास करें।',
        ne: 'आचार्य-AI अफलाइन उपलब्ध छैन। कृपया आफ्नो इन्टरनेट जडान जाँच गरी पुनः प्रयास गर्नुहोस्।',
      );
      setState(() {});
      final retry = await showAiRequestFailureDialog(
        context,
        kind: AcharyaFailureKind.offline,
      );
      if (retry && mounted) {
        await app.connectivity.checkConnection();
        if (mounted) await _sendInnerState();
      }
      return;
    }
    innerFocus.unfocus();
    FocusScope.of(context).unfocus();
    innerInput.clear();
    final topic = innerStateTopics.firstWhere(
      (t) => t.id == selectedTopicId,
      orElse: () => innerStateTopics.first,
    );
    final pending = app.sendInnerStateInquiry(
      message,
      topicTitle: topic.title(effectiveLanguage),
    );
    _scrollDown(isInner: true);
    final success = await pending;
    if (!mounted) return;
    if (!success) {
      if (innerInput.text.trim().isEmpty) {
        innerInput.text = message;
      }
      final failure = app.innerFailure;
      if ((failure == AcharyaFailureKind.offline ||
              failure == AcharyaFailureKind.timeout) &&
          context.mounted) {
        final retry = await showAiRequestFailureDialog(context, kind: failure!);
        if (retry && mounted) await _sendInnerState();
      }
    }
    if (!mounted) return;
    innerFocus.unfocus();
    FocusScope.of(context).unfocus();
  }

  Future<void> _handleCrisisInput(
    String text, {
    required bool isInner,
    Passage? verse,
  }) async {
    final now = DateTime.now();
    final timestamp = now.toIso8601String();
    final supportText = AcharyaService.crisisSupportMessage(effectiveLanguage);
    if (isInner) {
      innerFocus.unfocus();
      innerInput.clear();
      app.innerStateConversation.addAll([
        {
          'id': 'inner_user_${now.microsecondsSinceEpoch}',
          'isUser': true,
          'text': text,
          'topic': app.activeInnerStateTopicTitle ?? '',
          'timestamp': timestamp,
        },
        {
          'id': 'inner_crisis_${now.microsecondsSinceEpoch}',
          'isUser': false,
          'isCrisisSupport': true,
          'authored': true,
          'text': supportText,
          'timestamp': timestamp,
          'dipaOffered': 0,
        },
      ]);
    } else {
      satsangFocus.unfocus();
      satsangInput.clear();
      app.conversation.addAll([
        {
          'id': 'satsang_user_${now.microsecondsSinceEpoch}',
          'isUser': true,
          'text': text,
          'timestamp': timestamp,
          if (verse != null) 'verseId': verse.id,
        },
        {
          'id': 'satsang_crisis_${now.microsecondsSinceEpoch}',
          'isUser': false,
          'isCrisisSupport': true,
          'authored': true,
          'text': supportText,
          'timestamp': timestamp,
          'dipaOffered': 0,
        },
      ]);
    }
    app.changed();
    _scrollDown(isInner: isInner);
    if (mounted) {
      await showCrisisSupportDialog(context, effectiveLanguage);
    }
  }

  void _addFaqExchange(Json faq, AppLanguage lang) {
    final questionText = faq.faqQuestionFor(lang);
    final answerText = faq.faqAnswerFor(lang);
    final structured = SatsangStructuredResponse.fromOfflineFaq(
      faq,
      app.catalog,
      lang,
    );
    final structuredJson = structured.toJson();
    final createdAt = DateTime.now();
    final timestamp = createdAt.toIso8601String();

    app.conversation.addAll([
      {
        'id': 'satsang_faq_user_${createdAt.microsecondsSinceEpoch}',
        'isUser': true,
        'text': questionText,
        'timestamp': timestamp,
      },
      {
        'id': 'satsang_faq_acharya_${createdAt.microsecondsSinceEpoch}',
        'isUser': false,
        'text': answerText,
        'structured': structuredJson,
        'timestamp': timestamp,
        'verseId': faq['primaryVerseId'],
        'authored': true,
        'dipaOffered': 0,
        'dipaRemaining': app.diptiBalance,
      },
    ]);

    app.recordChatHistoryExchange({
      'id': 'satsang_faq_${DateTime.now().millisecondsSinceEpoch}',
      'timestamp': timestamp,
      'question': questionText,
      'language': lang.code,
      'mode': 'offline_faq',
      'dipaOffered': 0,
      'dipaRemaining': app.diptiBalance,
      'structuredOutput': structuredJson,
      'referencedVerses': structuredJson['referencedVerses'],
    });

    app.changed();
  }

  void _showDiptiSheet() => showDipaOfferingsSheet(context: context, app: app);

  void _faq() => showGlassBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => _FaqSheet(
      app: app,
      language: effectiveLanguage,
      onSelected: (faq) {
        Navigator.pop(sheetContext);
        final lang = effectiveLanguage;
        _addFaqExchange(faq, lang);
      },
    ),
  );

  Widget _buildScrollToBottomButton({
    required VoidCallback onPressed,
    required bool isDark,
    required bool visible,
  }) {
    return AnimatedSlide(
      offset: visible ? Offset.zero : const Offset(0, 0.35),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      child: AnimatedOpacity(
        opacity: visible ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        child: IgnorePointer(
          ignoring: !visible,
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () {
                HapticFeedback.lightImpact();
                onPressed();
              },
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AtmaColors.primaryCta,
                  boxShadow: [
                    BoxShadow(
                      color: AtmaColors.accent(context)
                          .withValues(alpha: isDark ? 0.42 : 0.32),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: isDark ? 0.35 : 0.14,
                      ),
                      blurRadius: 5,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 26,
                    color: AtmaColors.onAction,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _scrollDown({bool isInner = false, bool animatedWithSpeed = false}) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = (isInner || currentMode == AcharyaMode.innerGuidance)
            ? innerScroll
            : satsangScroll;
        if (target.hasClients) {
          final max = target.position.maxScrollExtent;
          final current = target.position.pixels;
          final distance = (max - current).abs();
          if (distance <= 4) return;
          if (animatedWithSpeed) {
            final durationMs = (distance * 0.42).clamp(240.0, 680.0).round();
            target.animateTo(
              max,
              duration: Duration(milliseconds: durationMs),
              curve: Curves.easeOutCubic,
            );
          } else {
            target.animateTo(
              max,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
            );
          }
        }
      });

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _checkScrollPositions(),
    );
    return ListenableBuilder(
      listenable: Listenable.merge([
        app,
        app.dipti,
        app.auth,
        app.connectivity,
      ]),
      builder: (context, _) {
        if (app.isLimitedAccessMode) {
          return FeatureUnavailableScaffold(
            app: app,
            feature: RestrictedFeature.acharya,
            onBack: app.back,
          );
        }
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final titleColor = isDark
            ? const Color(0xFFFFFFFF)
            : const Color(0xFF000000);
        final subtitleColor = isDark
            ? const Color(0xFFB5ABA2)
            : const Color(0xFF5C554F);
        final cardBg = isDark
            ? const Color(0xFF1E1713)
            : const Color(0xFFFFFFFF);
        final cardBorder = isDark
            ? const Color(0xFF38261D)
            : const Color(0xFFEBE3D8);
        final contextVerse = app.catalog.findPassage(widget.verseId ?? '');

        final filteredInquiries = selectedStreamId == 'all'
            ? vedantaInquiries
            : vedantaInquiries
                  .where((q) => q.streamId == selectedStreamId)
                  .toList();

        return AtmaToastInset(
          extraBottom: 74.0,
          child: Scaffold(
            appBar: AppBar(
              leading: IconButton(
                tooltip: context.tr('Back'),
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: app.back,
              ),
              centerTitle: true,
              title: Text(
                'Acharya-AI',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: titleColor,
                ),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Center(
                    child: DipaBalancePill(
                      app: app,
                      onTap: () =>
                          showDipaOfferingsSheet(context: context, app: app),
                    ),
                  ),
                ),
              ],
            ),
            body: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TabBar(
                    controller: _tabController,
                    indicatorColor: AtmaColors.accent(context),
                    indicatorWeight: 2.4,
                    indicatorSize: TabBarIndicatorSize.label,
                    dividerColor: Colors.transparent,
                    labelColor: AtmaColors.accent(context),
                    unselectedLabelColor: subtitleColor,
                    labelStyle: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                    unselectedLabelStyle: const TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                    ),
                    tabs: [
                      Tab(
                        text: _tr(
                          context,
                          en: 'Scripture Satsang',
                          hi: 'शास्त्र चर्चा',
                          ne: 'शास्त्र चर्चा',
                        ),
                      ),
                      Tab(
                        text: _tr(
                          context,
                          en: 'Inner Guidance',
                          hi: 'मनःस्थिति मार्गदर्शन',
                          ne: 'मनस्थिति मार्गदर्शन',
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: PageStorage(
                    bucket: PageStorageBucket(),
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildSatsangTab(
                          context: context,
                          isDark: isDark,
                          titleColor: titleColor,
                          subtitleColor: subtitleColor,
                          cardBg: cardBg,
                          cardBorder: cardBorder,
                          contextVerse: contextVerse,
                          filteredInquiries: filteredInquiries,
                        ),
                        _buildInnerGuidanceTab(
                          context: context,
                          isDark: isDark,
                          titleColor: titleColor,
                          subtitleColor: subtitleColor,
                          cardBg: cardBg,
                          cardBorder: cardBorder,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSatsangTab({
    required BuildContext context,
    required bool isDark,
    required Color titleColor,
    required Color subtitleColor,
    required Color cardBg,
    required Color cardBorder,
    required Passage? contextVerse,
    required List<dynamic> filteredInquiries,
  }) {
    final hasChat = app.conversation.isNotEmpty;
    final lastMessageIsAcharya =
        hasChat && app.conversation.last['isUser'] != true;
    final isInterrupted =
        app.satsangChatError != null ||
        (hasChat && app.conversation.last['interrupted'] == true);

    return Column(
      children: [
        if (contextVisible && contextVerse != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
            child: InputChip(
              avatar: const Icon(Icons.menu_book_outlined, size: 17),
              label: Text(
                '${app.catalog.scripture(contextVerse.scriptureId).titleFor(effectiveLanguage)} · ${_num(contextVerse.location)}',
              ),
              onPressed: () => app.openPassage(contextVerse.id),
              onDeleted: () {
                setState(() => contextVisible = false);
                _saveSessionState();
              },
            ),
          ),
        Expanded(
          child: Stack(
            children: [
              NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  _scheduleScrollStateUpdate();
                  return false;
                },
                child: ListView(
                  controller: satsangScroll,
                  physics: AtmaScrollPhysics.elastic,
                  scrollCacheExtent: const ScrollCacheExtent.pixels(1600),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
                  children: [
                    if (!hasChat) ...[
                      // 1. Clean Welcome Line
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            const DipaIcon(size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _tr(
                                  context,
                                  en: 'Namaskaram Sadhak!',
                                  hi: 'नमस्कारम् साधक!',
                                  ne: 'नमस्कारम् साधक!',
                                ),
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  color: titleColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Tag(
                              app.aiReady
                                  ? _tr(
                                      context,
                                      en: 'AI ready',
                                      hi: 'AI सक्रिय',
                                      ne: 'AI सक्रिय',
                                    )
                                  : _tr(
                                      context,
                                      en: 'FAQ mode',
                                      hi: 'प्रश्नोत्तर मोड',
                                      ne: 'प्रश्नोत्तर मोड',
                                    ),
                              icon: app.aiReady
                                  ? Icons.auto_awesome_rounded
                                  : Icons.offline_bolt_outlined,
                            ),
                          ],
                        ),
                      ),

                      // Setup notice if AI not configured
                      if (!app.aiReady)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: (isDark ? Colors.white : Colors.black)
                                  .withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.info_outline_rounded,
                                  size: 18,
                                  color: AtmaColors.accent(context),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _tr(
                                      context,
                                      en: 'Set up AI · explore FAQs meanwhile',
                                      hi: 'AI सेट अप करें · तब तक प्रश्नोत्तरी देखें',
                                      ne: 'AI सेट अप गर्नुहोस् · तब सम्म प्रश्नोत्तर हेर्नुहोस्',
                                    ),
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: subtitleColor,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      app.openSettings(section: 'ai'),
                                  child: const AtmaText('Setup'),
                                ),
                              ],
                            ),
                          ),
                        ),

                      // 2. Centered "Start with a question"
                      Padding(
                        padding: const EdgeInsets.only(top: 8, bottom: 8),
                        child: Center(
                          child: Text(
                            _tr(
                              context,
                              en: 'Start with a question',
                              hi: 'एक प्रश्न से प्रारम्भ करें',
                              ne: 'एउटा प्रश्नबाट सुरु गर्नुहोस्',
                            ),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: titleColor,
                            ),
                          ),
                        ),
                      ),

                      // Button below it renamed to "? Explore FAQs"
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Center(
                          child: SizedBox(
                            width: double.infinity,
                            child: AtmaFilledButton.icon(
                              onPressed: app.satsangSending ? null : _faq,
                              icon: const Icon(
                                Icons.help_outline_rounded,
                                size: 16,
                              ),
                              label: Text(
                                _tr(
                                  context,
                                  en: '? Explore FAQs',
                                  hi: '? प्रश्नोत्तरी देखें',
                                  ne: '? प्रश्नोत्तर हेर्नुहोस्',
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Suggested Inquiries from catalog (localized and interactive)
                      for (final faq in app.catalog.faqs.take(3))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _buildFaqCard(
                            faq: faq,
                            context: context,
                            isDark: isDark,
                            titleColor: titleColor,
                            cardBorder: cardBorder,
                            subtitleColor: subtitleColor,
                          ),
                        ),
                      const SizedBox(height: 6),

                      // Two horizontal scrolling rows of suggestion pills
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const ClampingScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                for (
                                  var i = 0;
                                  i < filteredInquiries.length;
                                  i += 2
                                )
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      right: 8,
                                      bottom: 8,
                                    ),
                                    child: _buildSuggestionPill(
                                      q: filteredInquiries[i],
                                      context: context,
                                      isDark: isDark,
                                      titleColor: titleColor,
                                      cardBorder: cardBorder,
                                    ),
                                  ),
                              ],
                            ),
                            Row(
                              children: [
                                for (
                                  var i = 1;
                                  i < filteredInquiries.length;
                                  i += 2
                                )
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      right: 8,
                                      bottom: 4,
                                    ),
                                    child: _buildSuggestionPill(
                                      q: filteredInquiries[i],
                                      context: context,
                                      isDark: isDark,
                                      titleColor: titleColor,
                                      cardBorder: cardBorder,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 3. "Answer through" Stream Filter Section
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          _tr(
                            context,
                            en: 'Answer through',
                            hi: 'के माध्यम से उत्तर',
                            ne: 'मार्फत उत्तर प्राप्त गर्नुहोस्',
                          ),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: subtitleColor,
                          ),
                        ),
                      ),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const ClampingScrollPhysics(),
                        child: Row(
                          children: vedantaStreams.map((stream) {
                            final isSelected = selectedStreamId == stream.id;
                            final label = _tr(
                              context,
                              en: stream.en,
                              hi: stream.hi,
                              ne: stream.ne,
                            );
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(20),
                                onTap: () {
                                  setState(() => selectedStreamId = stream.id);
                                  _saveSessionState();
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AtmaColors.accent(context).withValues(
                                            alpha: isDark ? 0.22 : 0.14,
                                          )
                                        : (isDark ? Colors.white : Colors.black)
                                              .withValues(alpha: 0.05),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        label,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: isSelected
                                              ? FontWeight.w700
                                              : FontWeight.w600,
                                          color: isSelected
                                              ? AtmaColors.accent(context)
                                              : titleColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ] else ...[
                      for (final message in app.conversation)
                        _buildSatsangMessageBubble(
                          context,
                          message,
                          isDark: isDark,
                          titleColor: titleColor,
                          subtitleColor: subtitleColor,
                        ),

                      // 'Tap to continue' button ONLY when interrupted / error
                      if (lastMessageIsAcharya &&
                          !app.satsangSending &&
                          isInterrupted)
                        _buildTapToContinueButton(
                          context,
                          isDark,
                          titleColor,
                          contextVerse,
                        ),

                      // Bottom Clear Chat & FAQ options when conversation is active
                      if (!app.satsangSending)
                        _buildAfterChatBottomOptions(
                          context,
                          isDark: isDark,
                          isInnerState: false,
                        ),
                    ],
                    if (app.satsangSending)
                      _AiThinkingStatusCard(
                        isInnerState: false,
                        lang: effectiveLanguage,
                        retryAttempt: app.satsangRetryAttempt,
                        maxRetries: app.satsangMaxRetries,
                        onCancel: () => _cancelInquiry(isInner: false),
                      ),
                  ],
                ),
              ),
              Positioned(
                right: 16,
                bottom: 10,
                child: _buildScrollToBottomButton(
                  onPressed: () =>
                      _scrollDown(isInner: false, animatedWithSpeed: true),
                  isDark: isDark,
                  visible: _satsangHasMoreBelow,
                ),
              ),
            ],
          ),
        ),
        if (app.satsangChatError != null)
          _buildAiErrorStatusBanner(
            context,
            isDark: isDark,
            message: app.satsangChatError!,
            failureKind: app.satsangFailure,
            onRetry: () => _send(contextVerse),
            onDismiss: () {
              setState(() {
                app.satsangChatError = null;
                app.satsangFailure = null;
              });
            },
          ),
        SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(14, 4, 14, 10),
          child: _buildComposer(
            context,
            controller: satsangInput,
            focusNode: satsangFocus,
            isSending: app.satsangSending,
            isInner: false,
            hintText: _tr(
              context,
              en: 'Your question for Acharya…',
              hi: 'आचार्य से अपना प्रश्न…',
              ne: 'आचार्यलाई तपाईंको प्रश्न…',
            ),
            onSend: () => _send(contextVerse),
            isDark: isDark,
            titleColor: titleColor,
            subtitleColor: subtitleColor,
          ),
        ),
      ],
    );
  }

  Widget _buildInnerGuidanceTab({
    required BuildContext context,
    required bool isDark,
    required Color titleColor,
    required Color subtitleColor,
    required Color cardBg,
    required Color cardBorder,
  }) {
    final conversation = app.innerStateConversation;

    return Column(
      children: [
        _buildInnerStateTopicChips(context, isDark, titleColor),
        const AiDisclaimerCaption(padding: EdgeInsets.fromLTRB(16, 4, 16, 2)),
        Expanded(
          child: Stack(
            children: [
              NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  _scheduleScrollStateUpdate();
                  return false;
                },
                child: ListView(
                  controller: innerScroll,
                  scrollCacheExtent: const ScrollCacheExtent.pixels(1600),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
                  children: [
                    for (final message in conversation)
                      _buildInnerStateMessageBubble(
                        context,
                        message,
                        isDark: isDark,
                        titleColor: titleColor,
                        subtitleColor: subtitleColor,
                      ),

                    if (conversation.length <= 1)
                      _buildInnerStateStarters(context, isDark, titleColor),

                    if (conversation.length > 1 && !app.innerSending)
                      _buildAfterChatBottomOptions(
                        context,
                        isDark: isDark,
                        isInnerState: true,
                      ),

                    if (app.innerSending)
                      _AiThinkingStatusCard(
                        isInnerState: true,
                        lang: effectiveLanguage,
                        retryAttempt: app.innerRetryAttempt,
                        maxRetries: app.innerMaxRetries,
                        onCancel: () => _cancelInquiry(isInner: true),
                      ),
                  ],
                ),
              ),
              Positioned(
                right: 16,
                bottom: 10,
                child: _buildScrollToBottomButton(
                  onPressed: () =>
                      _scrollDown(isInner: true, animatedWithSpeed: true),
                  isDark: isDark,
                  visible: _innerHasMoreBelow,
                ),
              ),
            ],
          ),
        ),
        if (app.innerChatError != null)
          _buildAiErrorStatusBanner(
            context,
            isDark: isDark,
            message: app.innerChatError!,
            failureKind: app.innerFailure,
            onRetry: _sendInnerState,
            onDismiss: () {
              setState(() {
                app.innerChatError = null;
                app.innerFailure = null;
              });
            },
          ),
        SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(14, 4, 14, 10),
          child: _buildComposer(
            context,
            controller: innerInput,
            focusNode: innerFocus,
            isSending: app.innerSending,
            isInner: true,
            hintText: _tr(
              context,
              en: 'Express your inner feeling or question gently...',
              hi: 'अपने मन का भाव अथवा दुविधा यहाँ व्यक्त करें...',
              ne: 'आफ्नो मनको भाव वा दुविधा यहाँ व्यक्त गर्नुहोस्...',
            ),
            onSend: _sendInnerState,
            isDark: isDark,
            titleColor: titleColor,
            subtitleColor: subtitleColor,
          ),
        ),
      ],
    );
  }

  Widget _buildAiErrorStatusBanner(
    BuildContext context, {
    required bool isDark,
    required String message,
    required AcharyaFailureKind? failureKind,
    required VoidCallback onRetry,
    required VoidCallback onDismiss,
  }) {
    final errorColor = Theme.of(context).colorScheme.error;
    final statusTitle = switch (failureKind) {
      AcharyaFailureKind.offline => _tr(
        context,
        en: 'Acharya-AI Unavailable · Offline',
        hi: 'आचार्य-AI अनुपलब्ध · ऑफ़लाइन',
        ne: 'आचार्य-AI अनुपलब्ध · अफलाइन',
      ),
      AcharyaFailureKind.timeout => _tr(
        context,
        en: 'Acharya-AI Response Timed Out',
        hi: 'आचार्य-AI का समय समाप्त हुआ',
        ne: 'आचार्य-AI को समय समाप्त भयो',
      ),
      _ => _tr(
        context,
        en: 'Acharya-AI Unavailable',
        hi: 'आचार्य-AI अभी उपलब्ध नहीं है',
        ne: 'आचार्य-AI अहिले उपलब्ध छैन',
      ),
    };
    final statusIcon = switch (failureKind) {
      AcharyaFailureKind.offline => Icons.wifi_off_rounded,
      AcharyaFailureKind.timeout => Icons.timer_off_outlined,
      _ => Icons.error_outline_rounded,
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      child: Container(
        key: const ValueKey('acharya-error-status-banner'),
        padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
        decoration: BoxDecoration(
          color: errorColor.withValues(alpha: isDark ? 0.16 : 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: errorColor.withValues(alpha: isDark ? 0.40 : 0.28),
            width: 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(statusIcon, size: 18, color: errorColor),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    statusTitle,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: errorColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  AtmaText(
                    message,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.35,
                      color: isDark
                          ? const Color(0xFFFFDAD6)
                          : errorColor.withValues(alpha: 0.92),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                foregroundColor: errorColor,
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
              child: Text(
                _tr(context, en: 'Retry', hi: 'पुनः प्रयास', ne: 'पुनः प्रयास'),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              onPressed: onDismiss,
              icon: Icon(Icons.close_rounded, size: 16, color: errorColor),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
              tooltip: context.tr('Dismiss'),
            ),
          ],
        ),
      ),
    );
  }

  String _precedingUserPrompt(List<Json> messages, Json aiMessage) {
    final idx = messages.indexOf(aiMessage);
    final start = idx >= 0 ? idx - 1 : messages.length - 1;
    for (var i = start; i >= 0; i--) {
      if (messages[i]['isUser'] == true && messages[i]['text'] is String) {
        return (messages[i]['text'] as String).trim();
      }
    }
    return '';
  }

  Widget _buildSatsangMessageBubble(
    BuildContext context,
    Json message, {
    required bool isDark,
    required Color titleColor,
    required Color subtitleColor,
  }) {
    final isUser = message['isUser'] == true;
    final isFaq = message['authored'] == true;
    final msgId = 'msg_${message['timestamp'] ?? message.hashCode}';
    final reportId = (message['id'] ?? msgId).toString();
    final isReported = app.reportedAiResponseIds.contains(reportId);
    final isPlayingThis =
        app.speechService.isPlaying && app.speechService.activeVerseId == msgId;

    return _PersistentMessageBubble(
      key: ValueKey(
        'satsang_msg_${message['id'] ?? message['timestamp'] ?? message.hashCode}',
      ),
      child: Align(
        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 680),
          margin: EdgeInsets.only(
            left: isUser ? 44 : 0,
            right: isUser ? 0 : 28,
            bottom: 14,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            gradient: isUser
                ? LinearGradient(
                    colors: AtmaColors.actionGradient(context),
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: isUser ? null : AtmaColors.acharyaBubbleMass(context),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(20),
              topRight: const Radius.circular(20),
              bottomLeft: Radius.circular(isUser ? 20 : 5),
              bottomRight: Radius.circular(isUser ? 5 : 20),
            ),
            boxShadow: [
              if (isUser)
                BoxShadow(
                  color:
                      (isDark
                              ? const Color(0xFFB94728)
                              : const Color(0xFFC84926))
                          .withValues(alpha: 0.28),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isUser) ...[
                Row(
                  children: [
                    const BrandLogo(size: 20),
                    const SizedBox(width: 8),
                    AtmaText(
                      'Acharya-AI',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16.5,
                        letterSpacing: -0.2,
                        color: isDark ? const Color(0xFFF5F0EB) : Colors.black,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildAcharyaHeaderTag(
                      context,
                      isFaq: isFaq,
                      isDark: isDark,
                    ),
                    const Spacer(),
                    IconButton(
                      icon: Icon(
                        isPlayingThis
                            ? Icons.stop_circle_rounded
                            : Icons.volume_up_outlined,
                        size: 19,
                        color: isPlayingThis
                            ? Theme.of(context).colorScheme.primary
                            : null,
                      ),
                      tooltip: isPlayingThis
                          ? context.tr('Stop')
                          : context.tr('Listen'),
                      style: IconButton.styleFrom(
                        minimumSize: const Size(32, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        app.speakAcharyaResponse(
                          msgId,
                          context.displayText(message['text'] as String),
                        );
                      },
                    ),
                    const SizedBox(width: 2),
                    IconButton(
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      tooltip: context.tr('Copy text'),
                      style: IconButton.styleFrom(
                        minimumSize: const Size(32, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        Clipboard.setData(
                          ClipboardData(text: message['text'] as String),
                        );
                        showMessage(context, context.tr('Copied to clipboard'));
                      },
                    ),
                    const SizedBox(width: 2),
                    IconButton(
                      key: ValueKey('ai-report-satsang-$reportId'),
                      icon: Icon(
                        isReported ? Icons.flag_rounded : Icons.flag_outlined,
                        size: 16,
                        color: isReported
                            ? Theme.of(context).colorScheme.primary
                            : null,
                      ),
                      tooltip: context.tr(
                        isReported ? 'Reported' : 'Report response',
                      ),
                      style: IconButton.styleFrom(
                        minimumSize: const Size(32, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: () => showAiReportSheet(
                        context,
                        app,
                        surface: 'satsang',
                        messageId: reportId,
                        promptExcerpt: _precedingUserPrompt(
                          app.conversation,
                          message,
                        ),
                        responseExcerpt: (message['text'] ?? '').toString(),
                        referenceId: (message['verseId'] ?? '').toString(),
                        language: effectiveLanguage.code,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              if (isUser)
                SelectableText(
                  scrollPhysics: const NeverScrollableScrollPhysics(),
                  context.displayText(message['text'] as String),
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.55,
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                )
              else
                _buildSatsangTeachingView(
                  context,
                  message,
                  isDark: isDark,
                  titleColor: titleColor,
                  subtitleColor: subtitleColor,
                ),
              if (!isUser) ...[
                const SizedBox(height: 12),
                DipaOfferingStatusBadge(
                  app: app,
                  dipaOffered:
                      (message['dipaOffered'] as num?)?.toInt() ??
                      (widget.quizFollowUp
                          ? DiptiAction.quizFollowUp.cost
                          : DiptiAction.acharyaChat.cost),
                  dipaRemaining: (message['dipaRemaining'] as num?)?.toInt(),
                  isOffline: message['authored'] == true,
                  isCustomApiKey: app.aiAccessMode != AiAccessMode.diptiCredits,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Card for localized catalog FAQ item (borderless, transparent, minimal)
  Widget _buildFaqCard({
    required Json faq,
    required BuildContext context,
    required bool isDark,
    required Color titleColor,
    required Color cardBorder,
    required Color subtitleColor,
  }) {
    final lang = effectiveLanguage;
    final questionText = faq.faqQuestionFor(lang);
    final categoryId = faq['category']?.toString();
    final categoryLabel = _FaqSheetState.categoryLabelFor(categoryId, lang);

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: app.aiSending
          ? null
          : () {
              _addFaqExchange(faq, lang);
            },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: (isDark ? Colors.white : Colors.black).withValues(
            alpha: 0.045,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                questionText,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: titleColor,
                  height: 1.35,
                ),
              ),
            ),
            if (categoryLabel.isNotEmpty) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 2.5,
                ),
                decoration: BoxDecoration(
                  color: AtmaColors.accent(context).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  categoryLabel,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AtmaColors.accent(context),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Suggestion pill helper (borderless, transparent, minimal)
  Widget _buildSuggestionPill({
    required ({
      String streamId,
      String tagEn,
      String tagHi,
      String tagNe,
      String titleEn,
      String titleHi,
      String titleNe,
      String promptEn,
      String promptHi,
      String promptNe,
    })
    q,
    required BuildContext context,
    required bool isDark,
    required Color titleColor,
    required Color cardBorder,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () => _usePrompt(
        _tr(context, en: q.promptEn, hi: q.promptHi, ne: q.promptNe),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: (isDark ? Colors.white : Colors.black).withValues(
            alpha: 0.045,
          ),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _tr(context, en: q.titleEn, hi: q.titleHi, ne: q.titleNe),
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: titleColor,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
              decoration: BoxDecoration(
                color: AtmaColors.accent(context).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _tr(context, en: q.tagEn, hi: q.tagHi, ne: q.tagNe),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AtmaColors.accent(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInnerStateTopicChips(
    BuildContext context,
    bool isDark,
    Color titleColor,
  ) {
    final gender = app.effectiveGender;
    final lang = effectiveLanguage;

    return Container(
      height: 98,
      margin: const EdgeInsets.only(top: 4, bottom: 4),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: (isDark ? Colors.white : Colors.black).withValues(
              alpha: 0.05,
            ),
            width: 1,
          ),
        ),
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        itemCount: innerStateTopics.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final topic = innerStateTopics[index];
          final isSelected = selectedTopicId == topic.id;
          final innerStateItem = kInnerStates
              .where((s) => s.id == topic.id)
              .firstOrNull;
          final color =
              innerStateItem?.accentFor(isDark) ??
              Theme.of(context).colorScheme.primary;
          final asset = innerStateItem?.assetForGender(gender);
          final displayTitle = topic.title(lang);

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _selectInnerStateTopic(topic.id),
            child: SizedBox(
              width: 82,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutBack,
                    width: isSelected ? 54 : 46,
                    height: isSelected ? 54 : 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected
                            ? color
                            : color.withValues(alpha: isDark ? 0.40 : 0.28),
                        width: isSelected ? 2.5 : 1.5,
                      ),
                      boxShadow: [
                        if (isSelected)
                          BoxShadow(
                            color: color.withValues(
                              alpha: isDark ? 0.55 : 0.40,
                            ),
                            blurRadius: 10,
                            spreadRadius: 2,
                          )
                        else
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: isDark ? 0.25 : 0.07,
                            ),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                      ],
                    ),
                    child: ClipOval(
                      child: asset != null
                          ? CloudAssetManager.instance.buildImage(
                              assetPath: asset,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                color: color.withValues(alpha: 0.2),
                                child: Icon(topic.icon, color: color, size: 22),
                              ),
                            )
                          : Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    color.withValues(alpha: 0.28),
                                    color.withValues(alpha: 0.12),
                                  ],
                                ),
                              ),
                              child: Icon(topic.icon, color: color, size: 22),
                            ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    displayTitle,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w600,
                      color: isSelected
                          ? color
                          : titleColor.withValues(alpha: 0.75),
                    ),
                  ),
                  const SizedBox(height: 2),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: isSelected ? 22 : 0,
                    height: 2.2,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildInnerStateStarters(
    BuildContext context,
    bool isDark,
    Color titleColor,
  ) {
    final topic = innerStateTopics.firstWhere(
      (t) => t.id == selectedTopicId,
      orElse: () => innerStateTopics.first,
    );
    final starters = topic.starters(effectiveLanguage);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              _tr(
                context,
                en: 'Reflective prompts to begin:',
                hi: 'संवाद के लिए विचार बिंदु:',
                ne: 'संवादका लागि विचार विन्दु:',
              ),
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? const Color(0xFFC4B8AD)
                    : const Color(0xFF6B6560),
              ),
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final prompt in starters)
                InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () {
                    _usePrompt(prompt, isInner: true);
                    _sendInnerState();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: (isDark ? Colors.white : Colors.black).withValues(
                        alpha: 0.045,
                      ),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 14,
                          color: AtmaColors.accent(context),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            prompt,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: titleColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInnerStateMessageBubble(
    BuildContext context,
    Json message, {
    required bool isDark,
    required Color titleColor,
    required Color subtitleColor,
  }) {
    final isUser = message['isUser'] == true;
    final isGreeting = message['isGreeting'] == true;
    final reportId =
        (message['id'] ?? 'inner_${message['timestamp'] ?? message.hashCode}')
            .toString();
    final isReported = app.reportedAiResponseIds.contains(reportId);

    return _PersistentMessageBubble(
      key: ValueKey(
        'inner_msg_${message['id'] ?? message['timestamp'] ?? message.hashCode}',
      ),
      child: Align(
        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 680),
          margin: EdgeInsets.only(
            left: isUser ? 44 : 0,
            right: isUser ? 0 : 28,
            bottom: 14,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            gradient: isUser
                ? LinearGradient(
                    colors: AtmaColors.actionGradient(context),
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: isUser ? null : AtmaColors.acharyaBubbleMass(context),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(20),
              topRight: const Radius.circular(20),
              bottomLeft: Radius.circular(isUser ? 20 : 5),
              bottomRight: Radius.circular(isUser ? 5 : 20),
            ),
            boxShadow: [
              if (isUser)
                BoxShadow(
                  color:
                      (isDark
                              ? const Color(0xFFB94728)
                              : const Color(0xFFC84926))
                          .withValues(alpha: 0.28),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isUser) ...[
                Row(
                  children: [
                    const BrandLogo(size: 20),
                    const SizedBox(width: 8),
                    AtmaText(
                      'Acharya-AI',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16.5,
                        letterSpacing: -0.2,
                        color: isDark ? const Color(0xFFF5F0EB) : Colors.black,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildAcharyaHeaderTag(
                      context,
                      isFaq:
                          message['authored'] == true ||
                          message['isGreeting'] == true,
                      isDark: isDark,
                    ),
                    const Spacer(),

                    IconButton(
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      tooltip: context.tr('Copy text'),
                      style: IconButton.styleFrom(
                        minimumSize: const Size(32, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        Clipboard.setData(
                          ClipboardData(text: message['text'] as String),
                        );
                        showMessage(context, context.tr('Copied to clipboard'));
                      },
                    ),
                    if (!isGreeting) ...[
                      const SizedBox(width: 2),
                      IconButton(
                        key: ValueKey('ai-report-inner-$reportId'),
                        icon: Icon(
                          isReported ? Icons.flag_rounded : Icons.flag_outlined,
                          size: 16,
                          color: isReported
                              ? Theme.of(context).colorScheme.primary
                              : null,
                        ),
                        tooltip: context.tr(
                          isReported ? 'Reported' : 'Report response',
                        ),
                        style: IconButton.styleFrom(
                          minimumSize: const Size(32, 32),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          padding: EdgeInsets.zero,
                        ),
                        onPressed: () => showAiReportSheet(
                          context,
                          app,
                          surface: 'inner_guidance',
                          messageId: reportId,
                          promptExcerpt: _precedingUserPrompt(
                            app.innerStateConversation,
                            message,
                          ),
                          responseExcerpt: (message['text'] ?? '').toString(),
                          referenceId: (message['topic'] ?? '').toString(),
                          language: effectiveLanguage.code,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
              ],
              SelectableText(
                scrollPhysics: const NeverScrollableScrollPhysics(),
                message['text'] as String,
                style: TextStyle(
                  fontSize: 16,
                  height: 1.55,
                  color: isUser ? Colors.white : titleColor,
                  fontWeight: isUser ? FontWeight.w500 : FontWeight.w400,
                ),
              ),
              if (!isUser && message['isGreeting'] != true) ...[
                const SizedBox(height: 12),
                DipaOfferingStatusBadge(
                  app: app,
                  dipaOffered:
                      (message['dipaOffered'] as num?)?.toInt() ??
                      DiptiAction.innerGuidance.cost,
                  dipaRemaining: (message['dipaRemaining'] as num?)?.toInt(),
                  isOffline: message['authored'] == true,
                  isCustomApiKey: app.aiAccessMode != AiAccessMode.diptiCredits,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Modern, minimal, floating Chat Box matching Image 1 & 2
  Widget _buildComposer(
    BuildContext context, {
    required TextEditingController controller,
    required FocusNode focusNode,
    required bool isSending,
    required bool isInner,
    required String hintText,
    required VoidCallback onSend,
    required bool isDark,
    required Color titleColor,
    required Color subtitleColor,
  }) {
    final hasText = controller.text.trim().isNotEmpty;
    final isListeningThis =
        _isListening &&
        ((isInner && currentMode == AcharyaMode.innerGuidance) ||
            (!isInner && currentMode == AcharyaMode.inquiry));

    return Container(
      key: ValueKey(
        isInner ? 'inner-rounded-composer' : 'acharya-rounded-composer',
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1713) : Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: focusNode.hasFocus
              ? AtmaColors.accent(context)
              : (isDark ? const Color(0xFF38261D) : const Color(0xFFE8DDD4)),
          width: focusNode.hasFocus ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isListeningThis) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.error
                      .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.error
                        .withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.record_voice_over_rounded,
                      size: 16,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _tr(
                          context,
                          en: 'Listening to your voice... Speak clearly',
                          hi: 'आपकी वाणी सुन रहे हैं... स्पष्ट बोलें',
                          ne: 'तपाईंको वाणी सुन्दै छ... स्पष्ट बोल्नुहोस्',
                        ),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: _toggleListening,
                      child: Text(
                        _tr(context, en: 'Done', hi: 'समाप्त', ne: 'सम्पन्न'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    key: ValueKey(
                      isInner ? 'inner-chat-input' : 'satsang-chat-input',
                    ),
                    focusNode: focusNode,
                    controller: controller,
                    minLines: 2,
                    maxLines: 2,
                    keyboardType: TextInputType.multiline,
                    cursorColor: AtmaColors.accent(context),
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.4,
                      color: titleColor,
                    ),
                    textInputAction: TextInputAction.newline,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.transparent,
                      hintText: hintText,
                      hintStyle: TextStyle(
                        color: subtitleColor.withValues(alpha: 0.75),
                        fontSize: 15,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 4),
                    ),
                  ),
                ),
                if (hasText && !isSending)
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    tooltip: context.tr('Clear'),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 26,
                      minHeight: 26,
                    ),
                    onPressed: () {
                      controller.clear();
                      setState(() {});
                    },
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const ClampingScrollPhysics(),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildDipaChip(
                          context,
                          isDark,
                          titleColor,
                          isInner: isInner,
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  key: ValueKey(
                    isInner ? 'inner-mic-button' : 'acharya-mic-button',
                  ),
                  icon: Icon(
                    isListeningThis
                        ? Icons.mic_rounded
                        : Icons.mic_none_rounded,
                    size: 22,
                  ),
                  tooltip: isListeningThis
                      ? (_tr(
                          context,
                          en: 'Listening… Tap to view recording options',
                          hi: 'सुन रहे हैं… रिकॉर्डिंग विकल्प देखें',
                          ne: 'सुन्दै छ… रेकर्डिङ विकल्प हेर्नुहोस्',
                        ))
                      : (_tr(
                          context,
                          en: 'Voice typing: Speak to Acharya-AI',
                          hi: 'आवाज इनपुट: आचार्य-AI से बोलें',
                          ne: 'ध्वनि इनपुट: आचार्य-AI सँग बोल्नुहोस्',
                        )),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  color: isListeningThis
                      ? AtmaColors.accent(context)
                      : subtitleColor,
                  onPressed: () =>
                      _openVoiceRecordingSheet(controller, focusNode),
                ),
                const SizedBox(width: 6),
                _buildComposerSendButton(
                  hasText: hasText,
                  isSending: isSending,
                  isCrisisInput:
                      hasText &&
                      AcharyaService.containsCrisisSignal(controller.text),
                  onSend: onSend,
                  onStop: () => _cancelInquiry(isInner: isInner),
                  key: ValueKey(
                    isInner
                        ? (isSending
                              ? 'inner-stop-button'
                              : 'inner-send-button')
                        : (isSending
                              ? 'acharya-stop-button'
                              : 'acharya-send-button'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComposerSendButton({
    required bool hasText,
    required bool isSending,
    bool isCrisisInput = false,
    required VoidCallback onSend,
    VoidCallback? onStop,
    Key? key,
  }) {
    if (isSending) {
      return AtmaFilledIconButton(
        key: key ?? const ValueKey('acharya-stop-button'),
        tooltip: _tr(
          context,
          en: 'Stop response',
          hi: 'उत्तर रोकें',
          ne: 'उत्तर रोक्नुहोस्',
        ),
        onPressed: onStop,
        size: 40,
        icon: const Icon(Icons.stop_rounded, size: 22, color: Colors.white),
      );
    }
    return AtmaFilledIconButton(
      key: key ?? const ValueKey('acharya-send-button'),
      tooltip: context.tr('Send inquiry'),
      onPressed: ((!app.aiReady && !isCrisisInput) || !hasText) ? null : onSend,
      size: 40,
      icon: const Icon(Icons.send_rounded, size: 20),
    );
  }

  /// Compact, refined answer tag: ?FAQ for offline FAQ and AI sparkle for AI guidance
  Widget _buildAcharyaHeaderTag(
    BuildContext context, {
    required bool isFaq,
    required bool isDark,
  }) {
    final primary = Theme.of(context).colorScheme.primary;

    if (isFaq) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
        decoration: BoxDecoration(
          color: AtmaColors.accent(context).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.help_outline_rounded,
              size: 11,
              color: AtmaColors.accent(context),
            ),
            const SizedBox(width: 3.5),
            Text(
              _tr(context, en: '?FAQ', hi: '?प्रश्नोत्तर', ne: '?प्रश्नोत्तर'),
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: AtmaColors.accent(context),
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      );
    } else {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
        decoration: BoxDecoration(
          color: primary.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_awesome_rounded, size: 11.5, color: primary),
            const SizedBox(width: 3.5),
            Text(
              'AI',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: primary,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildTapToContinueButton(
    BuildContext context,
    bool isDark,
    Color titleColor,
    Passage? contextVerse,
  ) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, top: 4, bottom: 12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            if (!app.auth.isAuthenticated) {
              _showRequireLoginDialog();
              return;
            }
            final continuePrompt = _tr(
              context,
              en: 'Please continue the contemplation on this teaching.',
              hi: 'कृपया इस उपदेश पर चिन्तन आगे बढ़ाएँ।',
              ne: 'कृपया यस उपदेशमा चिन्तन अगाडि बढाउनुहोस्।',
            );
            _usePrompt(continuePrompt);
            _send(contextVerse);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: (isDark ? Colors.white : Colors.black).withValues(
                alpha: 0.05,
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    _tr(
                      context,
                      en: 'Tap to continue',
                      hi: 'चिन्तन आगे बढ़ाएँ',
                      ne: 'चिन्तन अगाडि बढाउनुहोस्',
                    ),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: titleColor,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.refresh_rounded,
                  size: 16,
                  color: Color(0xFF7D726A),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAfterChatBottomOptions(
    BuildContext context, {
    required bool isDark,
    required bool isInnerState,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TextButton.icon(
            onPressed: (isInnerState ? app.innerSending : app.satsangSending)
                ? null
                : () => _confirmClearChat(context, isInnerState: isInnerState),
            icon: const Icon(Icons.delete_outline_rounded, size: 15),
            label: Text(
              _tr(
                context,
                en: 'Clear Chat',
                hi: 'चैट साफ करें',
                ne: 'च्याट खाली गर्नुहोस्',
              ),
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: TextButton.styleFrom(
              foregroundColor: isDark
                  ? const Color(0xFFD4A88C)
                  : const Color(0xFF8B5E3C),
              backgroundColor: (isDark ? Colors.white : Colors.black)
                  .withValues(alpha: 0.045),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
          if (!isInnerState) ...[
            const SizedBox(width: 12),
            TextButton.icon(
              onPressed: app.satsangSending ? null : _faq,
              icon: const Icon(Icons.help_outline_rounded, size: 16),
              label: Text(
                _tr(
                  context,
                  en: '? Explore FAQs',
                  hi: '? प्रश्नोत्तरी देखें',
                  ne: '? प्रश्नोत्तर हेर्नुहोस्',
                ),
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: TextButton.styleFrom(
                foregroundColor: AtmaColors.accent(context),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _openReferencedVerse(SatsangReferencedVerse ref) {
    if (ref.verseId.isNotEmpty &&
        app.catalog.findPassage(ref.verseId) != null) {
      app.openPassage(ref.verseId);
      return;
    }
    if (ref.scriptureId.isNotEmpty) {
      final verses = app.catalog.versesFor(ref.scriptureId);
      if (verses.isNotEmpty) {
        final targetLoc = '${ref.chapter}.${ref.verse}';
        final matched = verses.where(
          (v) =>
              v.location == targetLoc || v.location.endsWith('.${ref.verse}'),
        );
        if (matched.isNotEmpty) {
          app.openPassage(matched.first.id);
          return;
        }
        app.openPassage(verses.first.id);
        return;
      }
    }
    if (ref.reference.isNotEmpty) {
      for (final p in app.catalog.passages) {
        if (p.reference.toLowerCase() == ref.reference.toLowerCase()) {
          app.openPassage(p.id);
          return;
        }
      }
    }
    app.openPassage(app.currentId);
  }

  Widget _buildSatsangTeachingView(
    BuildContext context,
    Json message, {
    required bool isDark,
    required Color titleColor,
    required Color subtitleColor,
  }) {
    final rawStructured = message['structured'];
    SatsangStructuredResponse? structured;
    if (rawStructured is Map) {
      structured = SatsangStructuredResponse.fromJson(
        Map<String, dynamic>.from(rawStructured),
      );
      if (structured.satsangOpening.isEmpty &&
          structured.referencedVerses.isEmpty &&
          structured.discourse.trimLeft().startsWith('{')) {
        structured = SatsangStructuredResponse.parse(
          structured.discourse,
          app.catalog,
          effectiveLanguage.code,
          contextVerse: message['verseId'] is String
              ? app.catalog.findPassage(message['verseId'] as String)
              : null,
        );
      }
    } else if (message['text'] is String) {
      structured = SatsangStructuredResponse.parse(
        message['text'] as String,
        app.catalog,
        effectiveLanguage.code,
        contextVerse: message['verseId'] is String
            ? app.catalog.findPassage(message['verseId'] as String)
            : null,
      );
    }

    if (structured == null) {
      return CleanCommentaryView(
        text: context.displayText(message['text'] as String? ?? ''),
        fontSize: 16.0,
        lineHeight: 1.56,
      );
    }

    final accentColor = AtmaColors.headingContrast(context);
    final opening = structured.satsangOpening.trim();
    final discourse = structured.discourse.trim().isNotEmpty
        ? structured.discourse.trim()
        : (message['text'] as String? ?? '');
    final drishtanta = structured.drishtanta.trim();
    final sadhana = structured.sadhanaPointer.trim();
    final verses = structured.referencedVerses;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Satsang Opening Sutra Invocation
        if (opening.isNotEmpty) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            decoration: BoxDecoration(
              color: (isDark ? Colors.white : Colors.black).withValues(
                alpha: 0.04,
              ),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ॐ',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SelectableText(
                    scrollPhysics: const NeverScrollableScrollPhysics(),
                    context.displayText(opening),
                    style: TextStyle(
                      fontSize: 15.5,
                      height: 1.52,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w600,
                      color: titleColor.withValues(alpha: 0.94),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],

        // 2. Main Acharya Discourse
        CleanCommentaryView(
          text: context.displayText(discourse),
          fontSize: 16.0,
          lineHeight: 1.58,
        ),

        // 3. Drishtanta (Classical Vedantic Analogy)
        if (drishtanta.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: (isDark ? Colors.white : Colors.black).withValues(
                alpha: 0.04,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.wb_sunny_outlined, size: 14, color: accentColor),
                    const SizedBox(width: 6),
                    Text(
                      _tr(
                        context,
                        en: 'Dṛṣṭānta · Classical Analogy',
                        hi: 'दृष्टान्त · वेदान्त उपमा',
                        ne: 'दृष्टान्त · वेदान्त उपमा',
                      ),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.2,
                        color: accentColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                SelectableText(
                  scrollPhysics: const NeverScrollableScrollPhysics(),
                  context.displayText(drishtanta),
                  style: TextStyle(
                    fontSize: 15.0,
                    height: 1.52,
                    color: titleColor.withValues(alpha: 0.92),
                  ),
                ),
              ],
            ),
          ),
        ],

        // 4. Referenced Scripture Verses (2 to 4 Pramana Shlokas)
        if (verses.isNotEmpty) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.auto_stories_outlined, size: 14, color: accentColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _tr(
                    context,
                    en: 'Pramāṇa Ślokas · Referenced Verses (${verses.length})',
                    hi: 'प्रमाण श्लोक · सन्दर्भित शास्त्र (${verses.length})',
                    ne: 'प्रमाण श्लोक · सन्दर्भित शास्त्र (${verses.length})',
                  ),
                  style: TextStyle(
                    fontSize: 13.0,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                    color: accentColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < verses.length; i++) ...[
            _buildReferencedVerseCard(
              context,
              verses[i],
              index: i + 1,
              isDark: isDark,
              titleColor: titleColor,
              subtitleColor: subtitleColor,
              accentColor: accentColor,
            ),
            if (i < verses.length - 1) const SizedBox(height: 8),
          ],
        ],

        // 5. Sadhana / Nididhyasana Pointer
        if (sadhana.isNotEmpty) ...[
          const SizedBox(height: 11),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(
              color: (isDark ? Colors.white : Colors.black).withValues(
                alpha: 0.04,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.self_improvement_rounded,
                  size: 16,
                  color: accentColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _tr(
                          context,
                          en: 'Nididhyāsana · Contemplative Pointer',
                          hi: 'निदिध्यासन · साधना सूत्र',
                          ne: 'निदिध्यासन · साधना सूत्र',
                        ),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: accentColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      SelectableText(
                        scrollPhysics: const NeverScrollableScrollPhysics(),
                        context.displayText(sadhana),
                        style: TextStyle(
                          fontSize: 14.5,
                          height: 1.5,
                          color: titleColor.withValues(alpha: 0.94),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildReferencedVerseCard(
    BuildContext context,
    SatsangReferencedVerse refVerse, {
    required int index,
    required bool isDark,
    required Color titleColor,
    required Color subtitleColor,
    required Color accentColor,
  }) {
    final passage = app.catalog.findPassage(refVerse.verseId);
    final sc = passage != null
        ? app.catalog.scriptures
              .where((s) => s.id == passage.scriptureId)
              .firstOrNull
        : null;

    final String displayReference;
    if (sc != null && passage != null) {
      displayReference = effectiveLanguage != AppLanguage.english
          ? '${sc.titleFor(effectiveLanguage)} ${_num(passage.location)}'
          : (passage.reference.isNotEmpty
                ? passage.reference
                : '${sc.title} ${passage.location}');
    } else if (effectiveLanguage != AppLanguage.english) {
      final stripped = refVerse.reference
          .replaceAll(RegExp(r'\s*\([A-Za-z\s,\-–—]+\)'), '')
          .trim();
      displayReference = stripped.isNotEmpty ? stripped : refVerse.reference;
    } else {
      displayReference = refVerse.reference.isNotEmpty
          ? refVerse.reference
          : '${refVerse.scriptureName} ${refVerse.chapter}.${refVerse.verse}';
    }

    final sanskritSource =
        (passage != null && passage.original.trim().isNotEmpty)
        ? passage.original
        : refVerse.sanskrit;
    final firstLineSanskrit = sanskritSource
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .take(2)
        .join('\n');

    final catalogMeaning =
        passage?.meaningFor(effectiveLanguage.code).trim() ?? '';
    final displayMeaning = catalogMeaning.isNotEmpty
        ? catalogMeaning
        : refVerse.meaning.trim();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF381F15), Color(0xFF26130B)]
              : const [Color(0xFFFFF1E5), Color(0xFFF9D8C2)],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      displayReference,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.2,
                        fontWeight: FontWeight.w800,
                        color: accentColor,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => _openReferencedVerse(refVerse),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4.5,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFF37735), Color(0xFFD93E1A)],
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.menu_book_rounded,
                        size: 13,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _tr(context, en: 'Shloka', hi: 'श्लोक', ne: 'श्लोक'),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 12,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (firstLineSanskrit.isNotEmpty) ...[
            const SizedBox(height: 7),
            SelectableText(
              scrollPhysics: const NeverScrollableScrollPhysics(),
              firstLineSanskrit,
              style: TextStyle(
                fontFamily: app.sanskritFont,
                fontSize: 14.8,
                height: 1.48,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? const Color(0xFFF5D0A9)
                    : const Color(0xFF6B2D14),
              ),
            ),
          ],
          if (displayMeaning.isNotEmpty) ...[
            const SizedBox(height: 6),
            SelectableText(
              scrollPhysics: const NeverScrollableScrollPhysics(),
              context.displayText(displayMeaning),
              style: TextStyle(
                fontSize: 14.2,
                height: 1.48,
                color: titleColor.withValues(alpha: 0.92),
              ),
            ),
          ],
          if (refVerse.relevance.trim().isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              '• ${context.displayText(refVerse.relevance.trim())}',
              style: TextStyle(
                fontSize: 12.8,
                height: 1.44,
                fontStyle: FontStyle.italic,
                color: subtitleColor,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Concise Dipa cost label on the chat message box.
  Widget _buildDipaChip(
    BuildContext context,
    bool isDark,
    Color titleColor, {
    bool isInner = false,
  }) {
    final action = isInner
        ? DiptiAction.innerGuidance
        : (widget.quizFollowUp
              ? DiptiAction.quizFollowUp
              : DiptiAction.acharyaChat);
    final cost = action.cost;
    final costStr = _num(cost);
    final dipaLabel = _tr(context, en: 'Dipa', hi: 'दीप', ne: 'दीप');
    final tooltipMsg = _tr(
      context,
      en: 'Offers $cost Dipas per inquiry · Tap to manage Dipa Offerings',
      hi: 'प्रति प्रश्न $costStr दीप समर्पित होता है · दीप प्रबंध के लिए टैप करें',
      ne: 'प्रति प्रश्न $costStr दीप समर्पित हुन्छ · दीप व्यवस्थापनका लागि ट्याप गर्नुहोस्',
    );
    return Tooltip(
      message: tooltipMsg,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _showDiptiSheet,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: (isDark ? Colors.white : Colors.black).withValues(
              alpha: 0.05,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const DipaIcon(size: 13),
              const SizedBox(width: 4),
              Text(
                '$costStr $dipaLabel',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: titleColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FaqSheet extends StatefulWidget {
  const _FaqSheet({required this.app, required this.onSelected, this.language});

  final AppController app;
  final ValueChanged<Json> onSelected;
  final AppLanguage? language;

  @override
  State<_FaqSheet> createState() => _FaqSheetState();
}

class _FaqSheetState extends State<_FaqSheet> {
  String query = '', category = 'All';

  static Map<String, String> localizedCategories(AppLanguage lang) {
    return switch (lang) {
      AppLanguage.hindi => {
        'All': 'सभी प्रश्न',
        'LIFE_AND_MIND': 'जीवन और मन',
        'CORE_METAPHYSICS': 'वेदान्त एवं माया',
        'ACHARYAS_AND_GURUS': 'आचार्य एवं ऋषि',
        'SCIENCE_AND_LOGIC': 'विज्ञान और तर्क',
        'KARMA_AND_FREE_WILL': 'कर्म और प्रारब्ध',
        'SADHANA_AND_MOKSHA': 'साधना और मोक्ष',
      },
      AppLanguage.nepali => {
        'All': 'सबै प्रश्नहरू',
        'LIFE_AND_MIND': 'जीवन र मन',
        'CORE_METAPHYSICS': 'वेदान्त र माया',
        'ACHARYAS_AND_GURUS': 'आचार्य र ऋषिहरू',
        'SCIENCE_AND_LOGIC': 'विज्ञान र तर्क',
        'KARMA_AND_FREE_WILL': 'कर्म र प्रारब्ध',
        'SADHANA_AND_MOKSHA': 'साधना र मोक्ष',
      },
      AppLanguage.english => {
        'All': 'All questions',
        'LIFE_AND_MIND': 'Life & Mind',
        'CORE_METAPHYSICS': 'Core Metaphysics',
        'ACHARYAS_AND_GURUS': 'Acharyas & Sages',
        'SCIENCE_AND_LOGIC': 'Science & Logic',
        'KARMA_AND_FREE_WILL': 'Karma & Destiny',
        'SADHANA_AND_MOKSHA': 'Meditation & Moksha',
      },
    };
  }

  static String categoryLabelFor(String? id, AppLanguage lang) {
    if (id == null || id.isEmpty) return '';
    final map = localizedCategories(lang);
    return map[id] ?? id.replaceAll('_', ' ');
  }

  @override
  Widget build(BuildContext context) {
    final lang =
        widget.language ?? widget.app.faqLanguageFor(context.appLanguage);
    final categories = localizedCategories(lang);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = AtmaColors.accent(context);
    final titleColor = isDark
        ? const Color(0xFFF5EBE1)
        : const Color(0xFF231710);
    final subtitleColor = isDark
        ? const Color(0xFF9E8A78)
        : const Color(0xFF756254);
    final cardBg = isDark ? const Color(0xFF1B1410) : const Color(0xFFF9F5F0);
    final cardBorder = isDark
        ? const Color(0xFF38291F)
        : const Color(0xFFE9DFD5);

    final results = widget.app.catalog.faqs
        .where(
          (f) =>
              (category == 'All' || f['category'] == category) &&
              '${f['questionEnglish']} ${f['questionHindi']} ${f['questionNepali']} ${f['quickAnswerEnglish']} ${f['quickAnswerHindi']} ${f['quickAnswerNepali']} ${f['keyTags']}'
                  .toLowerCase()
                  .contains(query.toLowerCase()),
        )
        .toList();

    return FractionallySizedBox(
      heightFactor: .9,
      child: SafeArea(
        child: Column(
          children: [
            // Top drag handle indicator
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(top: 8, bottom: 6),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.22)
                      : Colors.black.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 12, 0),
              child: Row(
                children: [
                  Expanded(
                    child: AtmaText(
                      switch (lang) {
                        AppLanguage.hindi => 'जिज्ञासा एवं प्रश्न',
                        AppLanguage.nepali => 'जिज्ञासा र प्रश्नहरू',
                        AppLanguage.english => 'Questions for inquiry',
                      },
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: switch (lang) {
                      AppLanguage.hindi => 'प्रश्नोत्तरी बन्द करें',
                      AppLanguage.nepali => 'प्रश्नोत्तर बन्द गर्नुहोस्',
                      AppLanguage.english => 'Close FAQs',
                    },
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 10),
              child: TextField(
                onChanged: (v) => setState(() => query = v),
                decoration: InputDecoration(
                  hintText: switch (lang) {
                    AppLanguage.hindi => 'प्रश्न खोजें…',
                    AppLanguage.nepali => 'प्रश्नहरू खोज्नुहोस्…',
                    AppLanguage.english => 'Search questions…',
                  },
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  isDense: true,
                ),
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                children: [
                  for (final c in categories.entries)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: AtmaText(
                          c.value,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: category == c.key
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                        selected: category == c.key,
                        onSelected: (_) => setState(() => category = c.key),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: results.isEmpty
                  ? Center(
                      child: Text(switch (lang) {
                        AppLanguage.hindi => 'कोई प्रश्न नहीं मिला',
                        AppLanguage.nepali => 'कुनै प्रश्न भेटिएन',
                        AppLanguage.english => 'No questions found',
                      }, style: TextStyle(color: subtitleColor, fontSize: 14)),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
                      scrollCacheExtent: const ScrollCacheExtent.pixels(1000),
                      itemCount: results.length,
                      itemBuilder: (context, index) {
                        final faq = results[index];
                        final question = faq.faqQuestionFor(lang);
                        final scripture =
                            (faq['scriptureReference'] as String?)?.trim() ??
                            '';
                        final categoryId = faq['category']?.toString() ?? '';
                        final categoryLabel =
                            categories[categoryId] ??
                            categoryId.replaceAll('_', ' ');

                        final passageId = faq['primaryVerseId'] as String?;
                        final passage = passageId != null
                            ? widget.app.catalog.findPassage(passageId)
                            : null;
                        final sc = passage != null
                            ? widget.app.catalog.scriptures
                                  .where((s) => s.id == passage.scriptureId)
                                  .firstOrNull
                            : null;
                        final String displayScripture;
                        if (sc != null && passage != null) {
                          final loc = lang == AppLanguage.english
                              ? passage.location
                              : NepaliDateService.toDevanagariDigits(
                                  passage.location,
                                );
                          displayScripture = '${sc.titleFor(lang)} $loc';
                        } else if (lang != AppLanguage.english &&
                            scripture.isNotEmpty) {
                          displayScripture = scripture
                              .replaceAll(
                                RegExp(r'\s*\([A-Za-z\s,\-–—]+\)'),
                                '',
                              )
                              .trim();
                        } else {
                          displayScripture = scripture;
                        }

                        return Padding(
                          key: ValueKey('faq_${faq['id'] ?? index}'),
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () => widget.onSelected(faq),
                              child: Ink(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: cardBg,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: cardBorder,
                                    width: 1,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (categoryLabel.isNotEmpty) ...[
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2.5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: accent.withValues(
                                                alpha: isDark ? 0.16 : 0.10,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              categoryLabel,
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: accent,
                                                letterSpacing: 0.2,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                    ],
                                    // Question text explicitly preserved without UI localization stripping
                                    Text(
                                      question,
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w600,
                                        color: titleColor,
                                        height: 1.45,
                                      ),
                                    ),
                                    if (displayScripture.isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.auto_stories_outlined,
                                            size: 13,
                                            color: accent.withValues(
                                              alpha: 0.85,
                                            ),
                                          ),
                                          const SizedBox(width: 5),
                                          Expanded(
                                            child: Text(
                                              displayScripture,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                                color: accent,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          Icon(
                                            Icons.chevron_right_rounded,
                                            size: 18,
                                            color: subtitleColor.withValues(
                                              alpha: 0.6,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PersistentMessageBubble extends StatefulWidget {
  const _PersistentMessageBubble({super.key, required this.child});
  final Widget child;

  @override
  State<_PersistentMessageBubble> createState() =>
      _PersistentMessageBubbleState();
}

class _PersistentMessageBubbleState extends State<_PersistentMessageBubble>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return RepaintBoundary(child: widget.child);
  }
}

class _AiThinkingStatusCard extends StatelessWidget {
  const _AiThinkingStatusCard({
    required this.isInnerState,
    required this.lang,
    this.retryAttempt = 0,
    this.maxRetries = 3,
    this.onCancel,
  });

  final bool isInnerState;
  final AppLanguage lang;
  final int retryAttempt;
  final int maxRetries;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: AcharyaContemplationCard(
        mode: isInnerState
            ? AcharyaContemplationMode.innerGuidance
            : AcharyaContemplationMode.satsang,
        language: lang,
        retryAttempt: retryAttempt,
        maxRetries: maxRetries,
        onCancel: onCancel,
        margin: const EdgeInsets.only(left: 4, right: 16, top: 4, bottom: 12),
      ),
    );
  }
}
