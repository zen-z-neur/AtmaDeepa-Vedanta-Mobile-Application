'use strict';

const hiSource = 'AtmaDeepa original Hindi translation (2026), translated from the Sanskrit text in Sanskrit Wikisource, “Nirvāṇaṣaṭkam”, oldid 411221 (CC BY-SA 4.0). Meaning checked directly against the Sanskrit; no machine translation.';
const neSource = 'AtmaDeepa original Nepali translation (2026), translated from the Sanskrit text in Sanskrit Wikisource, “Nirvāṇaṣaṭkam”, oldid 411221 (CC BY-SA 4.0). Meaning checked directly against the Sanskrit; no machine translation.';
const translation = (meaning, commentary, contemplation, anvaya, source) => ({
  meaning, commentary, contemplation, anvaya, source, reviewStatus: 'reviewed',
});

module.exports = {
  nirvana_shatkam_1: {
    sanskritVerse: 'मनोबुद्ध्यहंकारचित्तानि नाहं\nन च श्रोत्रजिह्वे न च घ्राणनेत्रे ।\nन च व्योमभूमिर्न तेजो न वायुः\nचिदानन्दरूपः शिवोऽहं शिवोऽहम् ॥१॥',
    transliteration: "mano-buddhy-ahaṅkāra-cittāni nāhaṁ\nna ca śrotra-jihve na ca ghrāṇa-netre |\nna ca vyoma-bhūmir na tejo na vāyuḥ\ncid-ānanda-rūpaḥ śivo'haṁ śivo'ham ||1||",
    anvaya: "ahaṁ mano-buddhi-ahaṅkāra-cittāni na; śrotra-jihve na ca, ghrāṇa-netre na ca; vyoma-bhūmiḥ na, tejaḥ na, vāyuḥ na; cid-ānanda-rūpaḥ śivaḥ aham, śivaḥ aham.",
    asItIsMeaning: 'I am not mind, intellect, ego-sense, or the store of mental impressions; nor the faculties of hearing and taste, smell and sight. I am not space, earth, fire, or air. My nature is consciousness and fullness: I am Śiva, I am Śiva.',
    vedanticExplanation: 'The hymn begins with discernment between the knower and everything known. Thoughts, decisions, the I-notion, memories, senses, and elements are experienced and change; therefore none can be the unchanging Self. “Śiva” here names the auspicious, non-dual consciousness that illumines them. This is not a denial of the mind or body at the everyday level, but a correction of mistaken identity.',
    contemplationQuestion: 'Notice a thought, a decision, the sense “I,” and one bodily sensation. Each is known and changes. Without forming a new image, remain with the changeless fact of knowing: can the knower be any object that appears within it?',
    translations: {
      hi: translation(
        'मैं मन, बुद्धि, अहंकार और चित्त नहीं हूँ; न श्रवण और रसना की इन्द्रियाँ, न घ्राण और दृष्टि की इन्द्रियाँ। मैं आकाश, पृथ्वी, अग्नि या वायु भी नहीं हूँ। मेरा स्वरूप चैतन्य और आनन्द है—मैं शिव हूँ, मैं शिव हूँ।',
        'यह पद ज्ञाता और ज्ञात के विवेक से आरम्भ होता है। विचार, निर्णय, “मैं”-भाव, स्मृति, इन्द्रियाँ और तत्त्व—ये सब जाने जाते हैं और बदलते हैं; इसलिए इनमें से कोई भी अपरिवर्तनशील आत्मा नहीं हो सकता। यहाँ “शिव” किसी सीमित व्यक्तित्व का नहीं, मंगलस्वरूप अद्वैत चैतन्य का नाम है। व्यवहार में मन और शरीर का निषेध नहीं किया गया; केवल उन्हें अपना परम स्वरूप मानने की भूल हटाई गई है।',
        'एक विचार, एक निर्णय, “मैं” का भाव और शरीर की एक संवेदना को देखिए। प्रत्येक जाना जाता है और बदल जाता है। कोई नई कल्पना बनाए बिना केवल जानने की अचल उपस्थिति में ठहरिए—क्या ज्ञाता स्वयं कोई जानी हुई वस्तु हो सकता है?',
        'मैं मन-बुद्धि-अहंकार-चित्त नहीं हूँ; कान-जिह्वा तथा नाक-आँख नहीं हूँ; आकाश, पृथ्वी, अग्नि और वायु नहीं हूँ। मैं चिदानन्दस्वरूप शिव हूँ।',
        hiSource,
      ),
      ne: translation(
        'म मन, बुद्धि, अहंकार र चित्त होइनँ; न सुन्ने र स्वाद लिने इन्द्रिय, न सुँघ्ने र देख्ने इन्द्रिय। म आकाश, पृथ्वी, अग्नि वा वायु पनि होइनँ। मेरो स्वरूप चैतन्य र आनन्द हो—म शिव हुँ, म शिव हुँ।',
        'यो पद ज्ञाता र ज्ञेयबीचको विवेकबाट सुरु हुन्छ। विचार, निर्णय, “म”-भाव, स्मृति, इन्द्रिय र तत्त्वहरू जानिन्छन् र बदलिन्छन्; त्यसैले तीमध्ये कुनै पनि अपरिवर्तनशील आत्मा हुन सक्दैन। यहाँ “शिव” कुनै सीमित व्यक्तित्व होइन, मङ्गलस्वरूप अद्वैत चैतन्यको नाम हो। व्यवहारमा मन र शरीरलाई नकारिएको होइन; तिनलाई आफ्नो परम स्वरूप ठान्ने भ्रम मात्र हटाइएको हो।',
        'एउटा विचार, एउटा निर्णय, “म” भन्ने भाव र शरीरको एउटा संवेदना हेर्नुहोस्। प्रत्येक जानिन्छ र बदलिन्छ। कुनै नयाँ कल्पना नबनाई जान्ने अचल उपस्थितिमै विश्राम गर्नुहोस्—के ज्ञाता आफैँ कुनै जानिएको वस्तु हुन सक्छ?',
        'म मन-बुद्धि-अहंकार-चित्त होइनँ; कान-जिब्रो तथा नाक-आँखा होइनँ; आकाश, पृथ्वी, अग्नि र वायु होइनँ। म चिदानन्दस्वरूप शिव हुँ।',
        neSource,
      ),
    },
    wordMeanings: {
      hi: ['मन, बुद्धि, अहंकार और चित्त—चार अन्तःकरण-वृत्तियाँ', 'मैं नहीं हूँ', 'और नहीं', 'श्रवण और रसना की इन्द्रियाँ', 'घ्राण और दृष्टि की इन्द्रियाँ', 'आकाश', 'पृथ्वी', 'अग्नि या प्रकाश', 'वायु', 'जिसका स्वरूप चैतन्य और आनन्द है', 'मैं शिव हूँ—मंगलस्वरूप अद्वैत सत्य'],
      ne: ['मन, बुद्धि, अहंकार र चित्त—अन्तःकरणका चार वृत्ति', 'म होइनँ', 'र होइन', 'सुन्ने र स्वाद लिने इन्द्रिय', 'सुँघ्ने र देख्ने इन्द्रिय', 'आकाश', 'पृथ्वी', 'अग्नि वा प्रकाश', 'वायु', 'जसको स्वरूप चैतन्य र आनन्द हो', 'म शिव हुँ—मङ्गलस्वरूप अद्वैत सत्य'],
    },
  },
  nirvana_shatkam_2: {
    sanskritVerse: 'न च प्राणसंज्ञो न वै पञ्चवायुः\nन वा सप्तधातुर्न वा पञ्चकोशः ।\nन वाक्पाणिपादं न चोपस्थपायू\nचिदानन्दरूपः शिवोऽहं शिवोऽहम् ॥२॥',
    transliteration: "na ca prāṇa-saṁjño na vai pañca-vāyuḥ\nna vā sapta-dhātur na vā pañca-kośaḥ |\nna vāk-pāṇi-pādaṁ na copastha-pāyū\ncid-ānanda-rūpaḥ śivo'haṁ śivo'ham ||2||",
    anvaya: "ahaṁ prāṇa-saṁjñaḥ na, pañca-vāyuḥ na; sapta-dhātuḥ na, pañca-kośaḥ na; vāk-pāṇi-pādam na, upastha-pāyū na ca; cid-ānanda-rūpaḥ śivaḥ aham.",
    asItIsMeaning: 'I am not what is called the vital force, nor the five vital functions; not the seven bodily constituents, nor the five sheaths. I am not the organs of speech, grasping, movement, generation, or elimination. My nature is consciousness and fullness: I am Śiva, I am Śiva.',
    vedanticExplanation: 'Breathing, circulation, digestion, bodily tissues, the five sheaths, and the organs of action are instruments and layers of experience. They function, tire, age, and are observed. The Self is not another hidden layer among them; it is the awareness by which every layer is known. This recognition does not neglect the body—it releases identity from the body while allowing careful stewardship of it.',
    contemplationQuestion: 'Feel the breath moving without mentally controlling it. Observe that breathing is known. Then notice speech, hands, feet, and bodily energies as functions appearing in awareness. Is the awareness that knows them itself breathing, moving, or aging?',
    translations: {
      hi: translation(
        'मैं प्राण कहलाने वाली जीवन-शक्ति नहीं हूँ, न पाँच प्राणवायु; न सात धातुएँ, न पाँच कोश। मैं वाणी, हाथ, पैर, जननेन्द्रिय या उत्सर्जन-इन्द्रिय भी नहीं हूँ। मेरा स्वरूप चैतन्य और आनन्द है—मैं शिव हूँ, मैं शिव हूँ।',
        'श्वास, परिसंचरण, पाचन, शरीर की धातुएँ, पाँच कोश और कर्मेन्द्रियाँ अनुभव के उपकरण और आवरण हैं। वे कार्य करते हैं, थकते हैं, वृद्ध होते हैं और जाने जाते हैं। आत्मा इनके भीतर छिपा कोई छठा आवरण नहीं, बल्कि वह चैतन्य है जिससे हर आवरण जाना जाता है। इस पहचान का अर्थ शरीर की उपेक्षा नहीं; शरीर की उचित देखभाल करते हुए उससे आत्मबुद्धि हटाना है।',
        'श्वास को बिना नियंत्रित किए चलते हुए अनुभव कीजिए और देखिए कि श्वास जानी जा रही है। फिर वाणी, हाथ, पैर और शरीर की शक्तियों को चैतन्य में घटती क्रियाओं की तरह देखिए। जो इन्हें जानता है, क्या वह स्वयं साँस लेता, चलता या वृद्ध होता है?',
        'मैं प्राण या पाँच वायु नहीं हूँ; सात धातु या पाँच कोश नहीं हूँ; वाणी, हाथ, पैर, जननेन्द्रिय और उत्सर्जन-इन्द्रिय नहीं हूँ। मैं चिदानन्दस्वरूप शिव हूँ।',
        hiSource,
      ),
      ne: translation(
        'म प्राण भनिने जीवनशक्ति होइनँ, न पाँच प्राणवायु; न सात धातु, न पाँच कोश। म वाणी, हात, खुट्टा, जननेन्द्रिय वा विसर्जन-इन्द्रिय पनि होइनँ। मेरो स्वरूप चैतन्य र आनन्द हो—म शिव हुँ, म शिव हुँ।',
        'श्वास, रक्तसञ्चार, पाचन, शरीरका धातु, पाँच कोश र कर्मेन्द्रिय अनुभवका उपकरण र तह हुन्। तिनीहरू काम गर्छन्, थाक्छन्, बूढा हुन्छन् र जानिन्छन्। आत्मा तिनभित्र लुकेको अर्को तह होइन; हरेक तहलाई जान्ने चैतन्य हो। यस बोधले शरीरको उपेक्षा सिकाउँदैन; शरीरको उचित हेरचाह गर्दै त्यसैलाई “म” ठान्ने भ्रम हटाउँछ।',
        'श्वासलाई नियन्त्रण नगरी चलिरहेको महसुस गर्नुहोस् र श्वास जानिएको छ भन्ने देख्नुहोस्। त्यसपछि वाणी, हात, खुट्टा र शरीरका शक्तिलाई चैतन्यमा भइरहेका क्रियाका रूपमा हेर्नुहोस्। तिनलाई जान्ने चैतन्य आफैँ सास फेर्छ, हिँड्छ वा बूढो हुन्छ?',
        'म प्राण वा पाँच वायु होइनँ; सात धातु वा पाँच कोश होइनँ; वाणी, हात, खुट्टा, जननेन्द्रिय र विसर्जन-इन्द्रिय होइनँ। म चिदानन्दस्वरूप शिव हुँ।',
        neSource,
      ),
    },
    wordMeanings: {
      hi: ['प्राण नामक जीवन-शक्ति', 'प्राण, अपान, व्यान, उदान और समान', 'शरीर की सात धातुएँ', 'अन्नमय आदि पाँच कोश', 'वाणी, हाथ और पैर की कर्मेन्द्रियाँ', 'जनन और उत्सर्जन की इन्द्रियाँ', 'चैतन्य और आनन्दस्वरूप', 'मैं शिव हूँ'],
      ne: ['प्राण भनिने जीवनशक्ति', 'प्राण, अपान, व्यान, उदान र समान', 'शरीरका सात धातु', 'अन्नमय आदि पाँच कोश', 'वाणी, हात र खुट्टाका कर्मेन्द्रिय', 'जनन र विसर्जनका इन्द्रिय', 'चैतन्य र आनन्दस्वरूप', 'म शिव हुँ'],
    },
  },
  nirvana_shatkam_3: {
    sanskritVerse: 'न मे द्वेषरागौ न मे लोभमोहौ\nमदो नैव मे नैव मात्सर्यभावः ।\nन धर्मो न चार्थो न कामो न मोक्षः\nचिदानन्दरूपः शिवोऽहं शिवोऽहम् ॥३॥',
    transliteration: "na me dveṣa-rāgau na me lobha-mohau\nmado naiva me naiva mātsarya-bhāvaḥ |\nna dharmo na cārtho na kāmo na mokṣaḥ\ncid-ānanda-rūpaḥ śivo'haṁ śivo'ham ||3||",
    anvaya: "me dveṣa-rāgau na, lobha-mohau na; madaḥ na eva, mātsarya-bhāvaḥ na eva; dharmaḥ na, arthaḥ na, kāmaḥ na, mokṣaḥ na; cid-ānanda-rūpaḥ śivaḥ aham.",
    asItIsMeaning: 'Aversion and attachment are not mine; greed and delusion are not mine. Pride is not mine, nor jealousy. I am not defined by duty, wealth, desire, or even liberation. My nature is consciousness and fullness: I am Śiva, I am Śiva.',
    vedanticExplanation: 'Attachment, aversion, greed, confusion, pride, and envy are movements of the mind, not properties of awareness. Likewise, the four human aims—dharma, prosperity, enjoyment, and liberation—belong to the individual in the transactional world. The ever-free Self does not become free. This insight never excuses unethical conduct: until identity is steady, dharma and disciplined living purify the mind that receives this teaching.',
    contemplationQuestion: 'When attachment or aversion appears, name it quietly as a passing movement: “this is known.” Do not suppress it and do not claim it as Self. What remains unchanged before, during, and after that movement?',
    translations: {
      hi: translation(
        'राग और द्वेष मेरे नहीं हैं; लोभ और मोह मेरे नहीं हैं। मद मेरा नहीं, न ही ईर्ष्या का भाव। मैं धर्म, अर्थ, काम या मोक्ष से भी परिभाषित नहीं हूँ। मेरा स्वरूप चैतन्य और आनन्द है—मैं शिव हूँ, मैं शिव हूँ।',
        'राग, द्वेष, लोभ, मोह, मद और मात्सर्य मन की वृत्तियाँ हैं, चैतन्य के गुण नहीं। इसी प्रकार धर्म, अर्थ, काम और मोक्ष—चारों पुरुषार्थ—व्यवहार-जगत् के व्यक्ति से सम्बद्ध हैं; नित्य-मुक्त आत्मा को नया मोक्ष प्राप्त नहीं करना पड़ता। इसका अर्थ नैतिक कर्तव्य छोड़ना नहीं है: आत्मनिष्ठा दृढ़ होने तक धर्म और अनुशासित जीवन मन को इस ज्ञान के योग्य बनाते हैं।',
        'जब राग या द्वेष उठे, उसे दबाए बिना मन ही मन पहचानिए—“यह जाना जा रहा है।” उसे आत्मा मत मानिए। उस वृत्ति के पहले, उसके रहते और उसके बाद क्या अपरिवर्तित रहता है?',
        'मेरे राग-द्वेष, लोभ-मोह, मद या मात्सर्य नहीं हैं; मैं धर्म, अर्थ, काम और मोक्ष भी नहीं हूँ। मैं चिदानन्दस्वरूप शिव हूँ।',
        hiSource,
      ),
      ne: translation(
        'राग र द्वेष मेरा होइनन्; लोभ र मोह मेरा होइनन्। मद मेरो होइन, न ईर्ष्याको भाव। म धर्म, अर्थ, काम वा मोक्षबाट पनि परिभाषित हुँदिनँ। मेरो स्वरूप चैतन्य र आनन्द हो—म शिव हुँ, म शिव हुँ।',
        'राग, द्वेष, लोभ, मोह, मद र मात्सर्य मनका वृत्ति हुन्, चैतन्यका गुण होइनन्। त्यसैगरी धर्म, अर्थ, काम र मोक्ष—चार पुरुषार्थ—व्यवहार-जगत्को व्यक्तिसँग सम्बन्धित छन्; नित्यमुक्त आत्माले नयाँ मुक्ति पाउनुपर्दैन। यसको अर्थ नैतिक कर्तव्य छोड्नु होइन: आत्मनिष्ठा दृढ नहुँदासम्म धर्म र अनुशासित जीवनले मनलाई यो ज्ञान ग्रहण गर्न योग्य बनाउँछन्।',
        'राग वा द्वेष उठ्दा त्यसलाई नदबाई मनमनै चिन्नुहोस्—“यो जानिँदै छ।” त्यसलाई आत्मा नठान्नुहोस्। त्यो वृत्ति आउनुअघि, रहँदा र गएपछि के अपरिवर्तित रहन्छ?',
        'मेरा राग-द्वेष, लोभ-मोह, मद वा मात्सर्य छैनन्; म धर्म, अर्थ, काम र मोक्ष पनि होइनँ। म चिदानन्दस्वरूप शिव हुँ।',
        neSource,
      ),
    },
    wordMeanings: {
      hi: ['द्वेष और आसक्ति', 'लोभ और मोह', 'मद या अहंभाव', 'ईर्ष्या या दूसरों की उन्नति से असहिष्णुता', 'धर्म या कर्तव्य', 'अर्थ या समृद्धि', 'काम या इच्छा-सुख', 'मोक्ष या मुक्ति', 'चैतन्य और आनन्दस्वरूप', 'मैं शिव हूँ'],
      ne: ['द्वेष र आसक्ति', 'लोभ र मोह', 'मद वा घमण्ड', 'ईर्ष्या वा अरूको उन्नतिप्रतिको असहिष्णुता', 'धर्म वा कर्तव्य', 'अर्थ वा समृद्धि', 'काम वा इच्छासुख', 'मोक्ष वा मुक्ति', 'चैतन्य र आनन्दस्वरूप', 'म शिव हुँ'],
    },
  },
  nirvana_shatkam_4: {
    sanskritVerse: 'न पुण्यं न पापं न सौख्यं न दुःखं\nन मन्त्रो न तीर्थो न वेदा न यज्ञः ।\nअहं भोजनं नैव भोज्यं न भोक्ता\nचिदानन्दरूपः शिवोऽहं शिवोऽहम् ॥४॥',
    transliteration: "na puṇyaṁ na pāpaṁ na saukhyaṁ na duḥkhaṁ\nna mantro na tīrtho na vedā na yajñaḥ |\nahaṁ bhojanaṁ naiva bhojyaṁ na bhoktā\ncid-ānanda-rūpaḥ śivo'haṁ śivo'ham ||4||",
    anvaya: "ahaṁ puṇyaṁ na, pāpaṁ na, saukhyaṁ na, duḥkhaṁ na; mantraḥ na, tīrthaḥ na, vedāḥ na, yajñaḥ na; bhojanam na eva, bhojyam na, bhoktā na; cid-ānanda-rūpaḥ śivaḥ aham.",
    asItIsMeaning: 'I am neither merit nor demerit, neither pleasure nor pain; neither mantra, pilgrimage, Vedas, nor sacrifice. I am neither the act of eating, the food, nor the eater. My nature is consciousness and fullness: I am Śiva, I am Śiva.',
    vedanticExplanation: 'Merit and demerit, pleasure and pain, and religious disciplines operate within experience and have practical value, but they do not qualify the witnessing Self. The eating image presents the experiential triad: action, object, and agent. All three are revealed together in awareness. Non-dual knowledge does not disparage scripture or practice; it understands them as means whose work is complete when the ever-present Self is recognized.',
    contemplationQuestion: 'During one mouthful of food, distinguish the act of eating, what is eaten, and the sense “I am the eater.” All three are simultaneously known. Rest as that knowing presence without turning it into a fourth object.',
    wordBreakdown: [
      {sanskritWord:'पुण्यम्',transliteration:'puṇyam',grammaticalRole:'प्रथमा एकवचनम्, नपुंसकलिंगम्',directMeaning:'merit; the favorable result of action'},
      {sanskritWord:'पापम्',transliteration:'pāpam',grammaticalRole:'प्रथमा एकवचनम्, नपुंसकलिंगम्',directMeaning:'demerit; the unfavorable result of action'},
      {sanskritWord:'सौख्यम्',transliteration:'saukhyam',grammaticalRole:'प्रथमा एकवचनम्, नपुंसकलिंगम्',directMeaning:'pleasure or ease'},
      {sanskritWord:'दुःखम्',transliteration:'duḥkham',grammaticalRole:'प्रथमा एकवचनम्, नपुंसकलिंगम्',directMeaning:'pain or sorrow'},
      {sanskritWord:'मन्त्रः',transliteration:'mantraḥ',grammaticalRole:'प्रथमा एकवचनम्, पुल्लिंगम्',directMeaning:'sacred formula or chant'},
      {sanskritWord:'तीर्थः',transliteration:'tīrthaḥ',grammaticalRole:'प्रथमा एकवचनम्, पुल्लिंगम्',directMeaning:'sacred crossing-place or pilgrimage'},
      {sanskritWord:'वेदाः',transliteration:'vedāḥ',grammaticalRole:'प्रथमा बहुवचनम्, पुल्लिंगम्',directMeaning:'the Vedas'},
      {sanskritWord:'यज्ञः',transliteration:'yajñaḥ',grammaticalRole:'प्रथमा एकवचनम्, पुल्लिंगम्',directMeaning:'sacrifice or sacred offering'},
      {sanskritWord:'भोजनम्',transliteration:'bhojanam',grammaticalRole:'प्रथमा एकवचनम्',directMeaning:'the act of eating'},
      {sanskritWord:'भोज्यम्',transliteration:'bhojyam',grammaticalRole:'प्रथमा एकवचनम्',directMeaning:'what is to be eaten; food'},
      {sanskritWord:'भोक्ता',transliteration:'bhoktā',grammaticalRole:'प्रथमा एकवचनम्',directMeaning:'the eater or experiencer'},
      {sanskritWord:'चिदानन्दरूपः',transliteration:'cidānandarūpaḥ',grammaticalRole:'बहुव्रीहिः',directMeaning:'whose nature is consciousness and fullness'},
      {sanskritWord:'शिवोऽहम्',transliteration:"śivo'ham",grammaticalRole:'शिवः + अहम्',directMeaning:'I am Śiva, the auspicious non-dual reality'},
    ],
    translations: {
      hi: translation(
        'मैं न पुण्य हूँ, न पाप; न सुख, न दुःख। मैं न मन्त्र हूँ, न तीर्थ, न वेद, न यज्ञ। मैं न भोजन करने की क्रिया हूँ, न खाया जाने वाला अन्न, न खाने वाला। मेरा स्वरूप चैतन्य और आनन्द है—मैं शिव हूँ, मैं शिव हूँ।',
        'पुण्य-पाप, सुख-दुःख और धार्मिक साधन अनुभव-जगत् में कार्य करते हैं और उनका व्यावहारिक महत्त्व है, पर वे साक्षी आत्मा के गुण नहीं। भोजन का उदाहरण अनुभव की त्रिपुटी दिखाता है—क्रिया, विषय और कर्ता। तीनों एक साथ चैतन्य में प्रकाशित होते हैं। अद्वैत ज्ञान वेद या साधना का तिरस्कार नहीं करता; वह उन्हें ऐसे साधन समझता है जिनका प्रयोजन नित्य उपस्थित आत्मा की पहचान में पूर्ण होता है।',
        'भोजन के एक ग्रास में खाने की क्रिया, खाए जाने वाले अन्न और “मैं खा रहा हूँ” के भाव को अलग-अलग पहचानिए। तीनों एक साथ जाने जाते हैं। उस जानने वाली उपस्थिति में ठहरिए, पर उसे चौथी वस्तु मत बनाइए।',
        'मैं पुण्य-पाप, सुख-दुःख, मन्त्र, तीर्थ, वेद या यज्ञ नहीं हूँ; न खाने की क्रिया, न भोजन, न भोक्ता हूँ। मैं चिदानन्दस्वरूप शिव हूँ।',
        hiSource,
      ),
      ne: translation(
        'म न पुण्य हुँ, न पाप; न सुख, न दुःख। म न मन्त्र हुँ, न तीर्थ, न वेद, न यज्ञ। म न खाने क्रिया हुँ, न खाइने भोजन, न खाने व्यक्ति। मेरो स्वरूप चैतन्य र आनन्द हो—म शिव हुँ, म शिव हुँ।',
        'पुण्य-पाप, सुख-दुःख र धार्मिक साधन अनुभव-जगत्मा काम गर्छन् र तिनको व्यावहारिक महत्त्व छ, तर ती साक्षी आत्माका गुण होइनन्। भोजनको उदाहरणले अनुभवको त्रिपुटी देखाउँछ—क्रिया, विषय र कर्ता। तीनै एकैसाथ चैतन्यमा प्रकाशित हुन्छन्। अद्वैत ज्ञानले वेद वा साधनाको अवहेलना गर्दैन; नित्य उपस्थित आत्माको पहिचान भएपछि प्रयोजन पूरा हुने साधनका रूपमा तिनलाई बुझ्छ।',
        'भोजनको एउटा गाँसमा खाने क्रिया, खाइने वस्तु र “म खाँदै छु” भन्ने भाव छुट्टाछुट्टै चिन्नुहोस्। तीनै एकैसाथ जानिन्छन्। त्यस जान्ने उपस्थितिमा विश्राम गर्नुहोस्, तर त्यसलाई चौथो वस्तु नबनाउनुहोस्।',
        'म पुण्य-पाप, सुख-दुःख, मन्त्र, तीर्थ, वेद वा यज्ञ होइनँ; न खाने क्रिया, न भोजन, न भोक्ता हुँ। म चिदानन्दस्वरूप शिव हुँ।',
        neSource,
      ),
    },
    wordMeanings: {
      hi: ['पुण्य या शुभ कर्मफल', 'पाप या अशुभ कर्मफल', 'सुख', 'दुःख', 'पवित्र मन्त्र', 'तीर्थ या पार लगाने वाला पवित्र स्थान', 'वेद', 'यज्ञ या पवित्र अर्पण', 'खाने की क्रिया', 'खाया जाने वाला भोजन', 'खाने वाला या भोक्ता', 'चैतन्य और आनन्दस्वरूप', 'मैं शिव हूँ'],
      ne: ['पुण्य वा शुभ कर्मफल', 'पाप वा अशुभ कर्मफल', 'सुख', 'दुःख', 'पवित्र मन्त्र', 'तीर्थ वा पार लगाउने पवित्र स्थान', 'वेद', 'यज्ञ वा पवित्र अर्पण', 'खाने क्रिया', 'खाइने भोजन', 'खाने व्यक्ति वा भोक्ता', 'चैतन्य र आनन्दस्वरूप', 'म शिव हुँ'],
    },
  },
  nirvana_shatkam_5: {
    sanskritVerse: 'न मे मृत्युशङ्का न मे जातिभेदः\nपिता नैव मे नैव माता न जन्म ।\nन बन्धुर्न मित्रं गुरुर्नैव शिष्यः\nचिदानन्दरूपः शिवोऽहं शिवोऽहम् ॥५॥',
    transliteration: "na me mṛtyu-śaṅkā na me jāti-bhedaḥ\npitā naiva me naiva mātā na janma |\nna bandhur na mitraṁ gurur naiva śiṣyaḥ\ncid-ānanda-rūpaḥ śivo'haṁ śivo'ham ||5||",
    anvaya: "me mṛtyu-śaṅkā na, jāti-bhedaḥ na; me pitā na eva, mātā na eva, janma na; bandhuḥ na, mitram na, guruḥ na eva, śiṣyaḥ na; cid-ānanda-rūpaḥ śivaḥ aham.",
    asItIsMeaning: 'For me there is no fear of death and no distinction of birth or class. I have no father, no mother, and no birth; no relative, friend, teacher, or disciple. My nature is consciousness and fullness: I am Śiva, I am Śiva.',
    vedanticExplanation: 'Birth, death, ancestry, social identity, and relationships describe the body-person in time. They deserve respect within ordinary life, yet none defines the unborn awareness in which the whole life-story is known. Even teacher and disciple are indispensable roles for instruction, but in the knowledge they reveal, the apparent two are understood as one consciousness.',
    contemplationQuestion: 'Let your name, ancestry, role, age, and relationships arise one at a time in the mind. Each is a known description. Before the next description appears, is bare awareness marked by birth, status, kinship, or mortality?',
    translations: {
      hi: translation(
        'मेरे लिए मृत्यु का भय नहीं है और न जन्म या जाति का भेद। मेरा न पिता है, न माता, न जन्म; न सम्बन्धी, न मित्र, न गुरु, न शिष्य। मेरा स्वरूप चैतन्य और आनन्द है—मैं शिव हूँ, मैं शिव हूँ।',
        'जन्म, मृत्यु, वंश, सामाजिक पहचान और सम्बन्ध समय में स्थित देह-व्यक्ति का वर्णन करते हैं। व्यवहार में उनका सम्मान है, पर वे उस अजन्मा चैतन्य को परिभाषित नहीं करते जिसमें पूरी जीवन-कथा जानी जाती है। शिक्षा के लिए गुरु और शिष्य की भूमिकाएँ अनिवार्य हैं; पर जिस ज्ञान को वे प्रकट करते हैं, उसमें प्रतीत होने वाले दोनों एक चैतन्य ही समझे जाते हैं।',
        'अपना नाम, वंश, भूमिका, आयु और सम्बन्ध एक-एक करके मन में आने दीजिए। प्रत्येक एक जाना हुआ परिचय है। अगला परिचय उठने से पहले क्या मात्र चैतन्य पर जन्म, जाति, सम्बन्ध या मृत्यु की कोई छाप है?',
        'मेरे लिए मृत्यु की शङ्का या जातिभेद नहीं; पिता, माता या जन्म नहीं; बन्धु, मित्र, गुरु या शिष्य नहीं। मैं चिदानन्दस्वरूप शिव हूँ।',
        hiSource,
      ),
      ne: translation(
        'मेरा लागि मृत्युको भय छैन र जन्म वा जातिको भेद पनि छैन। मेरो न पिता छन्, न माता, न जन्म; न नातेदार, न मित्र, न गुरु, न शिष्य। मेरो स्वरूप चैतन्य र आनन्द हो—म शिव हुँ, म शिव हुँ।',
        'जन्म, मृत्यु, वंश, सामाजिक पहिचान र सम्बन्धले समयभित्रको देह-व्यक्तिलाई वर्णन गर्छन्। व्यवहारमा तिनको सम्मान छ, तर सम्पूर्ण जीवनकथा जानिने अजन्मा चैतन्यलाई तिनले परिभाषित गर्दैनन्। शिक्षाका लागि गुरु र शिष्यका भूमिका अनिवार्य छन्; तर तिनले प्रकट गर्ने ज्ञानमा दुईजस्ता देखिने दुवै एउटै चैतन्य हुन्।',
        'आफ्नो नाम, वंश, भूमिका, उमेर र सम्बन्धलाई एक-एक गरी मनमा आउन दिनुहोस्। प्रत्येक जानिएको परिचय हो। अर्को परिचय उठ्नुअघि के केवल चैतन्यमा जन्म, जाति, नाता वा मृत्युको कुनै छाप छ?',
        'मेरा लागि मृत्युको शङ्का वा जातिभेद छैन; पिता, माता वा जन्म छैन; नातेदार, मित्र, गुरु वा शिष्य छैनन्। म चिदानन्दस्वरूप शिव हुँ।',
        neSource,
      ),
    },
    wordMeanings: {
      hi: ['मृत्यु', 'भय या आशंका', 'जाति, जन्म या वर्ग का भेद', 'पिता', 'माता', 'जन्म', 'सम्बन्धी', 'मित्र', 'गुरु', 'शिष्य', 'चैतन्य और आनन्दस्वरूप', 'मैं शिव हूँ'],
      ne: ['मृत्यु', 'भय वा आशङ्का', 'जाति, जन्म वा वर्गको भेद', 'पिता', 'माता', 'जन्म', 'नातेदार', 'मित्र', 'गुरु', 'शिष्य', 'चैतन्य र आनन्दस्वरूप', 'म शिव हुँ'],
    },
  },
  nirvana_shatkam_6: {
    sanskritVerse: 'अहं निर्विकल्पो निराकाररूपः\nविभुत्वाच्च सर्वत्र सर्वेन्द्रियाणाम् ।\nन चासङ्गतं नैव मुक्तिर्न मेयः\nचिदानन्दरूपः शिवोऽहं शिवोऽहम् ॥६॥',
    transliteration: "ahaṁ nirvikalpo nirākāra-rūpaḥ\nvibhutvāc ca sarvatra sarvendriyāṇām |\nna cāsaṅgataṁ naiva muktir na meyaḥ\ncid-ānanda-rūpaḥ śivo'haṁ śivo'ham ||6||",
    anvaya: "ahaṁ nirvikalpaḥ, nirākāra-rūpaḥ; vibhutvāt sarvatra, sarvendriyāṇām [adhiṣṭhānam]; asaṅgatam na ca, muktiḥ na eva, meyaḥ na; cid-ānanda-rūpaḥ śivaḥ aham.",
    asItIsMeaning: 'I am free of division and formless; being all-pervading, I am present everywhere as the basis of every sense. No relation of attachment pertains to me; liberation does not pertain to me, and I am not an object of measurement or knowledge. My nature is consciousness and fullness: I am Śiva, I am Śiva.',
    vedanticExplanation: 'The final verse shifts from negation to recognition. Awareness has no shape, edge, or internal division and is never encountered as an object by a sense or thought. “All-pervading” does not mean a subtle substance spread through space; space itself is known in awareness. Bondage and liberation belong to the mistaken and corrected understanding of the individual, while the Self was never bound.',
    contemplationQuestion: 'Search present experience for an edge, color, age, or location of awareness itself. Every found feature is another known object. Without trying to erase experience, remain as the unobjectifiable knowing in which body, senses, and space appear.',
    translations: {
      hi: translation(
        'मैं भेद-विकल्प से रहित और निराकार हूँ। सर्वव्यापक होने से मैं सर्वत्र, सभी इन्द्रियों के आधाररूप में उपस्थित हूँ। मुझमें आसक्ति का कोई सम्बन्ध नहीं; मेरे लिए मुक्ति नहीं, और मैं मापी या जानी जाने वाली वस्तु नहीं हूँ। मेरा स्वरूप चैतन्य और आनन्द है—मैं शिव हूँ, मैं शिव हूँ।',
        'अन्तिम पद निषेध से पहचान की ओर ले जाता है। चैतन्य का कोई आकार, सीमा या आन्तरिक विभाजन नहीं और वह किसी इन्द्रिय या विचार के सामने वस्तु बनकर नहीं आता। “सर्वव्यापक” का अर्थ अन्तरिक्ष में फैला कोई सूक्ष्म पदार्थ नहीं; स्वयं अन्तरिक्ष भी चैतन्य में जाना जाता है। बन्धन और मुक्ति जीव की भ्रान्त तथा सम्यक् समझ से सम्बद्ध हैं; आत्मा कभी बँधी ही नहीं थी।',
        'अपने वर्तमान अनुभव में स्वयं चैतन्य की कोई सीमा, रंग, आयु या स्थान खोजिए। जो भी मिलता है, वह एक और जानी हुई वस्तु है। अनुभव को मिटाने का प्रयास किए बिना उस अविषयी जानने में ठहरिए जिसमें शरीर, इन्द्रियाँ और आकाश प्रकट हैं।',
        'मैं निर्विकल्प और निराकार हूँ; सर्वव्यापक होने से सर्वत्र सभी इन्द्रियों का आधार हूँ। मेरा आसक्ति से सम्बन्ध नहीं, मेरे लिए मुक्ति नहीं, और मैं ज्ञेय वस्तु नहीं हूँ। मैं चिदानन्दस्वरूप शिव हूँ।',
        hiSource,
      ),
      ne: translation(
        'म भेद-विकल्परहित र निराकार छु। सर्वव्यापक भएकाले म सर्वत्र, सबै इन्द्रियका आधारका रूपमा उपस्थित छु। ममा आसक्तिको कुनै सम्बन्ध लाग्दैन; मेरा लागि मुक्ति छैन, र म नापिने वा जानिने वस्तु होइनँ। मेरो स्वरूप चैतन्य र आनन्द हो—म शिव हुँ, म शिव हुँ।',
        'अन्तिम पदले निषेधबाट पहिचानतर्फ लैजान्छ। चैतन्यको कुनै आकार, किनारा वा भित्री विभाजन छैन, र त्यो कुनै इन्द्रिय वा विचारका सामु वस्तु बनेर आउँदैन। “सर्वव्यापक” भन्नाले आकाशमा फैलिएको कुनै सूक्ष्म पदार्थ होइन; आकाश स्वयं पनि चैतन्यमा जानिन्छ। बन्धन र मुक्ति जीवको भ्रमित र सही बुझाइसँग सम्बन्धित छन्; आत्मा कहिल्यै बाँधिएको थिएन।',
        'अहिलेको अनुभवमा चैतन्य स्वयंको कुनै किनारा, रङ, उमेर वा स्थान खोज्नुहोस्। जे भेटिन्छ, त्यो अर्को जानिएको वस्तु हो। अनुभव मेटाउने प्रयास नगरी शरीर, इन्द्रिय र आकाश प्रकट हुने अविषयी जान्ने उपस्थितिमा विश्राम गर्नुहोस्।',
        'म निर्विकल्प र निराकार छु; सर्वव्यापक भएकाले सर्वत्र सबै इन्द्रियको आधार छु। मेरो आसक्तिसँग सम्बन्ध छैन, मेरा लागि मुक्ति छैन, र म ज्ञेय वस्तु होइनँ। म चिदानन्दस्वरूप शिव हुँ।',
        neSource,
      ),
    },
    wordMeanings: {
      hi: ['मैं—अन्तर्मुख आत्मा', 'भेद-विकल्प और मानसिक विभाजन से रहित', 'निराकार और सीमा-रहित', 'सर्वव्यापक होने के कारण', 'और', 'सर्वत्र', 'सभी इन्द्रियों का आधार और प्रकाशक', 'आसक्ति का सम्बन्ध नहीं', 'मुक्ति भी नहीं', 'मापी या जानी जाने वाली वस्तु नहीं', 'चैतन्य और आनन्दस्वरूप', 'मैं शिव हूँ'],
      ne: ['म—अन्तर्मुख आत्मा', 'भेद-विकल्प र मानसिक विभाजनरहित', 'निराकार र सीमारहित', 'सर्वव्यापक भएकाले', 'र', 'सर्वत्र', 'सबै इन्द्रियको आधार र प्रकाशक', 'आसक्तिको सम्बन्ध छैन', 'मुक्ति पनि छैन', 'नापिने वा जानिने वस्तु होइन', 'चैतन्य र आनन्दस्वरूप', 'म शिव हुँ'],
    },
  },
};
