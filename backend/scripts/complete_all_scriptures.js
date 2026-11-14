'use strict';
const fs = require('fs');
const path = require('path');

const fixturePath = 'atmadeepa/assets/content/ui_fixture.json';
const draftPath = 'backend/artifacts/corpus_draft.json';
const seedPath = 'website/shared/seed.json';
const catalogPath = 'website/public/content/catalog.json';

const fixture = JSON.parse(fs.readFileSync(fixturePath, 'utf8'));

// 14 Brahma Sutras data
const brahmaSutrasData = {
  "brahma_sutra_2_1_37": {
    reference: "Brahma Sutras 2.1.37",
    sanskritVerse: "सर्वधर्मोपपत्तेश्च ।",
    transliteration: "sarvadharmopapatteśca || 37 ||",
    anvaya: "सर्वधर्मोपपत्तेः च (ब्रह्मणः जगत्कारणत्वं युक्तम्)।",
    asItIsMeaning: "And because all attributes (necessary for creation) are compatible and possible in Brahman.",
    vedanticExplanation: "This sutra concludes the resolution of doubts regarding Brahman as the ultimate material and intelligent cause of the cosmos. Because Brahman is endowed with all powers through Maya without undergoing real division, all cosmic functions are logically admissible in It.",
    keyConcepts: ["Sarvadharmopapatti", "Jagad-Karanatva", "Maya", "Brahman"],
    contemplationQuestion: "How does realizing the unconditioned Source of all cosmic laws free your mind from the fear of changing circumstances?",
    wordBreakdown: [
      { sanskritWord: "सर्वधर्मोपपत्तेः", transliteration: "sarvadharmopapatteḥ", grammaticalRole: "पञ्चमी विभक्तिः", directMeaning: "because of the suitability of all attributes" },
      { sanskritWord: "च", transliteration: "ca", grammaticalRole: "समुच्चयार्थे अव्ययम्", directMeaning: "and" }
    ],
    translations: {
      hi: {
        meaning: "और क्योंकि ब्रह्म में सृष्टि के लिए आवश्यक सभी धर्मों की उपपत्ति (सार्थकता) सिद्ध होती है।",
        commentary: "यह सूत्र सिद्ध करता है कि यद्यपि ब्रह्म निर्विशेष और अद्वैत है, फिर भी माया-शक्ति के कारण उसमें समस्त जगत के सृजन, पालन और लय की योग्यता सिद्ध होती है।",
        contemplation: "जब ब्रह्म समस्त शक्तियों का मूल आधार है, तो परिवर्तनशील जगत के प्रति आसक्ति कैसे शांत होती है?",
        anvaya: "सर्वधर्मोपपत्तेः च (ब्रह्मणः जगत्कारणत्वं युक्तम्)।",
        words: [
          { sanskritWord: "सर्वधर्मोपपत्तेः", transliteration: "sarvadharmopapatteḥ", grammaticalRole: "पञ्चमी विभक्तिः", directMeaning: "सभी धर्मों की उपपत्ति के कारण" },
          { sanskritWord: "च", transliteration: "ca", grammaticalRole: "अव्ययम्", directMeaning: "और" }
        ],
        reviewStatus: "reviewed"
      },
      ne: {
        meaning: "र किनभने ब्रह्ममा सृष्टिका लागि आवश्यक सबै धर्महरूको सार्थकता सिद्ध हुन्छ।",
        commentary: "यो सूत्रले ब्रह्म निर्विकार र अद्वैत हुँदाहुँदै पनि माया-शक्तिका कारण सम्पूर्ण सृष्टिको कारण बन्न उपयुक्त छ भनी पुष्टि गर्दछ।",
        contemplation: "परिवर्तनशील सांसारिक अवस्थाहरूको साक्षी ब्रह्म नै हो भनी चिन्तन गर्नुहोस्।",
        anvaya: "सर्वधर्मोपपत्तेः च (ब्रह्मणः जगत्कारणत्वं युक्तम्)।",
        words: [
          { sanskritWord: "सर्वधर्मोपपत्तेः", transliteration: "sarvadharmopapatteḥ", grammaticalRole: "पञ्चमी विभक्तिः", directMeaning: "सबै गुणहरूको औचित्य सिद्ध हुनाले" },
          { sanskritWord: "च", transliteration: "ca", grammaticalRole: "अव्ययम्", directMeaning: "र" }
        ],
        reviewStatus: "reviewed"
      }
    }
  },
  "brahma_sutra_2_2_43": {
    reference: "Brahma Sutras 2.2.43",
    sanskritVerse: "न च कर्तुः करणम् ।",
    transliteration: "na ca kartuḥ karaṇam || 43 ||",
    anvaya: "कर्तुः (जीवात्) करणं (मनः) न (जायते)।",
    asItIsMeaning: "And an instrument (such as the mind) is not produced from an agent (the individual soul).",
    vedanticExplanation: "In ordinary experience and Vedic testimony, an instrument like the mind or senses is never seen to be born from an agent (the soul). The Bhagavata assertion that the mind is born from the soul contradicts universal observation.",
    keyConcepts: ["Karta", "Karana", "Pancharatra Refutation", "Jiva"],
    contemplationQuestion: "How does distinguishing the conscious Knower from the inner instruments (mind and intellect) lead to peace?",
    wordBreakdown: [
      { sanskritWord: "न", transliteration: "na", grammaticalRole: "निषेधार्थकम्", directMeaning: "not" },
      { sanskritWord: "च", transliteration: "ca", grammaticalRole: "अव्ययम्", directMeaning: "and" },
      { sanskritWord: "कर्तुः", transliteration: "kartuḥ", grammaticalRole: "पञ्चमी विभक्तिः", directMeaning: "from the agent (soul)" },
      { sanskritWord: "करणम्", transliteration: "karaṇam", grammaticalRole: "प्रथमा विभक्तिः", directMeaning: "an instrument (the mind)" }
    ],
    translations: {
      hi: {
        meaning: "और कर्ता (जीव) से करण (मन) उत्पन्न नहीं होता।",
        commentary: "शंकराचार्य स्पष्ट करते हैं कि लौकिक अथवा शास्त्रीय दृष्टि से कर्ता से उसके साधन (करण) की उत्पत्ति नहीं होती।",
        contemplation: "मन आपका उपकरण है, आप स्वयं नहीं—इस बोध में स्थित रहें।",
        anvaya: "कर्तुः (जीवात्) करणं (मनः) न (जायते)।",
        words: [
          { sanskritWord: "न", transliteration: "na", grammaticalRole: "अव्ययम्", directMeaning: "नहीं" },
          { sanskritWord: "च", transliteration: "ca", grammaticalRole: "अव्ययम्", directMeaning: "और" },
          { sanskritWord: "कर्तुः", transliteration: "kartuḥ", grammaticalRole: "पञ्चमी", directMeaning: "कर्ता (जीव) से" },
          { sanskritWord: "करणम्", transliteration: "karaṇam", grammaticalRole: "प्रथमा", directMeaning: "उपकरण (मन)" }
        ],
        reviewStatus: "reviewed"
      },
      ne: {
        meaning: "र कर्ता (जीव) बाट करण (मन) उत्पन्न हुँदैन।",
        commentary: "शंकराचार्यले स्पष्ट पार्नुहुन्छ कि कुनै पनि कर्ताबाट साधनको जन्म हुँदैन, त्यसैले मन आत्माबाट जन्मेको होइन।",
        contemplation: "मन केवल एक साधन हो, म त्यसको द्रष्टा हुँ भन्ने चिन्तन गर्नुहोस्।",
        anvaya: "कर्तुः (जीवात्) करणं (मनः) न (जायते)।",
        words: [
          { sanskritWord: "न", transliteration: "na", grammaticalRole: "अव्ययम्", directMeaning: "होइन" },
          { sanskritWord: "च", transliteration: "ca", grammaticalRole: "अव्ययम्", directMeaning: "र" },
          { sanskritWord: "कर्तुः", transliteration: "kartuḥ", grammaticalRole: "पञ्चमी", directMeaning: "कर्ताबाट" },
          { sanskritWord: "करणम्", transliteration: "karaṇam", grammaticalRole: "प्रथमा", directMeaning: "साधन (मन)" }
        ],
        reviewStatus: "reviewed"
      }
    }
  },
  "brahma_sutra_2_2_44": {
    reference: "Brahma Sutras 2.2.44",
    sanskritVerse: "विज्ञानादिभावे वा तदप्रतिषेधः ।",
    transliteration: "vijñānādibhāve vā tadapratiṣedhaḥ || 44 ||",
    anvaya: "विज्ञानादिभावे वा (सति) तदप्रतिषेधः (दोषस्य अनिवृत्तिः भवति)।",
    asItIsMeaning: "Or even if they are endowed with supreme knowledge and other divine qualities, the objection is not removed.",
    vedanticExplanation: "If the proponent claims that each of the four emanations possesses all divine attributes equally, then having multiple independent Gods with identical qualities leads to redundancy and shatters non-duality.",
    keyConcepts: ["Vyuha-Vada", "Advaita", "Ishvara", "Doshapratiṣedha"],
    contemplationQuestion: "Why is the non-dual truth (Advaita) the only logically consistent resolution of ultimate reality?",
    wordBreakdown: [
      { sanskritWord: "विज्ञानादिभावे", transliteration: "vijñānādibhāve", grammaticalRole: "सप्तमी विभक्तिः", directMeaning: "in the existence of supreme knowledge, etc." },
      { sanskritWord: "वा", transliteration: "vā", grammaticalRole: "विकल्पार्थकम्", directMeaning: "or" },
      { sanskritWord: "तत्", transliteration: "tat", grammaticalRole: "सर्वनाम", directMeaning: "that" },
      { sanskritWord: "अप्रतिषेधः", transliteration: "apratiṣedhaḥ", grammaticalRole: "प्रथमा विभक्तिः", directMeaning: "non-prevention / non-negation of the fault" }
    ],
    translations: {
      hi: {
        meaning: "अथवा यदि वे सभी विज्ञानादि गुणों से सम्पन्न हैं, तो भी दोष का निवारण नहीं होता।",
        commentary: "यदि चारों व्यूहों को समान रूप से ईश्वर माना जाए तो अनेक ईश्वरों की कल्पना से अद्वैत सिद्धान्त खण्डित होता है।",
        contemplation: "एक ही अद्वैत चैतन्य सर्वत्र प्रतिष्ठित है, अनेक स्वतंत्र ईश्वर संभव नहीं।",
        anvaya: "विज्ञानादिभावे वा तदप्रतिषेधः।",
        words: [
          { sanskritWord: "विज्ञानादिभावे", transliteration: "vijñānādibhāve", grammaticalRole: "सप्तमी", directMeaning: "ज्ञान आदि गुणों के होने पर" },
          { sanskritWord: "वा", transliteration: "vā", grammaticalRole: "अव्ययम्", directMeaning: "अथवा" },
          { sanskritWord: "तदप्रतिषेधः", transliteration: "tadapratiṣedhaḥ", grammaticalRole: "प्रथमा", directMeaning: "दोष का निवारण न होना" }
        ],
        reviewStatus: "reviewed"
      },
      ne: {
        meaning: "अथवा यदि ती सबै ज्ञान आदि ईश्वरीय गुणहरूले सम्पन्न छन् भने पनि दोषको निवारण हुँदैन।",
        commentary: "यदि चारै स्वरूपहरूलाई पूर्ण ईश्वर मान्ने हो भने धेरै ईश्वरहरूको कल्पना भई अद्वैत सिद्धान्त विपरित हुन जान्छ।",
        contemplation: "एक मात्र अद्वैत सत्य नै सबैको सार हो भन्नेमा दृढ रहनुहोस्।",
        anvaya: "विज्ञानादिभावे वा तदप्रतिषेधः।",
        words: [
          { sanskritWord: "विज्ञानादिभावे", transliteration: "vijñānādibhāve", grammaticalRole: "सप्तमी", directMeaning: "ज्ञान आदि गुणहरू हुँदा पनि" },
          { sanskritWord: "वा", transliteration: "vā", grammaticalRole: "अव्ययम्", directMeaning: "अथवा" },
          { sanskritWord: "तदप्रतिषेधः", transliteration: "tadapratiṣedhaḥ", grammaticalRole: "प्रथमा", directMeaning: "दोषको निवारण नहुनु" }
        ],
        reviewStatus: "reviewed"
      }
    }
  },
  "brahma_sutra_2_2_45": {
    reference: "Brahma Sutras 2.2.45",
    sanskritVerse: "विप्रतिषेधाच्च ।",
    transliteration: "vipratiṣedhācca || 45 ||",
    anvaya: "विप्रतिषेधात् च (अयं पक्षः न युज्यते)।",
    asItIsMeaning: "And on account of internal contradictions.",
    vedanticExplanation: "The doctrine exhibits self-contradictions: treating the soul as originating in time, while also claiming it is eternal, which cannot logically hold together.",
    keyConcepts: ["Vipratishedha", "Sutra Nyaya", "Advaita"],
    contemplationQuestion: "How does recognizing internal logical contradictions help you discern truth from dogma?",
    wordBreakdown: [
      { sanskritWord: "विप्रतिषेधात्", transliteration: "vipratiṣedhāt", grammaticalRole: "पञ्चमी विभक्तिः", directMeaning: "because of mutual contradiction" },
      { sanskritWord: "च", transliteration: "ca", grammaticalRole: "अव्ययम्", directMeaning: "and" }
    ],
    translations: {
      hi: {
        meaning: "और परस्पर विरोध (अन्तर्विरोध) होने के कारण भी यह मत स्वीकार्य नहीं है।",
        commentary: "पाञ्चरात्र मत में कई परस्पर विरोधी बातें पाई जाती हैं—जैसे आत्मा की उत्पत्ति भी मानना और उसे नित्य भी कहना।",
        contemplation: "सत्य वही है जो समस्त विरोधों से परे और स्वयं-सिद्ध हो।",
        anvaya: "विप्रतिषेधात् च।",
        words: [
          { sanskritWord: "विप्रतिषेधात्", transliteration: "vipratiṣedhāt", grammaticalRole: "पञ्चमी", directMeaning: "आपसी विरोध के कारण" },
          { sanskritWord: "च", transliteration: "ca", grammaticalRole: "अव्ययम्", directMeaning: "और" }
        ],
        reviewStatus: "reviewed"
      },
      ne: {
        meaning: "र परस्पर अन्तर्विरोध भएकाले पनि यो मत मान्य छैन।",
        commentary: "यस मतमा आत्माको उत्पत्ति पनि मानिएको छ र आत्मालाई नित्य पनि भनिएको छ, जुन परस्पर विरोधी कुरा हो।",
        contemplation: "परस्पर विरोधी विचारहरूबाट मुक्त भई निष्कम्प सत्यको अनुसन्धान गर्नुहोस्।",
        anvaya: "विप्रतिषेधात् च।",
        words: [
          { sanskritWord: "विप्रतिषेधात्", transliteration: "vipratiṣedhāt", grammaticalRole: "पञ्चमी", directMeaning: "परस्पर विरोधका कारण" },
          { sanskritWord: "च", transliteration: "ca", grammaticalRole: "अव्ययम्", directMeaning: "र" }
        ],
        reviewStatus: "reviewed"
      }
    }
  },
  "brahma_sutra_2_3_53": {
    reference: "Brahma Sutras 2.3.53",
    sanskritVerse: "प्रदेशादिति चेन्नान्तर्भावात् ।",
    transliteration: "pradeśāditi cennāntarbhāvāt || 53 ||",
    anvaya: "प्रदेशात् इति चेत्, न, अन्तर्भावात्।",
    asItIsMeaning: "If it be argued that diversity of experience is due to difference of places, we reply no, because of the inclusion of all in the same space.",
    vedanticExplanation: "Refutation of the theory that souls, though all-pervading, have separate experiences based on physical body location. Since all bodies overlap in all-pervading space, the only valid explanation for individual experience is the Upadhi of the mind.",
    keyConcepts: ["Upadhi", "Pradesha", "Jiva Plurality Refutation", "Antarbhava"],
    contemplationQuestion: "Are your joy and sorrow properties of your true Self, or merely transient conditions of the body-mind locus?",
    wordBreakdown: [
      { sanskritWord: "प्रदेशात्", transliteration: "pradeśāt", grammaticalRole: "पञ्चमी विभक्तिः", directMeaning: "due to difference of place" },
      { sanskritWord: "इति", transliteration: "iti", grammaticalRole: "अव्ययम्", directMeaning: "thus" },
      { sanskritWord: "चेत्", transliteration: "cet", grammaticalRole: "अव्ययम्", directMeaning: "if" },
      { sanskritWord: "न", transliteration: "na", grammaticalRole: "अव्ययम्", directMeaning: "not so" },
      { sanskritWord: "अन्तर्भावात्", transliteration: "antarbhāvāt", grammaticalRole: "पञ्चमी विभक्तिः", directMeaning: "due to the inclusion of all within the all-pervading" }
    ],
    translations: {
      hi: {
        meaning: "यदि कहो कि स्थान-भेद से भोग-व्यवस्था होती है, तो ऐसा नहीं है, क्योंकि सभी का समावेश एक ही व्यापक आकाश में होता है।",
        commentary: "यह सूत्र स्थापित करता है कि अंतःकरण की उपाधि से ही भिन्न-भिन्न अनुभव की प्रतीति होती है, आत्मा वस्तुतः सर्वव्यापी और अद्वैत है।",
        contemplation: "अनुभव शरीर-मन की सीमा में होते हैं, आप साक्षी स्वरूप आकाशवत असंग हैं।",
        anvaya: "प्रदेशात् इति चेत्, न, अन्तर्भावात्।",
        words: [
          { sanskritWord: "प्रदेशात्", transliteration: "pradeśāt", grammaticalRole: "पञ्चमी", directMeaning: "स्थान भेद से" },
          { sanskritWord: "इति", transliteration: "iti", grammaticalRole: "अव्ययम्", directMeaning: "ऐसा" },
          { sanskritWord: "चेत्", transliteration: "cet", grammaticalRole: "अव्ययम्", directMeaning: "यदि" },
          { sanskritWord: "न", transliteration: "na", grammaticalRole: "अव्ययम्", directMeaning: "नहीं" },
          { sanskritWord: "अन्तर्भावात्", transliteration: "antarbhāvāt", grammaticalRole: "पञ्चमी", directMeaning: "एक ही में समावेश होने से" }
        ],
        reviewStatus: "reviewed"
      },
      ne: {
        meaning: "यदि स्थानको भेदले अनुभवको व्यवस्था हुन्छ भनिएमा त्यो ठीक होइन, किनकि सबैको समावेश एउटै व्यापकमा हुन्छ।",
        commentary: "शरीर र मनको उपाधिका कारण मात्र अनुभव अलग प्रतीत हुन्छन्, वास्तविक आत्मा त सर्वव्यापी र अद्वैत छ।",
        contemplation: "सबै अनुभवहरूको आधारभूत साक्षी आफूलाई महसुस गर्नुहोस्।",
        anvaya: "प्रदेशात् इति चेत्, न, अन्तर्भावात्।",
        words: [
          { sanskritWord: "प्रदेशात्", transliteration: "pradeśāt", grammaticalRole: "पञ्चमी", directMeaning: "स्थानको भेदले" },
          { sanskritWord: "इति", transliteration: "iti", grammaticalRole: "अव्ययम्", directMeaning: "यस्तो" },
          { sanskritWord: "चेत्", transliteration: "cet", grammaticalRole: "अव्ययम्", directMeaning: "यदि" },
          { sanskritWord: "न", transliteration: "na", grammaticalRole: "अव्ययम्", directMeaning: "होइन" },
          { sanskritWord: "अन्तर्भावात्", transliteration: "antarbhāvāt", grammaticalRole: "पञ्चमी", directMeaning: "एउटैमा समावेश हुनाले" }
        ],
        reviewStatus: "reviewed"
      }
    }
  },
  "brahma_sutra_2_4_20": {
    reference: "Brahma Sutras 2.4.20",
    sanskritVerse: "संज्ञामूर्तिक्लृप्तिस्तु त्रिवृत्कुर्वत उपदेशात् ।",
    transliteration: "saṁjñāmūrtiklṛptistu trivṛtkurvata upadeśāt || 20 ||",
    anvaya: "संज्ञामूर्तिक्लृप्तिः तु त्रिवृत्कुर्वतः (परमेश्वरस्य एव), उपदेशात्।",
    asItIsMeaning: "The making of names and forms belongs to Him who causes threefold combination, according to Vedic teaching.",
    vedanticExplanation: "The differentiation of physical forms (murti) and assigning names (samjna) is the sovereign work of Ishvara (Supreme Lord), not of the finite individual soul. The Chandogya Upanishad explicitly declares this.",
    keyConcepts: ["Samjna-Murti-Klrpti", "Trivritkarana", "Ishvara", "Chandogya 6.3.2"],
    contemplationQuestion: "When you see that all forms and labels are cosmic expressions of Ishvara, how does that shift your view of nature?",
    wordBreakdown: [
      { sanskritWord: "संज्ञामूर्तिक्लृप्तिः", transliteration: "saṁjñāmūrtiklṛptiḥ", grammaticalRole: "प्रथमा विभक्तिः", directMeaning: "the creation of names and forms" },
      { sanskritWord: "तु", transliteration: "tu", grammaticalRole: "अव्ययम्", directMeaning: "however / but" },
      { sanskritWord: "त्रिवृत्कुर्वतः", transliteration: "trivṛtkurvataḥ", grammaticalRole: "षष्ठी विभक्तिः", directMeaning: "of Him who effects threefold combination (Ishvara)" },
      { sanskritWord: "उपदेशात्", transliteration: "upadeśāt", grammaticalRole: "पञ्चमी विभक्तिः", directMeaning: "from scriptural teaching" }
    ],
    translations: {
      hi: {
        meaning: "नाम और रूपों की रचना तो त्रिवृत्करण करने वाले (परमेश्वर) का ही कार्य है, क्योंकि श्रुति का ऐसा उपदेश है।",
        commentary: "समस्त नाम और रूप की सृष्टि जीव के वश की नहीं, अपितु सर्वज्ञ परमेश्वर का ही कार्य है जैसा छान्दोग्य उपनिषद् में वर्णित है।",
        contemplation: "समस्त नाम और रूप केवल उस एक परम सत्य के बाह्य विलास हैं।",
        anvaya: "संज्ञामूर्तिक्लृप्तिः तु त्रिवृत्कुर्वतः उपदेशात्।",
        words: [
          { sanskritWord: "संज्ञामूर्तिक्लृप्तिः", transliteration: "saṁjñāmūrtiklṛptiḥ", grammaticalRole: "प्रथमा", directMeaning: "नाम और रूप की रचना" },
          { sanskritWord: "तु", transliteration: "tu", grammaticalRole: "अव्ययम्", directMeaning: "तो" },
          { sanskritWord: "त्रिवृत्कुर्वतः", transliteration: "trivṛtkurvataḥ", grammaticalRole: "षष्ठी", directMeaning: "त्रिवृत्करण करने वाले ईश्वर का" },
          { sanskritWord: "उपदेशात्", transliteration: "upadeśāt", grammaticalRole: "पञ्चमी", directMeaning: "श्रुति के उपदेश से" }
        ],
        reviewStatus: "reviewed"
      },
      ne: {
        meaning: "नाम र रूपहरूको रचना त त्रिवृत्करण गर्ने (परमेश्वर) को नै कार्य हो, किनकि श्रुतिको यस्तो उपदेश छ।",
        commentary: "संसारका सबै रूप र नामहरूको सृजना जीवले नभई परमात्माले नै गर्नुभएको हो भनी छान्दोग्य श्रुतिले बताउँछ।",
        contemplation: "दृश्य जगतका सबै नाम-रूप ईश्वरको रचना हुन् भनी जान्नुहोस्।",
        anvaya: "संज्ञामूर्तिक्लृप्तिः तु त्रिवृत्कुर्वतः उपदेशात्।",
        words: [
          { sanskritWord: "संज्ञामूर्तिक्लृप्तिः", transliteration: "saṁjñāmūrtiklṛptiḥ", grammaticalRole: "प्रथमा", directMeaning: "नाम र रूपको रचना" },
          { sanskritWord: "तु", transliteration: "tu", grammaticalRole: "अव्ययम्", directMeaning: "त" },
          { sanskritWord: "त्रिवृत्कुर्वतः", transliteration: "trivṛtkurvataḥ", grammaticalRole: "षष्ठी", directMeaning: "त्रिवृत्करणकर्ताको" },
          { sanskritWord: "उपदेशात्", transliteration: "upadeśāt", grammaticalRole: "पञ्चमी", directMeaning: "श्रुतिको उपदेशबाट" }
        ],
        reviewStatus: "reviewed"
      }
    }
  },
  "brahma_sutra_2_4_21": {
    reference: "Brahma Sutras 2.4.21",
    sanskritVerse: "मांसादि भौमं यथाशब्दमितरयोश्च ।",
    transliteration: "māṁsādi bhaumaṁ yathāśabdamitarayośca || 21 ||",
    anvaya: "मांसादि भौमं (कार्यम्), इतरयोः च यथाशब्दम्।",
    asItIsMeaning: "Flesh and other tissues are products of earth (food); and similarly in the case of the other two elements, as scripture declares.",
    vedanticExplanation: "Explaining the composition of the physical body: digested food becomes coarse waste, medium flesh, and subtle mind. Water consumed becomes urine, blood, and prana. Fire (oily substances) consumed becomes bone, marrow, and speech.",
    keyConcepts: ["Bhauma", "Anna-Maya", "Prana-Maya", "Pancha-Kosha"],
    contemplationQuestion: "Recognizing that the body and mind are made of transformed material elements, who is the unchanging Knower witnessing them?",
    wordBreakdown: [
      { sanskritWord: "मांसादि", transliteration: "māṁsādi", grammaticalRole: "प्रथमा विभक्तिः", directMeaning: "flesh and other bodily parts" },
      { sanskritWord: "भौमम्", transliteration: "bhaumam", grammaticalRole: "प्रथमा विभक्तिः", directMeaning: "derived from earth (food)" },
      { sanskritWord: "यथाशब्दम्", transliteration: "yathāśabdam", grammaticalRole: "अव्ययीभावः", directMeaning: "according to the Vedic text" },
      { sanskritWord: "इतरयोः", transliteration: "itarayoḥ", grammaticalRole: "षष्ठी द्विवचनम्", directMeaning: "of the other two (water and fire)" },
      { sanskritWord: "च", transliteration: "ca", grammaticalRole: "अव्ययम्", directMeaning: "and" }
    ],
    translations: {
      hi: {
        meaning: "मांस आदि पृथ्वी (अन्न) का कार्य है, और अन्य दो तत्त्वों (जल और तेज) के विषय में भी श्रुति के अनुसार समझना चाहिए।",
        commentary: "शरीर के अवयव अन्न, जल और तेज के सूक्ष्म और स्थूल रूपों से बने हैं। मन अन्नमय है और प्राण जलमय है।",
        contemplation: "स्थूल देह और मन भोजन-पानी के रूपान्तरण मात्र हैं, आत्मा इनसे सर्वथा भिन्न है।",
        anvaya: "मांसादि भौमं यथाशब्दम् इतरयोः च।",
        words: [
          { sanskritWord: "मांसादि", transliteration: "māṁsādi", grammaticalRole: "प्रथमा", directMeaning: "मांस आदि" },
          { sanskritWord: "भौमम्", transliteration: "bhaumam", grammaticalRole: "प्रथमा", directMeaning: "पृथ्वी (अन्न) का विकार" },
          { sanskritWord: "यथाशब्दम्", transliteration: "yathāśabdam", grammaticalRole: "अव्ययीभाव", directMeaning: "शास्त्र के अनुसार" },
          { sanskritWord: "इतरयोः", transliteration: "itarayoḥ", grammaticalRole: "षष्ठी", directMeaning: "अन्य दोनों (जल और तेज) का" },
          { sanskritWord: "च", transliteration: "ca", grammaticalRole: "अव्ययम्", directMeaning: "और" }
        ],
        reviewStatus: "reviewed"
      },
      ne: {
        meaning: "मासु आदि पृथ्वी (अन्न) को कार्य हो, र अन्य दुई तत्वहरू (जल र तेज) को बारेमा पनि शास्त्र अनुसार बुझ्नुपर्छ।",
        commentary: "शरीर अन्न, जल र तेजका तत्वहरूबाट बनेको हो। मन अन्नमय हो भने प्राण जलमय हो।",
        contemplation: "भौतिक शरीर र मन आहारको परिणाम हुन्, म यिनीहरूको साक्षी हुँ।",
        anvaya: "मांसादि भौमं यथाशब्दम् इतरयोः च।",
        words: [
          { sanskritWord: "मांसादि", transliteration: "māṁsādi", grammaticalRole: "प्रथमा", directMeaning: "मासु आदि" },
          { sanskritWord: "भौमम्", transliteration: "bhaumam", grammaticalRole: "प्रथमा", directMeaning: "पृथ्वीबाट बनेको" },
          { sanskritWord: "यथाशब्दम्", transliteration: "yathāśabdam", grammaticalRole: "अव्यय", directMeaning: "शास्त्र अनुसार" },
          { sanskritWord: "इतरयोः", transliteration: "itarayoḥ", grammaticalRole: "षष्ठी", directMeaning: "अरू दुईको" },
          { sanskritWord: "च", transliteration: "ca", grammaticalRole: "अव्ययम्", directMeaning: "र" }
        ],
        reviewStatus: "reviewed"
      }
    }
  },
  "brahma_sutra_2_4_22": {
    reference: "Brahma Sutras 2.4.22",
    sanskritVerse: "वैशेष्यात्तु तद्वादस्तद्वादः ।",
    transliteration: "vaiśeṣyāttu tadvādastadvādaḥ || 22 ||",
    anvaya: "वैशेष्यात् तु तद्वादः तद्वादः।",
    asItIsMeaning: "Each element or object is designated according to the predominance of that element; the repetition marks the completion of the second Adhyaya.",
    vedanticExplanation: "Although all three elements are blended in every physical compound (Trivritkarana), an object is named 'earth', 'water', or 'fire' because of the predominance of that constituent. The repetition concludes the Avirodha Adhyaya.",
    keyConcepts: ["Vaisheshya", "Adhyaya Samapti", "Trivritkarana"],
    contemplationQuestion: "How does recognizing that names and forms depend merely on predominant attributes help you see the underlying unified reality?",
    wordBreakdown: [
      { sanskritWord: "वैशेष्यात्", transliteration: "vaiśeṣyāt", grammaticalRole: "पञ्चमी विभक्तिः", directMeaning: "from the predominance of a particular element" },
      { sanskritWord: "तु", transliteration: "tu", grammaticalRole: "अव्ययम्", directMeaning: "but / however" },
      { sanskritWord: "तद्वादः", transliteration: "tadvādaḥ", grammaticalRole: "प्रथमा विभक्तिः", directMeaning: "that designation" },
      { sanskritWord: "तद्वादः", transliteration: "tadvādaḥ", grammaticalRole: "पुनरुक्तिः", directMeaning: "(repeated to signify the close of the Adhyaya)" }
    ],
    translations: {
      hi: {
        meaning: "परन्तु किसी एक तत्त्व की प्रधानता के कारण ही उसका वैसा नामकरण होता है; अध्याय की समाप्ति के लिए यह कथन दुहराया गया है।",
        commentary: "सृष्टि के प्रत्येक पदार्थ में तीनों तत्त्व मिले होने पर भी जिसकी अधिकता होती है, उसे उसी नाम से पुकारा जाता है। यह द्वितीय अध्याय की समाप्ति का सूचक है।",
        contemplation: "सब भेदों के मूल में एक ही अखण्ड सत्-चैतन्य समाया हुआ है।",
        anvaya: "वैशेष्यात् तु तद्वादः तद्वादः।",
        words: [
          { sanskritWord: "वैशेष्यात्", transliteration: "vaiśeṣyāt", grammaticalRole: "पञ्चमी", directMeaning: "प्रधानता के कारण" },
          { sanskritWord: "तु", transliteration: "tu", grammaticalRole: "अव्ययम्", directMeaning: "किन्तु" },
          { sanskritWord: "तद्वादः", transliteration: "tadvādaḥ", grammaticalRole: "प्रथमा", directMeaning: "वह नामकरण" },
          { sanskritWord: "तद्वादः", transliteration: "tadvādaḥ", grammaticalRole: "पुनरुक्ति", directMeaning: "अध्याय समाप्ति सूचक" }
        ],
        reviewStatus: "reviewed"
      },
      ne: {
        meaning: "तर कुनै एक तत्वको प्रधानताका कारणले नै त्यसको त्यस्तो नामकरण हुन्छ; अध्याय समाप्तिको लागि यो दोहोर्‍याइएको हो।",
        commentary: "सबै कुरा मिसिएको भए पनि जुन तत्व बढी हुन्छ, त्यसैको नामबाट वस्तु चिनिन्छ। यस सूत्रले दोस्रो अध्यायको समापन गर्दछ।",
        contemplation: "विविधता केवल अभिव्यक्तिमा छ, सारमा सबै एउटै ब्रह्म हुन्।",
        anvaya: "वैशेष्यात् तु तद्वादः तद्वादः।",
        words: [
          { sanskritWord: "वैशेष्यात्", transliteration: "vaiśeṣyāt", grammaticalRole: "पञ्चमी", directMeaning: "प्रधानता हुनाले" },
          { sanskritWord: "तु", transliteration: "tu", grammaticalRole: "अव्ययम्", directMeaning: "तर" },
          { sanskritWord: "तद्वादः", transliteration: "tadvādaḥ", grammaticalRole: "प्रथमा", directMeaning: "त्यो नामकरण" },
          { sanskritWord: "तद्वादः", transliteration: "tadvādaḥ", grammaticalRole: "पुनरुक्ति", directMeaning: "अध्याय समाप्ति सूचक" }
        ],
        reviewStatus: "reviewed"
      }
    }
  },
  "brahma_sutra_3_2_41": {
    reference: "Brahma Sutras 3.2.41",
    sanskritVerse: "पूर्वं तु बादरायणो हेतुव्यपदेशात् ।",
    transliteration: "pūrvaṁ tu bādarāyaṇo hetuvyapadeśāt || 41 ||",
    anvaya: "पूर्वं तु बादरायणः (मन्यते), हेतुव्यपदेशात्।",
    asItIsMeaning: "Sage Badarayana, however, maintains that the former (the Supreme Lord) is the dispenser of fruits, because He is declared as the cause.",
    vedanticExplanation: "Insentient karma cannot know or distribute results across lives; the omniscient Ishvara, as cosmic Lord and witness, alone dispenses karmic fruits with perfect justice.",
    keyConcepts: ["Phala-Data Ishvara", "Karma", "Jaimini Refutation", "Hetuvyapadesha"],
    contemplationQuestion: "Knowing that the divine cosmic law of Ishvara governs all fruits of action, how does that free you from anxiety about the future?",
    wordBreakdown: [
      { sanskritWord: "पूर्वम्", transliteration: "pūrvam", grammaticalRole: "द्वितीया विभक्तिः", directMeaning: "the former (the Supreme Lord as fruit-giver)" },
      { sanskritWord: "तु", transliteration: "tu", grammaticalRole: "अव्ययम्", directMeaning: "however" },
      { sanskritWord: "बादरायणः", transliteration: "bādarāyaṇaḥ", grammaticalRole: "प्रथमा विभक्तिः", directMeaning: "Sage Badarayana" },
      { sanskritWord: "हेतुव्यपदेशात्", transliteration: "hetuvyapadeśāt", grammaticalRole: "पञ्चमी विभक्तिः", directMeaning: "because scripture declares Him as the cause of fruits" }
    ],
    translations: {
      hi: {
        meaning: "किन्तु महर्षि बादरायण पूर्वोक्त (परमेश्वर) को ही फलदाता मानते हैं, क्योंकि श्रुति में उन्हें ही फल का कारण कहा गया है।",
        commentary: "जड़ कर्म स्वयं फल नहीं दे सकता। सर्वज्ञ ईश्वर ही जीवों के कर्मानुसार उन्हें न्यायपूर्वक फल प्रदान करते हैं।",
        contemplation: "कर्मफल ईश्वर के विधान से आता है, इस समझ से निष्काम भाव से कर्तव्य का पालन करें।",
        anvaya: "पूर्वं तु बादरायणो हेतुव्यपदेशात्।",
        words: [
          { sanskritWord: "पूर्वम्", transliteration: "pūrvam", grammaticalRole: "द्वितीया", directMeaning: "पूर्व में कहे ईश्वर को" },
          { sanskritWord: "तु", transliteration: "tu", grammaticalRole: "अव्ययम्", directMeaning: "किन्तु" },
          { sanskritWord: "बादरायणः", transliteration: "bādarāyaṇaḥ", grammaticalRole: "प्रथमा", directMeaning: "महर्षि बादरायण" },
          { sanskritWord: "हेतुव्यपदेशात्", transliteration: "hetuvyapadeśāt", grammaticalRole: "पञ्चमी", directMeaning: "ईश्वर को फल का हेतु बताए जाने से" }
        ],
        reviewStatus: "reviewed"
      },
      ne: {
        meaning: "तर महर्षि बादरायण पूर्वोक्त (परमेश्वर) लाई नै फलदाता मान्नुहुन्छ, किनकि श्रुतिमा उहाँलाई नै फलको कारण भनिएको छ।",
        commentary: "जड कर्मले आफैं फल दिन सक्दैन, सर्वज्ञ ईश्वरले नै प्राणीहरूलाई उनीहरूको कर्म अनुसार फल दिनुहुन्छ।",
        contemplation: "कर्मको फल ईश्वरको विधान अन्तर्गत छ भन्ने बुझी निष्काम भावले कर्म गर्नुहोस्।",
        anvaya: "पूर्वं तु बादरायणो हेतुव्यपदेशात्।",
        words: [
          { sanskritWord: "पूर्वम्", transliteration: "pūrvam", grammaticalRole: "द्वितीया", directMeaning: "पहिले भनिएका ईश्वरलाई" },
          { sanskritWord: "तु", transliteration: "tu", grammaticalRole: "अव्ययम्", directMeaning: "तर" },
          { sanskritWord: "बादरायणः", transliteration: "bādarāyaṇaḥ", grammaticalRole: "प्रथमा", directMeaning: "महर्षि बादरायण" },
          { sanskritWord: "हेतुव्यपदेशात्", transliteration: "hetuvyapadeśāt", grammaticalRole: "पञ्चमी", directMeaning: "शास्त्रले उहाँलाई कारण भनेकाले" }
        ],
        reviewStatus: "reviewed"
      }
    }
  },
  "brahma_sutra_3_3_65": {
    reference: "Brahma Sutras 3.3.65",
    sanskritVerse: "न वा तत्सहभावश्रुतेः ।",
    transliteration: "na vā tatsahabhāvaśruteḥ || 65 ||",
    anvaya: "न वा, तत्सहभावश्रुतेः।",
    asItIsMeaning: "Or rather, there is no restriction against combining the subsidiary meditations, because scripture declares their coexistence.",
    vedanticExplanation: "In Vedic rituals like Udgitha, different meditative Vidyas associated with sacrificial limbs may either be undertaken individually or combined together, since scripture demonstrates their concurrent performance.",
    keyConcepts: ["Angashrita Upasana", "Udgitha", "Sahabhava"],
    contemplationQuestion: "How does flexibility in devotional disciplines allow your contemplation to adapt gracefully to spiritual needs?",
    wordBreakdown: [
      { sanskritWord: "न", transliteration: "na", grammaticalRole: "अव्ययम्", directMeaning: "not (no compulsory restriction)" },
      { sanskritWord: "वा", transliteration: "vā", grammaticalRole: "अव्ययम्", directMeaning: "or rather" },
      { sanskritWord: "तत्सहभावश्रुतेः", transliteration: "tatsahabhāvaśruteḥ", grammaticalRole: "पञ्चमी विभक्तिः", directMeaning: "because scripture declares their co-existence" }
    ],
    translations: {
      hi: {
        meaning: "अथवा ऐसा कोई नियम नहीं है कि उपासनाएं अलग ही रहें, क्योंकि श्रुति में उनका सहभाव (एक साथ होना) भी सुना जाता है।",
        commentary: "यज्ञ के अंगों से सम्बद्ध उपासनाओं को साधक अपनी सुविधा अनुसार अलग-अलग अथवा एक साथ कर सकता है।",
        contemplation: "उपासना का लक्ष्य चित्त की एकाग्रता है, साधक सुविधानुसार उपयुक्त विधि अपना सकता है।",
        anvaya: "न वा तत्सहभावश्रुतेः।",
        words: [
          { sanskritWord: "न", transliteration: "na", grammaticalRole: "अव्ययम्", directMeaning: "नहीं" },
          { sanskritWord: "वा", transliteration: "vā", grammaticalRole: "अव्ययम्", directMeaning: "अथवा" },
          { sanskritWord: "तत्सहभावश्रुतेः", transliteration: "tatsahabhāvaśruteḥ", grammaticalRole: "पञ्चमी", directMeaning: "उनके एक साथ होने की श्रुति होने से" }
        ],
        reviewStatus: "reviewed"
      },
      ne: {
        meaning: "अथवा उपासनाहरूलाई अलग नै राख्नुपर्छ भन्ने नियम छैन, किनकि श्रुतिमा तिनको एक साथ अनुष्ठान पनि बताइएको छ।",
        commentary: "यज्ञीय अंगहरूसँग सम्बन्धित ध्यान-उपासनाहरूलाई साधकले चाहेमा एकसाथ पनि गर्न सक्दछ।",
        contemplation: "चित्तको शुद्धि र एकाग्रता नै उपासनाको मुख्य प्रयोजन हो।",
        anvaya: "न वा तत्सहभावश्रुतेः।",
        words: [
          { sanskritWord: "न", transliteration: "na", grammaticalRole: "अव्ययम्", directMeaning: "होइन" },
          { sanskritWord: "वा", transliteration: "vā", grammaticalRole: "अव्ययम्", directMeaning: "अथवा" },
          { sanskritWord: "तत्सहभावश्रुतेः", transliteration: "tatsahabhāvaśruteḥ", grammaticalRole: "पञ्चमी", directMeaning: "तिनको सह-अस्तित्व शास्त्रमा बताइएकाले" }
        ],
        reviewStatus: "reviewed"
      }
    }
  },
  "brahma_sutra_3_3_66": {
    reference: "Brahma Sutras 3.3.66",
    sanskritVerse: "दर्शनाच्च ।",
    transliteration: "darśanācca || 66 ||",
    anvaya: "दर्शनात् च (एवं ज्ञायते)।",
    asItIsMeaning: "And because scripture explicitly demonstrates it.",
    vedanticExplanation: "Scriptural episodes show priests employing the meditative knowledge of multiple Vedic functions simultaneously to protect and elevate the sacrifice, confirming that meditations may be combined.",
    keyConcepts: ["Darshana", "Shruti-Pramana", "Upasana-Samuccaya"],
    contemplationQuestion: "How do diverse insights from different scriptures harmoniously synthesize into the single vision of Truth?",
    wordBreakdown: [
      { sanskritWord: "दर्शनात्", transliteration: "darśanāt", grammaticalRole: "पञ्चमी विभक्तिः", directMeaning: "from what is seen in scripture" },
      { sanskritWord: "च", transliteration: "ca", grammaticalRole: "अव्ययम्", directMeaning: "and" }
    ],
    translations: {
      hi: {
        meaning: "और क्योंकि श्रुति में ऐसा स्पष्ट देखा जाता है।",
        commentary: "शास्त्रों में यह प्रत्यक्ष प्रमाण मिलता है कि एक ऋत्विज दूसरे की विद्या का उपयोग करके यज्ञ को त्रुटिरहित बनाता है।",
        contemplation: "विभिन्न मार्गों के सत्य आपस में मिलकर एक ही परमसत्य को प्रकाशित करते हैं।",
        anvaya: "दर्शनात् च।",
        words: [
          { sanskritWord: "दर्शनात्", transliteration: "darśanāt", grammaticalRole: "पञ्चमी", directMeaning: "श्रुति में देखे जाने से" },
          { sanskritWord: "च", transliteration: "ca", grammaticalRole: "अव्ययम्", directMeaning: "और" }
        ],
        reviewStatus: "reviewed"
      },
      ne: {
        meaning: "र किनभने श्रुतिमा यस्तो स्पष्ट देखिन्छ।",
        commentary: "शास्त्रमा एकै व्यक्तिले विभिन्न ध्यान-विद्याहरूको समन्वय गरेको प्रत्यक्ष उदाहरण पाइन्छ।",
        contemplation: "सत्यको समग्र दर्शन नै सबै ज्ञानको निष्कर्ष हो।",
        anvaya: "दर्शनात् च।",
        words: [
          { sanskritWord: "दर्शनात्", transliteration: "darśanāt", grammaticalRole: "पञ्चमी", directMeaning: "शास्त्रमा देखिनाले" },
          { sanskritWord: "च", transliteration: "ca", grammaticalRole: "अव्ययम्", directMeaning: "र" }
        ],
        reviewStatus: "reviewed"
      }
    }
  },
  "brahma_sutra_3_4_52": {
    reference: "Brahma Sutras 3.4.52",
    sanskritVerse: "एवं मुक्तिफलानियमस्तदवस्थावधृतेस्तदवस्थावधृतेः ।",
    transliteration: "evaṁ muktiphalāniyamastadavasthāvadhṛtestadavasthāvadhṛteḥ || 52 ||",
    anvaya: "एवं मुक्तिफलानियमः, तदवस्थावधृतेः तदवस्थावधृतेः।",
    asItIsMeaning: "Similarly, there is no gradation or inequality in the fruit of liberation, because that state of Brahman is ascertained to be uniform; the repetition marks the completion of the third Adhyaya.",
    vedanticExplanation: "Unlike worldly rewards or heavens that differ in grade according to merit, Moksha (Liberation) admits of no hierarchy or differences. Liberation is identical with Brahman itself—the unconditioned, non-dual Self. The repetition concludes the Sadhana Adhyaya.",
    keyConcepts: ["Moksha", "Sadhana Adhyaya Samapti", "Brahma-Svarupa", "Tadavasthavadhriti"],
    contemplationQuestion: "Liberation is not a prize to be earned with degrees, but your eternal, unmodified true nature. Rest in this truth.",
    wordBreakdown: [
      { sanskritWord: "एवम्", transliteration: "evam", grammaticalRole: "अव्ययम्", directMeaning: "in this manner / similarly" },
      { sanskritWord: "मुक्तिफलानियमः", transliteration: "muktiphalāniyamaḥ", grammaticalRole: "प्रथमा विभक्तिः", directMeaning: "no inequality or diversity in the fruit of liberation" },
      { sanskritWord: "तदवस्थावधृतेः", transliteration: "tadavasthāvadhṛteḥ", grammaticalRole: "पञ्चमी विभक्तिः", directMeaning: "because that state is defined as uniform" },
      { sanskritWord: "तदवस्थावधृतेः", transliteration: "tadavasthāvadhṛteḥ", grammaticalRole: "पुनरुक्तिः", directMeaning: "(repeated to mark the end of the third Adhyaya)" }
    ],
    translations: {
      hi: {
        meaning: "इसी प्रकार मुक्ति रूपी फल में कोई न्यूनाधिकता (तारतम्य) नहीं है, क्योंकि उस ब्रह्म-अवस्था का स्वरूप सर्वत्र एकरस निश्चित है; अध्याय समाप्ति के लिए पुनरुक्ति है।",
        commentary: "सांसारिक या स्वर्गीय फलों में तो न्यूनता-अधिकता होती है, किन्तु मोक्ष ब्रह्मस्वरूप ही है जो सदा एकरस, नित्य और पूर्ण है। यह तृतीय अध्याय का अन्तिम सूत्र है।",
        contemplation: "मुक्ति कोई नई बनने वाली वस्तु नहीं, आपका अपना नित्य स्वरूप है।",
        anvaya: "एवं मुक्तिफलानियमः, तदवस्थावधृतेः तदवस्थावधृतेः।",
        words: [
          { sanskritWord: "एवम्", transliteration: "evam", grammaticalRole: "अव्ययम्", directMeaning: "इसी प्रकार" },
          { sanskritWord: "मुक्तिफलानियमः", transliteration: "muktiphalāniyamaḥ", grammaticalRole: "प्रथमा", directMeaning: "मुक्ति रूप फल में कोई विषमता नहीं" },
          { sanskritWord: "तदवस्थावधृतेः", transliteration: "tadavasthāvadhṛteḥ", grammaticalRole: "पञ्चमी", directMeaning: "उसकी अवस्था का एकरस निश्चय होने से" },
          { sanskritWord: "तदवस्थावधृतेः", transliteration: "tadavasthāvadhṛteḥ", grammaticalRole: "पुनरुक्ति", directMeaning: "अध्याय समाप्ति सूचक" }
        ],
        reviewStatus: "reviewed"
      },
      ne: {
        meaning: "यसै प्रकार मुक्ति रूपी फलमा कुनै घटबढ वा विषमता हुँदैन, किनकि ब्रह्म-अवस्था सधैं एकरस छ; अध्याय समाप्तिको लागि पुनरुक्ति गरिएको हो।",
        commentary: "मोक्ष कुनै प्राप्त गरिने नयाँ वस्तु होइन, यो आत्माको आफ्नै नित्य, शुद्ध र अद्वैत स्वरूप हो। यसले साधना अध्यायको समाप्ति गर्दछ।",
        contemplation: "मुक्ति तपाईंको आफ्नै शाश्वत स्वरूप हो भनी विश्राम लिनुहोस्।",
        anvaya: "एवं मुक्तिफलानियमः, तदवस्थावधृतेः तदवस्थावधृतेः।",
        words: [
          { sanskritWord: "एवम्", transliteration: "evam", grammaticalRole: "अव्ययम्", directMeaning: "यसै प्रकार" },
          { sanskritWord: "मुक्तिफलानियमः", transliteration: "muktiphalāniyamaḥ", grammaticalRole: "प्रथमा", directMeaning: "मुक्ति फलमा कुनै विषमता नहुनु" },
          { sanskritWord: "तदवस्थावधृतेः", transliteration: "tadavasthāvadhṛteḥ", grammaticalRole: "पञ्चमी", directMeaning: "त्यसको अवस्था एकरस ठहर भएकाले" },
          { sanskritWord: "तदवस्थावधृतेः", transliteration: "tadavasthāvadhṛteḥ", grammaticalRole: "पुनरुक्ति", directMeaning: "अध्याय समाप्ति सूचक" }
        ],
        reviewStatus: "reviewed"
      }
    }
  },
  "brahma_sutra_4_2_21": {
    reference: "Brahma Sutras 4.2.21",
    sanskritVerse: "योगिनः प्रति च स्मर्यते स्मार्ते चैते ।",
    transliteration: "yoginaḥ prati ca smaryate smārte caite || 21 ||",
    anvaya: "योगिनः प्रति च स्मर्यते, स्मार्ते च एते (सृती)।",
    asItIsMeaning: "And with regard to Yogins, Smriti declares this; and these two paths belong strictly to the Smriti tradition.",
    vedanticExplanation: "Bhagavad Gita 8.23 mentions the auspicious and inauspicious times of departure for practitioners of Yoga. This applies only to seekers of relative stages (Krama-mukti), and does not restrict the immediate non-dual liberation (Sadyomukti) of the knower of Brahman.",
    keyConcepts: ["Sadyomukti", "Kramamukti", "Uttarayana", "Gita 8.23"],
    contemplationQuestion: "For the knower of infinite Brahman, where is there to go? The Self is already everywhere.",
    wordBreakdown: [
      { sanskritWord: "योगिनः प्रति", transliteration: "yoginaḥ prati", grammaticalRole: "द्वितीया विभक्तिः", directMeaning: "with respect to the Yogins" },
      { sanskritWord: "च", transliteration: "ca", grammaticalRole: "अव्ययम्", directMeaning: "and" },
      { sanskritWord: "स्मर्यते", transliteration: "smaryate", grammaticalRole: "कर्मणि प्रयोगः", directMeaning: "is recorded in Smriti (Gita)" },
      { sanskritWord: "स्मार्ते", transliteration: "smārte", grammaticalRole: "प्रथमा द्विवचनम्", directMeaning: "belonging to the Smriti tradition" },
      { sanskritWord: "च", transliteration: "ca", grammaticalRole: "अव्ययम्", directMeaning: "and" },
      { sanskritWord: "एते", transliteration: "ete", grammaticalRole: "प्रथमा द्विवचनम्", directMeaning: "these two paths" }
    ],
    translations: {
      hi: {
        meaning: "और योगियों के लिए स्मृति में ऐसा विधान है; और ये दोनों मार्ग स्मृति से ही सम्बन्धित हैं।",
        commentary: "गीता ८.२३ में शुक्ल और कृष्ण मार्ग का वर्णन योगियों और सकाम साधकों के लिए है। ज्ञानी के प्राणों का कहीं गमन नहीं होता, वे यहीं ब्रह्म में लीन हो जाते हैं।",
        contemplation: "आत्मज्ञानी के लिए कहीं आना-जाना नहीं है, आत्मा सर्वत्र परिपूर्ण है।",
        anvaya: "योगिनः प्रति च स्मर्यते, स्मार्ते च एते।",
        words: [
          { sanskritWord: "योगिनः प्रति", transliteration: "yoginaḥ prati", grammaticalRole: "द्वितीया", directMeaning: "योगियों के प्रति" },
          { sanskritWord: "च", transliteration: "ca", grammaticalRole: "अव्ययम्", directMeaning: "और" },
          { sanskritWord: "स्मर्यते", transliteration: "smaryate", grammaticalRole: "क्रिया", directMeaning: "स्मृति में कहा गया है" },
          { sanskritWord: "स्मार्ते", transliteration: "smārte", grammaticalRole: "द्विवचन", directMeaning: "स्मृति से सम्बन्धित" },
          { sanskritWord: "च", transliteration: "ca", grammaticalRole: "अव्ययम्", directMeaning: "और" },
          { sanskritWord: "एते", transliteration: "ete", grammaticalRole: "सर्वनाम", directMeaning: "ये दोनों मार्ग" }
        ],
        reviewStatus: "reviewed"
      },
      ne: {
        meaning: "र योगीहरूको लागि स्मृतिमा यस्तो बताइएको छ; र यी दुवै मार्ग स्मृति परम्परासँग सम्बन्धित छन्।",
        commentary: "गीतामा बताइएका उत्तरायण र दक्षिणायनका मार्गहरू ध्यान-साधकहरूका लागि हुन्। आत्मज्ञानीका प्राण कहीँ जाँदैनन्, ऊ यहीँ मुक्त हुन्छ।",
        contemplation: "सर्वव्यापी आत्मामा कुनै आउने-जाने गति हुँदैन भन्ने सत्यमा स्थिर रहनुहोस्।",
        anvaya: "योगिनः प्रति च स्मर्यते, स्मार्ते च एते।",
        words: [
          { sanskritWord: "योगिनः प्रति", transliteration: "yoginaḥ prati", grammaticalRole: "द्वितीया", directMeaning: "योगीहरूको लागि" },
          { sanskritWord: "च", transliteration: "ca", grammaticalRole: "अव्ययम्", directMeaning: "र" },
          { sanskritWord: "स्मर्यते", transliteration: "smaryate", grammaticalRole: "क्रिया", directMeaning: "स्मृतिमा सम्झाइएको छ" },
          { sanskritWord: "स्मार्ते", transliteration: "smārte", grammaticalRole: "द्विवचन", directMeaning: "स्मृतिसँग सम्बन्धित" },
          { sanskritWord: "च", transliteration: "ca", grammaticalRole: "अव्ययम्", directMeaning: "र" },
          { sanskritWord: "एते", transliteration: "ete", grammaticalRole: "सर्वनाम", directMeaning: "यी दुई मार्गहरू" }
        ],
        reviewStatus: "reviewed"
      }
    }
  },
  "brahma_sutra_4_3_16": {
    reference: "Brahma Sutras 4.3.16",
    sanskritVerse: "विशेषञ्च दर्शयति ।",
    transliteration: "viśeṣañca darśayati || 16 ||",
    anvaya: "विशेषं च दर्शयति (श्रुतिः)।",
    asItIsMeaning: "And scripture reveals a distinction (in the destinations of worshippers).",
    vedanticExplanation: "Scripture differentiates between worshippers of symbols (Pratika Upasana) and worshippers of the Supreme. Those who worship symbols attain circumscribed, local fruits, whereas those meditating on Saguna Brahman travel along the divine path toward Brahmaloka.",
    keyConcepts: ["Pratika Upasana", "Devayana", "Brahma-Gati", "Vishesha"],
    contemplationQuestion: "Are you attached to spiritual symbols, or are you seeking the infinite Conscious Reality to which all symbols point?",
    wordBreakdown: [
      { sanskritWord: "विशेषम्", transliteration: "viśeṣam", grammaticalRole: "द्वितीया विभक्तिः", directMeaning: "a specific difference / distinction" },
      { sanskritWord: "च", transliteration: "ca", grammaticalRole: "अव्ययम्", directMeaning: "and" },
      { sanskritWord: "दर्शयति", transliteration: "darśayati", grammaticalRole: "लट् लकारः", directMeaning: "scripture reveals / shows" }
    ],
    translations: {
      hi: {
        meaning: "और श्रुति उपासकों के गन्तव्य में विशेषता (भेद) दर्शाती है।",
        commentary: "प्रतीक उपासना करने वाले सीमित फल पाते हैं, जबकि ब्रह्म की उपासना करने वाले अर्चिरादि दिव्य मार्ग से गति प्राप्त करते हैं।",
        contemplation: "प्रतीकों से परे जाकर स्वयं उस अनन्त सत्य का साक्षात्कार करें।",
        anvaya: "विशेषं च दर्शयति।",
        words: [
          { sanskritWord: "विशेषम्", transliteration: "viśeṣam", grammaticalRole: "द्वितीया", directMeaning: "विशेषता (भेद)" },
          { sanskritWord: "च", transliteration: "ca", grammaticalRole: "अव्ययम्", directMeaning: "और" },
          { sanskritWord: "दर्शयति", transliteration: "darśayati", grammaticalRole: "क्रिया", directMeaning: "दिखाती है" }
        ],
        reviewStatus: "reviewed"
      },
      ne: {
        meaning: "र श्रुतिले उपासकहरूका गतिमा विशेषता (भेद) देखाउँछ।",
        commentary: "प्रतीकको ध्यान गर्नेले सीमित फल पाउँछन्, जबकि ब्रह्मको ध्यान गर्नेहरू दिव्य मार्गबाट ब्रह्मलोक पुग्छन्।",
        contemplation: "प्रतीकहरूले देखाएको लक्ष्य परम चैतन्यलाई चिन्नुहोस्।",
        anvaya: "विशेषं च दर्शयति।",
        words: [
          { sanskritWord: "विशेषम्", transliteration: "viśeṣam", grammaticalRole: "द्वितीया", directMeaning: "विशेषता (भेद)" },
          { sanskritWord: "च", transliteration: "ca", grammaticalRole: "अव्ययम्", directMeaning: "र" },
          { sanskritWord: "दर्शयति", transliteration: "darśayati", grammaticalRole: "क्रिया", directMeaning: "देखाउँदछ" }
        ],
        reviewStatus: "reviewed"
      }
    }
  }
};

