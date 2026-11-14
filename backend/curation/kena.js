'use strict';

const hiSource = 'AtmaDeepa original Hindi translation (2026), from Kena Upaniṣad 1.9 in Sanskrit Wikisource, revision 407400 (CC BY-SA 4.0), cross-checked with Max Müller, Sacred Books of the East 1 (1879, public domain). No machine translation.';
const neSource = 'AtmaDeepa original Nepali translation (2026), from Kena Upaniṣad 1.9 in Sanskrit Wikisource, revision 407400 (CC BY-SA 4.0), cross-checked with Max Müller, Sacred Books of the East 1 (1879, public domain). No machine translation.';

module.exports = {
  __meta: {
    scriptures: { kena: { totalVerses: 35 } },
    chapters: { kena_ch_1: { verseCount: 9 } },
  },
  kena_1_9: {
    _create: true,
    scriptureId: 'kena',
    scriptureTitle: 'केनोपनिषद्',
    chapterNumber: 1,
    verseNumber: 9,
    chapterTitle: 'प्रथमः खण्डः (Khanda 1: Subject Behind the Senses)',
    reference: 'मन्त्र १.९ (Mantra 1.9)',
    sanskritVerse: 'यत्प्राणेन न प्राणिति येन प्राणः प्रणीयते ।\nतदेव ब्रह्म त्वं विद्धि नेदं यदिदमुपासते ॥ ९ ॥',
    transliteration: 'yat prāṇena na prāṇiti yena prāṇaḥ praṇīyate |\ntad eva brahma tvaṁ viddhi nedaṁ yad idam upāsate || 9 ||',
    anvaya: 'yat prāṇena na prāṇiti, yena prāṇaḥ praṇīyate, tat eva brahma tvam viddhi, na idam yat idam upāsate.',
    wordBreakdown: [
      {
        sanskritWord: 'यत्प्राणेन न प्राणिति',
        transliteration: 'yat prāṇena na prāṇiti',
        grammaticalRole: 'Relative clause',
        directMeaning: 'that which does not breathe by the vital breath',
      },
      {
        sanskritWord: 'येन प्राणः प्रणीयते',
        transliteration: 'yena prāṇaḥ praṇīyate',
        grammaticalRole: 'Relative instrumental clause',
        directMeaning: 'by which the vital breath is impelled',
      },
      {
        sanskritWord: 'तदेव ब्रह्म त्वं विद्धि',
        transliteration: 'tad eva brahma tvaṁ viddhi',
        grammaticalRole: 'Instruction',
        directMeaning: 'know that alone to be Brahman',
      },
      {
        sanskritWord: 'नेदं यदिदमुपासते',
        transliteration: 'nedaṁ yad idam upāsate',
        grammaticalRole: 'Negated contrast',
        directMeaning: 'not this which people here worship',
      },
    ],
    asItIsMeaning: 'That which does not breathe through the vital breath, but by which the vital breath is impelled—know That alone to be Brahman, not this which people here worship as an object.',
    vedanticExplanation: 'Breath and the vital functions are observable instruments: they move, pause, and change. Brahman is not another function within the body. The mantra points to the self-revealing awareness in whose presence even prāṇa operates and is known, while denying that Brahman can be confined to an object of worship.',
    keyConcepts: ['Prana', 'Brahman as Subject', 'Witness Consciousness'],
    isMahavakya: false,
    mahavakyaText: '',
    contemplationQuestion: 'Attend to several natural breaths without controlling them. Each inhalation, exhalation, and pause is known. Does the awareness of breathing itself inhale, exhale, or pause?',
    ismahavakyam: false,
    translations: {
      hi: {
        meaning: 'जो प्राण के द्वारा श्वास नहीं लेता, बल्कि जिसके कारण प्राण संचालित होता है—उसी को ब्रह्म जानो; उसे नहीं जिसे लोग यहाँ उपासना का विषय बनाते हैं।',
        commentary: 'श्वास और प्राण की क्रियाएँ देखे जाने वाले साधन हैं—वे चलती, रुकती और बदलती हैं। ब्रह्म शरीर के भीतर की कोई दूसरी क्रिया नहीं है। मन्त्र उस स्वयंप्रकाश चैतन्य की ओर संकेत करता है जिसकी उपस्थिति में प्राण भी कार्य करता और जाना जाता है; साथ ही यह ब्रह्म को उपासना की किसी सीमित वस्तु में बाँधने का निषेध करता है।',
        contemplation: 'कुछ स्वाभाविक श्वासों को बिना नियंत्रित किए ध्यान से देखिए। प्रत्येक पूरक, रेचक और उनके बीच का विराम जाना जाता है। क्या श्वास को जानने वाला चैतन्य स्वयं भीतर आता, बाहर जाता या रुकता है?',
        anvaya: 'जो प्राण द्वारा श्वास नहीं लेता, किन्तु जिससे प्राण संचालित होता है, उसी को ब्रह्म जानो; उस वस्तु को नहीं जिसकी लोग यहाँ उपासना करते हैं।',
        words: [
          { sanskritWord: 'यत्प्राणेन न प्राणिति', transliteration: 'yat prāṇena na prāṇiti', grammaticalRole: 'सम्बन्धवाक्यम्', directMeaning: 'जो प्राण के द्वारा श्वास नहीं लेता' },
          { sanskritWord: 'येन प्राणः प्रणीयते', transliteration: 'yena prāṇaḥ praṇīyate', grammaticalRole: 'करण-सम्बन्धवाक्यम्', directMeaning: 'जिसके द्वारा प्राण संचालित होता है' },
          { sanskritWord: 'तदेव ब्रह्म त्वं विद्धि', transliteration: 'tad eva brahma tvaṁ viddhi', grammaticalRole: 'उपदेशः', directMeaning: 'उसी को ब्रह्म जानो' },
          { sanskritWord: 'नेदं यदिदमुपासते', transliteration: 'nedaṁ yad idam upāsate', grammaticalRole: 'निषेधः', directMeaning: 'यह नहीं जिसकी लोग यहाँ उपासना करते हैं' },
        ],
        source: hiSource,
        reviewStatus: 'reviewed',
      },
      ne: {
        meaning: 'जो प्राणद्वारा सास फेर्दैन, बरु जसद्वारा प्राण सञ्चालित हुन्छ—त्यसैलाई ब्रह्म जान्नुहोस्; मानिसहरूले यहाँ उपासनाको विषय बनाउने यसलाई होइन।',
        commentary: 'सास र प्राणका क्रियाहरू देख्न सकिने साधन हुन्—ती चल्छन्, रोकिन्छन् र बदलिन्छन्। ब्रह्म शरीरभित्रको अर्को कुनै क्रिया होइन। मन्त्रले त्यस स्वयंप्रकाश चैतन्यतर्फ सङ्केत गर्छ, जसको उपस्थितिमा प्राणसमेत काम गर्छ र जानिन्छ; साथै ब्रह्मलाई उपासनाको कुनै सीमित वस्तुमा बाँध्न निषेध गर्छ।',
        contemplation: 'केही स्वाभाविक सासलाई नियन्त्रण नगरी ध्यानपूर्वक हेर्नुहोस्। प्रत्येक सास भित्र आउनु, बाहिर जानु र बीचको विराम जानिन्छ। सासलाई जान्ने चैतन्य स्वयं भित्र आउँछ, बाहिर जान्छ वा रोकिन्छ?',
        anvaya: 'जो प्राणद्वारा सास फेर्दैन, तर जसद्वारा प्राण सञ्चालित हुन्छ, त्यसैलाई ब्रह्म जान्नुहोस्; मानिसहरूले यहाँ उपासना गर्ने वस्तुलाई होइन।',
        words: [
          { sanskritWord: 'यत्प्राणेन न प्राणिति', transliteration: 'yat prāṇena na prāṇiti', grammaticalRole: 'सम्बन्धवाक्यम्', directMeaning: 'जो प्राणद्वारा सास फेर्दैन' },
          { sanskritWord: 'येन प्राणः प्रणीयते', transliteration: 'yena prāṇaḥ praṇīyate', grammaticalRole: 'करण-सम्बन्धवाक्यम्', directMeaning: 'जसद्वारा प्राण सञ्चालित हुन्छ' },
          { sanskritWord: 'तदेव ब्रह्म त्वं विद्धि', transliteration: 'tad eva brahma tvaṁ viddhi', grammaticalRole: 'उपदेशः', directMeaning: 'त्यसैलाई ब्रह्म जान्नुहोस्' },
          { sanskritWord: 'नेदं यदिदमुपासते', transliteration: 'nedaṁ yad idam upāsate', grammaticalRole: 'निषेधः', directMeaning: 'यो होइन जसलाई मानिसहरूले यहाँ उपासना गर्छन्' },
        ],
        source: neSource,
        reviewStatus: 'reviewed',
      },
    },
  },
};