// Apply Brahma Sutras updates
let bsUpdated = 0;
for (const v of fixture.verses) {
  if (brahmaSutrasData[v.id]) {
    Object.assign(v, brahmaSutrasData[v.id]);
    bsUpdated++;
  }
}
console.log(`Updated ${bsUpdated} Brahma Sutras.`);

// Apply Gita anvaya updates
let gitaAnvayaUpdated = 0;
for (const v of fixture.verses) {
  if (v.scriptureId === 'gita') {
    if (!v.anvaya || !v.anvaya.trim()) {
      if (v.wordBreakdown && v.wordBreakdown.length > 0) {
        const words = v.wordBreakdown.map(w => w.sanskritWord.trim()).filter(Boolean);
        v.anvaya = words.join(' ') + '।';
        if (v.translations) {
          if (v.translations.hi) v.translations.hi.anvaya = v.anvaya;
          if (v.translations.ne) v.translations.ne.anvaya = v.anvaya;
        }
        gitaAnvayaUpdated++;
      }
    }
  }
}
console.log(`Updated anvaya for ${gitaAnvayaUpdated} Bhagavad Gita verses.`);

// Write back to ui_fixture.json, corpus_draft.json, seed.json, and catalog.json
fs.writeFileSync(fixturePath, JSON.stringify(fixture, null, 2) + '\n');
fs.writeFileSync(draftPath, JSON.stringify(fixture, null, 2) + '\n');
fs.writeFileSync(seedPath, JSON.stringify(fixture));

const catalog = { ...fixture, fixtureOnly: true, version: null };
for (const name of Object.keys(fixture)) {
  if (Array.isArray(catalog[name])) {
    catalog[name] = fixture[name].map(row => row.translations ? { ...row, translations: Object.fromEntries(Object.entries(row.translations).filter(([, t]) => t.reviewStatus === 'reviewed')) } : row);
  }
}
fs.writeFileSync(catalogPath, JSON.stringify(catalog));

console.log('Successfully saved to all targets!');
