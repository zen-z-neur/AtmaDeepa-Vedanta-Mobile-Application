'use strict';

/**
 * Fetch canonical Sanskrit staging material from the exact Wikisource pages
 * named in scripture_inventory.json. This script never edits the app fixture
 * and never marks translations reviewed. Its output is evidence for the
 * human/editorial curation step, not publishable content by itself.
 */

const fs = require('node:fs');
const path = require('node:path');

const root = path.join(__dirname, '..');
const inventory = JSON.parse(
  fs.readFileSync(path.join(root, 'scripture_inventory.json'), 'utf8'),
);
const outputDir = path.join(root, 'artifacts', 'sanskrit_sources');
const pinnedSourceRevisions = new Map([['mandukya', 414993]]);
const fourOrdinals = ['प्रथमः', 'द्वितीयः', 'तृतीयः', 'चतुर्थः'];
const brahmaSutraPageTitles = fourOrdinals.flatMap(adhyaya =>
  fourOrdinals.map(
    pada => `ब्रह्मसूत्रम्/${adhyaya} अध्यायः/${pada} पादः`,
  ),
);
const devanagariChapterDigits = [...'१२३४५६७८'];
const chandogyaPageTitles = devanagariChapterDigits.map(
  number => `छान्दोग्योपनिषद्/अध्यायः ${number}`,
);
const brihadaranyakaPageTitles = [
  'बृहदारण्यक उपनिषद् 1a',
  ...[2, 3, 4, 5, 6].map(number => `बृहदारण्यक उपनिषद् ${number}p`),
];
const brahmaSutraAdvaitaWitnessUrl =
  'https://www.swami-krishnananda.org/bs_0/Brahma.Sutra.Slokas.html';
const vivekachudamaniWitnessUrl =
  'https://www.shlokam.org/text/vivekachudamani.htm';
const brihadaranyakaComparisonUrls = [1, 2, 3, 4, 5, 6].map(
  number => `https://adiveda.in/reading/upanishad/brihadaranyaka-upanishad-adhyaya-${number}/`,
);
const taittiriyaBhriguWitnessUrl =
  'https://vedicheritage.gov.in/upanishads/taittiriya-upanishadsbhighu-valli/';
const prashnaVedicHeritageWitnessUrl =
  'https://vedicheritage.gov.in/hi/upanishads/prashnopanishad/';
const prashnaSringeriCollationUrl =
  'https://www.upasanayoga.org/PrasU.htm';
const shvetashvataraGretilWitnessUrl =
  'https://gretil.sub.uni-goettingen.de/gretil/1_sanskr/1_veda/4_upa/svetu_au.htm';
const shvetashvataraSanskritDocumentsWitnessUrl =
  'https://sanskritdocuments.org/doc_upanishhat/shveta.html';
const shvetashvataraUpasanaWitnessUrl =
  'https://www.upasanayoga.org/SvetU.htm';
const shvetashvataraVedicHeritageWitnessUrl =
  'https://vedicheritage.gov.in/upanishads/shwetashwataropanishad/';
const shvetashvataraTranscriptionCorrections = [
  ['पञ्चयोन्युग्रवक्त्रां', 'पञ्चयोन्युग्रवक्रां'],
  ['क्लेशेर्जन्म', 'क्लेशैर्जन्म'],
  ['मूर्तिनर्दृश्यते', 'मूर्तिर्न दृश्यते'],
  ['पश्यन्निगूढवत्', 'पश्येन्निगूढवत्'],
  ['ब्रह्मॊपनिषत्', 'ब्रह्मोपनिषत्'],
  ['देवॊऽग्नौ', 'देवोऽग्नौ'],
  ['या ते रुद्रा शिवा', 'या ते रुद्र शिवा'],
  ['यामिषुं गिरिशतं हस्ते', 'यामिषुं गिरिशन्त हस्ते'],
  ['त्वं स्त्री पुमानसि', 'त्वं स्त्री त्वं पुमानसि'],
  ['तस्यवयवभूतैस्तु', 'तस्यावयवभूतैस्तु'],
  ['क्षरं त्वविद्यां ह्यमृतं', 'क्षरं त्वविद्या ह्यमृतं'],
  ['यद्यच्छरीरमादत्ते तेने तेने', 'यद्यच्छरीरमादत्ते तेन तेन'],
  ['निष्क्रियंशान्तं', 'निष्क्रियं शान्तं'],
  ['परंसेतुं', 'परं सेतुं'],
  ['दग्धेन्दनमिवानलम्', 'दग्धेन्धनमिवानलम्'],
];
const prashnaTwoFour = [
  'सोऽभिमानादूर्ध्वमुत्क्रामत इव तस्मिन्नुत्क्रामत्यथेतरे सर्व एवोत्क्रामन्ते तस्मिंश्च प्रतिष्ठमाने सर्व एव प्रतिष्ठन्ते ।',
  'तद्यथा मक्षिका मधुकरराजानमुत्क्रामन्तं सर्वा एवोत्क्रमन्ते तस्मिंश्च प्रतिष्ठमाने सर्वा एव प्रातिष्टन्त एवं वाङ्मनश्चक्षुः श्रोत्रं च ते प्रीताः प्राणं स्तुन्वन्ति ॥ ४ ॥',
].join('\n');
const prashnaQuestionThree = new Map([
  [1, 'अथ हैनं कौशल्यश्चाश्वलायनः पप्रच्छ । भगवन् कुत एष प्राणो जायते कथमायात्यस्मिञ्शरीर आत्मानं वा प्रविभज्य कथं प्रातिष्ठते केनोत्क्रमते कथं बाह्यमभिधत्ते कथमध्यात्ममिति ॥ १ ॥'],
  [2, 'तस्मै स होवाचातिप्रश्नान् पृच्छसि ब्रह्मिष्ठोऽसीति तस्मात्तेऽहं ब्रवीमि ॥ २ ॥'],
  [3, 'आत्मन एष प्राणो जायते । यथैषा पुरुषे छायैतस्मिन्नेतदाततं मनोकृतेनायात्यस्मिञ्शरीरे ॥ ३ ॥'],
  [4, 'यथा सम्राडेवाधिकृतान् विनियुङ्क्ते । एतान् ग्रामान् एतान् ग्रामानधितिष्ठस्वेत्येवमेवैष प्राण इतरान् प्राणान् पृथक्पृथगेव संनिधत्ते ॥ ४ ॥'],
  [5, 'पायूपस्थेऽपानं चक्षुःश्रोत्रे मुखनासिकाभ्यां प्राणः स्वयं प्रातिष्ठते मध्ये तु समानः । एष ह्येतद्धुतमन्नं समं नयति तस्मादेताः सप्तार्चिषो भवन्ति ॥ ५ ॥'],
  [6, 'हृदि ह्येष आत्मा । अत्रैतदेकशतं नाडीनां तासां शतं शतमेकैकस्या द्वासप्ततिर्द्वासप्ततिः प्रतिशाखानाडीसहस्राणि भवन्त्यासु व्यानश्चरति ॥ ६ ॥'],
  [7, 'अथैकयोर्ध्व उदानः पुण्येन पुण्यं लोकं नयति पापेन पापमुभाभ्यामेव मनुष्यलोकम् ॥ ७ ॥'],
  [8, 'आदित्यो ह वै बाह्यः प्राण उदयत्येष ह्येनं चाक्षुषं प्राणमनुगृह्णानः । पृथिव्यां या देवता सैषा पुरुषस्यापानमवष्टभ्यान्तरा यदाकाशः स समानो वायुर्व्यानः ॥ ८ ॥'],
  [9, 'तेजो ह वाव उदानस्तस्मादुपशान्ततेजाः पुनर्भवमिन्द्रियैर्मनसि सम्पद्यमानैः ॥ ९ ॥'],
  [10, 'यच्चित्तस्तेनैष प्राणमायाति । प्राणस्तेजसा युक्तः सहात्मना यथासङ्कल्पितं लोकं नयति ॥ १० ॥'],
  [11, 'य एवं विद्वान् प्राणं वेद न हास्य प्रजा हीयतेऽमृतो भवति तदेषः श्लोकः ॥ ११ ॥'],
  [12, 'उत्पत्तिमायतिं स्थानं विभुत्वं चैव पञ्चधा । अध्यात्मं चैव प्राणस्य विज्ञायामृतमश्नुते विज्ञायामृतमश्नुत इति ॥ १२ ॥'],
]);
const prashnaQuestionFour = new Map([
  [1, 'अथ हैनं सौर्यायणी गार्ग्यः पप्रच्छ । भगवन्नेतस्मिन् पुरुषे कानि स्वपन्ति कान्यस्मिञ्जाग्रति कतर एष देवः स्वप्नान् पश्यति कस्यैतत्सुखं भवति कस्मिन्नु सर्वे संप्रतिष्ठिता भवन्तीति ॥ १ ॥'],
  [2, 'तस्मै स होवाच । यथा गार्ग्य मरीचयोऽर्कस्यास्तं गच्छतः सर्वा एतस्मिंस्तेजोमण्डल एकीभवन्ति ताः पुनः पुनरुदयतः प्रचरन्त्येवं ह वै तत्सर्वं परे देवे मनस्येकीभवति । तेन तर्ह्येष पुरुषो न शृणोति न पश्यति न जिघ्रति न रसयते न स्पृशते नाभिवदते नादत्ते नानन्दयते न विसृजते नेयायते स्वपितीत्याचक्षते ॥ २ ॥'],
  [3, 'प्राणाग्नय एवैतस्मिन् पुरे जाग्रति । गार्हपत्यो ह वा एषोऽपानो व्यानोऽन्वाहार्यपचनो यद्गार्हपत्यात् प्रणीयते प्रणयनादाहवनीयः प्राणः ॥ ३ ॥'],
  [4, 'यदुच्छ्वासनिःश्वासावेतावाहुती समं नयतीति स समानः । मनो ह वाव यजमानः । इष्टफलमेवोदानः । स एनं यजमानमहरहर्ब्रह्म गमयति ॥ ४ ॥'],
  [5, 'अत्रैष देवः स्वप्ने महिमानमनुभवति । यद्दृष्टं दृष्टमनुपश्यति श्रुतं श्रुतमेवार्थमनुशृणोति देशदिगन्तरैश्च प्रत्यनुभूतं पुनः पुनः प्रत्यनुभवति दृष्टं चादृष्टं च श्रुतं चाश्रुतं चानुभूतं चाननुभूतं च सच्चासच्च सर्वं पश्यति सर्वः पश्यति ॥ ५ ॥'],
  [6, 'स यदा तेजसाभिभूतो भवति । अत्रैष देवः स्वप्नान्न पश्यत्यथैतदस्मिञ्शरीर एतत्सुखं भवति ॥ ६ ॥'],
  [7, 'स यथा सोम्य वयांसि वासोवृक्षं संप्रतिष्ठन्त एवं ह वै तत्सर्वं पर आत्मनि संप्रतिष्ठते ॥ ७ ॥'],
  [8, 'पृथिवी च पृथिवीमात्रा चापश्चापोमात्रा च तेजश्च तेजोमात्रा च वायुश्च वायुमात्रा चाकाशश्चाकाशमात्रा च चक्षुश्च द्रष्टव्यं च श्रोत्रं च श्रोतव्यं च घ्राणं च घ्रातव्यं च रसश्च रसयितव्यं च त्वक्च स्पर्शयितव्यं च वाक्च वक्तव्यं च हस्तौ चादातव्यं चोपस्थश्चानन्दयितव्यं च पायुश्च विसर्जयितव्यं च पादौ च गन्तव्यं च मनश्च मन्तव्यं च बुद्धिश्च बोद्धव्यं चाहङ्कारश्चाहङ्कर्तव्यं च चित्तं च चेतयितव्यं च तेजश्च विद्योतयितव्यं च प्राणश्च विधारयितव्यं च ॥ ८ ॥'],
  [9, 'एष हि द्रष्टा स्प्रष्टा श्रोता घ्राता रसयिता मन्ता बोद्धा कर्ता विज्ञानात्मा पुरुषः । स परेऽक्षर आत्मनि संप्रतिष्ठते ॥ ९ ॥'],
  [10, 'परमेवाक्षरं प्रतिपद्यते स यो ह वै तदच्छायमशरीरमलोहितं शुभ्रमक्षरं वेदयते यस्तु सोम्य । स सर्वज्ञः सर्वो भवति तदेष श्लोकः ॥ १० ॥'],
  [11, 'विज्ञानात्मा सह देवैश्च सर्वैः प्राणा भूतानि संप्रतिष्ठन्ति यत्र । तदक्षरं वेदयते यस्तु सोम्य स सर्वज्ञः सर्वमेवाविवेशेति ॥ ११ ॥'],
]);
const prashnaQuestionFive = new Map([
  [1, 'अथ हैनं शैब्यः सत्यकामः पप्रच्छ । स यो ह वै तद्भगवन्मनुष्येषु प्रायणान्तमोङ्कारमभिध्यायीत कतमं वाव स तेन लोकं जयतीति ॥ १ ॥'],
  [2, 'तस्मै स होवाच । एतद्वै सत्यकाम परं चापरं च ब्रह्म यदोङ्कारः । तस्माद्विद्वानेतेनैवायतनेनैकतरमन्वेति ॥ २ ॥'],
  [3, 'स यद्येकमात्रमभिध्यायीत स तेनैव संवेदितस्तूर्णमेव जगत्यामभिसंपद्यते । तमृचो मनुष्यलोकमुपनयन्ते स तत्र तपसा ब्रह्मचर्येण श्रद्धया संपन्नो महिमानमनुभवति ॥ ३ ॥'],
  [4, 'अथ यदि द्विमात्रेण मनसि संपद्यते सोऽन्तरिक्षं यजुर्भिरुन्नीयते सोमलोकम् । स सोमलोके विभूतिमनुभूय पुनरावर्तते ॥ ४ ॥'],
  [5, 'यः पुनरेतं त्रिमात्रेणोमित्येतेनैवाक्षरेण परं पुरुषमभिध्यायीत स तेजसि सूर्ये संपन्नः । यथा पादोदरस्त्वचा विनिर्मुच्यत एवं ह वै स पाप्मना विनिर्मुक्तः स सामभिरुन्नीयते ब्रह्मलोकं स एतस्माज्जीवघनात्परात्परं पुरिशयं पुरुषमीक्षते । तदेतौ श्लोकौ भवतः ॥ ५ ॥'],
  [6, 'तिस्रो मात्रा मृत्युमत्यः प्रयुक्ता अन्योन्यसक्ता अनविप्रयुक्ताः । क्रियासु बाह्याभ्यन्तरमध्यमासु सम्यक्प्रयुक्तासु न कम्पते ज्ञः ॥ ६ ॥'],
  [7, 'ऋग्भिरेतं यजुर्भिरन्तरिक्षं सामभिर्यत्तत्कवयो वेदयन्ते । तमोङ्कारेणैवायतनेनान्वेति विद्वान् यत्तच्छान्तमजरममृतमभयं परं चेति ॥ ७ ॥'],
]);
const prashnaQuestionSix = new Map([
  [1, 'अथ हैनं सुकेशा भारद्वाजः पप्रच्छ । भगवन् हिरण्यनाभः कौसल्यो राजपुत्रो मामुपेत्यैतं प्रश्नमपृच्छत षोडशकलं भारद्वाज पुरुषं वेत्थ । तमहं कुमारमब्रुवं नाहमिमं वेद यद्यहमिममवेदिषं कथं ते नावक्ष्यमिति । समूलो वा एष परिशुष्यति योऽनृतमभिवदति तस्मान्नार्हाम्यनृतं वक्तुम् । स तूष्णीं रथमारुह्य प्रवव्राज । तं त्वा पृच्छामि क्वासौ पुरुष इति ॥ १ ॥'],
  [2, 'तस्मै स होवाच । इहैवान्तःशरीरे सोम्य स पुरुषो यस्मिन्नेताः षोडश कलाः प्रभवन्तीति ॥ २ ॥'],
  [3, 'स ईक्षाञ्चक्रे । कस्मिन्नहमुत्क्रान्त उत्क्रान्तो भविष्यामि कस्मिन्वा प्रतिष्ठिते प्रतिष्ठास्यामीति ॥ ३ ॥'],
  [4, 'स प्राणमसृजत प्राणाच्छ्रद्धां खं वायुर्ज्योतिरापः पृथिवीन्द्रियं मनः । अन्नमन्नाद्वीर्यं तपो मन्त्राः कर्म लोका लोकेषु च नाम च ॥ ४ ॥'],
  [5, 'स यथेमा नद्यः स्यन्दमानाः समुद्रायणाः समुद्रं प्राप्यास्तं गच्छन्ति भिद्येते तासां नामरूपे समुद्र इत्येवं प्रोच्यते । एवमेवास्य परिद्रष्टुरिमाः षोडश कलाः पुरुषायणाः पुरुषं प्राप्यास्तं गच्छन्ति भिद्येते चासां नामरूपे पुरुष इत्येवं प्रोच्यते स एषोऽकलोऽमृतो भवति तदेष श्लोकः ॥ ५ ॥'],
  [6, 'अरा इव रथनाभौ कला यस्मिन् प्रतिष्ठिताः । तं वेद्यं पुरुषं वेद यथा मा वो मृत्युः परिव्यथा इति ॥ ६ ॥'],
  [7, 'तान् होवाचैतावदेवाहमेतत्परं ब्रह्म वेद नातः परमस्तीति ॥ ७ ॥'],
  [8, 'ते तमर्चयन्तस्त्वं हि नः पिता योऽस्माकमविद्यायाः परं पारं तारयसीति । नमः परमऋषिभ्यो नमः परमऋषिभ्यः ॥ ८ ॥'],
]);
const taittiriyaThreeTen = [
  'न कञ्चन वसतौ प्रत्याचक्षीत । तद्व्रतम् । तस्माद्यया कया च विधया बह्वन्नं प्राप्नुयात् । अराध्यस्मा अन्नमित्याचक्षते ।',
  'एतद्वै मुखतोऽन्नँराद्धम् । मुखतोऽस्मा अन्नँराध्यते । एतद्वै मध्यतोऽन्नँराद्धम् । मध्यतोऽस्मा अन्नँराध्यते । एतद्वा अन्ततोऽन्नँराद्धम् । अन्ततोऽस्मा अन्नँराध्यते ॥ १ ॥',
  'य एवं वेद । क्षेम इति वाचि । योगक्षेम इति प्राणापानयोः । कर्मेति हस्तयोः । गतिरिति पादयोः । विमुक्तिरिति पायौ । इति मानुषीः समाज्ञाः । अथ दैवीः । तृप्तिरिति वृष्टौ । बलमिति विद्युति ॥ २ ॥',
  'यश इति पशुषु । ज्योतिरिति नक्षत्रेषु । प्रजातिरमृतमानन्द इत्युपस्थे । सर्वमित्याकाशे । तत्प्रतिष्ठेत्युपासीत । प्रतिष्ठावान्भवति । तन्मह इत्युपासीत । महान्भवति । तन्मन इत्युपासीत । मानवान्भवति ॥ ३ ॥',
  'तन्नम इत्युपासीत । नम्यन्तेऽस्मै कामाः । तद्ब्रह्मेत्युपासीत । ब्रह्मवान्भवति । तद्ब्रह्मणः परिमर इत्युपासीत । पर्येणं म्रियन्ते द्विषन्तः सपत्नाः । परि येऽप्रिया भ्रातृव्याः । स यश्चायं पुरुषे । यश्चासावादित्ये । स एकः ॥ ४ ॥',
  'स य एवंवित् । अस्माल्लोकात्प्रेत्य । एतमन्नमयमात्मानमुपसङ्क्रम्य । एतं प्राणमयमात्मानमुपसङ्क्रम्य । एतं मनोमयमात्मानमुपसङ्क्रम्य । एतं विज्ञानमयमात्मानमुपसङ्क्रम्य । एतमानन्दमयमात्मानमुपसङ्क्रम्य । इमाँल्लोकान्कामान्नी कामरूप्यनुसञ्चरन् । एतत्साम गायन्नास्ते । हा३वु हा३वु हा३वु ॥ ५ ॥',
  'अहमन्नमहमन्नमहमन्नम् । अहमन्नादोऽहमन्नादोऽहमन्नादः । अहँश्लोककृदहँश्लोककृदहँश्लोककृत् । अहमस्मि प्रथमजा ऋतस्य । पूर्वं देवेभ्योऽमृतस्य नाभायि । यो मा ददाति स इदेव मावाः । अहमन्नमन्नमदन्तमद्मि । अहं विश्वं भुवनमभ्यभवाम् । सुवर्न ज्योतीः । य एवं वेद । इत्युपनिषत् ॥ ६ ॥',
].join('\n');

const simpleVerseTexts = new Set([
  'isha',
  'mandukya',
  'kena',
  'mundaka',
  'aitareya',
  'ashtavakra_gita',
  'avadhuta_gita',
  'atmabodha',
  'aparokshanubhuti',
  'drik_drishya_viveka',
  'vivekachudamani',
  'nirvana_shatkam',
  'bhaja_govindam',
  'kaivalya',
  'tattvabodha',
]);
const multipartVerseTexts = new Set([
  'gita',
  'katha',
  'prashna',
  'shvetashvatara',
  'taittiriya',
  'brahma_sutras',
  'chandogya',
  'brihadaranyaka',
]);
const multipartPageTitles = new Map([
  [
    'katha',
    [
      'कठोपनिषत्/प्रथमोध्यायः/प्रथमवल्ली',
      'कठोपनिषत्/प्रथमोध्यायः/द्वितीयवल्ली',
      'कठोपनिषत्/प्रथमोध्यायः/तृतीयवल्ली',
      'कठोपनिषत्/द्वितीयोध्यायः/प्रथमवल्ली',
      'कठोपनिषत्/द्वितीयोध्यायः/द्वितीयवल्ली',
      'कठोपनिषत्/द्वितीयोध्यायः/तृतीयवल्ली',
    ],
  ],
  [
    'prashna',
    [
      'प्रश्नोपनिषत्/प्रथमः प्रश्नः',
      'प्रश्नोपनिषत्/द्वितीयः प्रश्नः',
      'प्रश्नोपनिषत्/तृतीयः प्रश्नः',
      'प्रश्नोपनिषत्/चतुर्थः प्रश्नः',
      'प्रश्नोपनिषत्/पञ्चमः प्रश्नः',
      'प्रश्नोपनिषत्/षष्ठः प्रश्नः',
    ],
  ],
  [
    'taittiriya',
    [
      'तैत्तिरीयोपनिषदत्/शिक्षावल्ली',
      'तैत्तिरीयोपनिषदत्/ब्रह्मानन्दवल्ली',
      'तैत्तिरीयोपनिषदत्/भृगुवल्ली',
    ],
  ],
  ['brahma_sutras', brahmaSutraPageTitles],
  ['chandogya', chandogyaPageTitles],
  ['brihadaranyaka', brihadaranyakaPageTitles],
]);
const sourceNotes = new Map([
  [
    'katha',
    [
      'The first valli prints mantra 3 with an incomplete closing delimiter; the artifact preserves that source punctuation while retaining the identifiable address.',
      'The closing peace invocation on the sixth valli page is numbered 19 in the source UI but is paratext, so it is excluded from the canonical 29+25+17+15+15+18 mantra recension.',
    ],
  ],
  [
    'prashna',
    [
      'The cited Wikisource witnesses contain the full text of Prashna 3.4 but omit its printed terminator and number; the staged unit supplies the canonical ॥ ४ ॥ delimiter and records this normalization.',
      'The licensed Wikisource transcription of Prashna 2.4 contains slash artifacts, broken conjuncts, misspellings, and masculine सर्व where the bee simile requires feminine सर्वा. That one passage is normalized to the Government of India Vedic Heritage Portal witness; no translation or commentary is copied.',
      'The Wikisource pages for the third question contain repeated OCR and transcription damage. All twelve passages are collated to the Sanskrit text presented by UpasanaYoga from the Sharada Peetham, Sringeri source; its modern translation and commentary are not copied.',
      'The fourth-question pages likewise contain repeated damaged letters and missing compounds. Its eleven passages are collated to the same Sringeri-derived Sanskrit witness without copying modern explanatory content.',
      'The fifth-question source is substantially intact but contains an editorial line-break hyphen inside अभिध्यायीत and inconsistent word joining. Its seven passages are collated to the same Sanskrit witness for clean canonical text.',
      'The sixth-question source contains several damaged compounds and letters, including सोम्य, यस्मिन्नेताः, and परं पारम्. Its eight passages are collated to the same Sanskrit witness.',
    ],
  ],
  [
    'shvetashvatara',
    [
      'The pinned six-adhyaya Wikisource transcription remains the base witness. Fifteen narrowly scoped defects are normalized only where the corrected reading is supported by the GRETIL text checked against the Limaye-Vadekar printed edition and at least one additional Sanskrit witness.',
      'The normalized passages are 1.5, 1.11, 1.13, 1.14, 1.16, 2.17, 3.5, 3.6, 4.3, 4.10, 5.1, 5.10, and 6.19. The three changes in 6.19 repair word division and the misspelling दग्धेन्दन; no modern translation or commentary is copied.',
      'Substantive or equally meaningful recension variants are preserved from the pinned source rather than silently harmonized. The Government of India Vedic Heritage Portal flipbook was also consulted as a published Sanskrit witness for spot checks.',
    ],
  ],
  [
    'taittiriya',
    [
      'The Brahmananda and Bhrigu source pages append commentary inside anuvaka sections; staging ends each canonical passage at its numbered terminator and excludes that commentary.',
      'The Wikisource Bhriguvalli page places commentary after the first internal section of 3.10, so its generic cutoff truncates that six-section anuvaka. Taittiriya 3.10 is therefore completed from the Government of India Vedic Heritage Portal Bhriguvalli witness.',
      'The Bhrigu page misspells the sixth and tenth headings as अनुवकः; those headings are normalized only for address extraction.',
    ],
  ],
  [
    'mandukya',
    [
      'The reviewed Wikisource title is no longer live, so staging is fetched directly from its immutable revision 414993.',
    ],
  ],
  [
    'brahma_sutras',
    [
      'The licensed Wikisource comparison witness combines ten aphorisms and therefore numbers 545 sutras. The staged corpus follows the required 555-sutra Shankara/Advaita enumeration exposed by the public-domain Sanskrit Sutrapatha comparison witness.',
      'Only the ancient Sanskrit aphorisms and their canonical addresses are read from the comparison witness; Swami Sivananda\'s modern translation and commentary are not copied.',
    ],
  ],
  [
    'chandogya',
    [
      'The source numbers mantras locally inside each khanda. The artifact preserves adhyaya, khanda, and mantra fields while assigning the app a contiguous flattened verseNumber within each adhyaya.',
      'Where the witness has an out-of-sequence printed local number, sourceMantraNumber records it and mantraNumber records the canonical sequential address; no Sanskrit wording is silently supplied.',
      'This witness explicitly yields 631 separately addressed passages. The often-cited 627-mantra total reflects a different grouping convention; the application retains all 631 addressed passages so no Sanskrit content is discarded.',
    ],
  ],
  [
    'brihadaranyaka',
    [
      'The licensed Wikisource plain witness repeats and separates material into 442 records and skips the printed address 3.9.28. The staged corpus follows the standard 435-passage Kanva collation exposed by the comparison witness.',
      'The artifact preserves adhyaya, brahmana, and passage address while assigning a contiguous flattened verseNumber within each adhyaya for the application schema.',
      'Only the ancient Sanskrit passages and canonical divisions are read from the comparison witness; its modern Hindi and English translations, introductions, and commentary are not copied.',
    ],
  ],
  [
    'tattvabodha',
    [
      'Tattvabodha is prose with a deep source outline rather than a stable verse enumeration. The 38 units are an application editorial grouping that preserves the complete source order; sectionStart records the first source outline address in each group.',
      'A literal page-layout artifact (स्मल्ल्स्किप/ह्रुले) is removed during staging. Repeated wording and orthographic readings in the Sanskrit witness were preserved for editorial review.',
      'Editorial review against the SanskritDocuments witness removes one duplicated phrase in the आत्मन् section and normalizes गच्च्हति to गच्छति in the closing karma section.',
    ],
  ],
  [
    'bhaja_govindam',
    [
      'The cited page appends a biographical postscript and repeated refrain as items 32 and 33; the selected popular 31-verse edition ends with गुरुचरणाम्बुज निर्भर भक्तः, so those two page additions are excluded.',
      'The page\'s opening Hare Krishna invocation and its द्वादशमञ्जरिका colophon before verse 13 are paratext and are removed from the staged verses.',
      'Two evident transcription slips in the cited revision are normalized: विहिआ to विहिता in verse 29 and भकतः to भक्तः in verse 31.',
    ],
  ],
  [
    'vivekachudamani',
    [
      'The licensed Wikisource page is corrupt and yields duplicate and missing addresses. The staged corpus therefore follows the standard public-domain 580-verse Sanskrit text exposed by the comparison witness.',
      'Only the ancient Sanskrit verses and their canonical numbers are read from the comparison witness; its modern translation, headings, word meanings, and commentary are not copied.',
    ],
  ],
]);

const tattvabodhaSectionStarts = [
  'introduction',
  '1॥0',
  '1॥1॥1',
  '1॥1॥2',
  '1॥1॥3',
  '1॥1॥3॥4',
  '1॥4',
  '2॥0',
  '3॥0',
  '3॥2',
  '3॥3',
  '4॥0',
  '5॥0',
  '6॥0',
  '6॥1॥1',
  '6॥1॥2',
  '6॥1॥3',
  '7॥0',
  '7॥1॥1',
  '8॥0',
  '9॥0',
  '9॥2',
  '9॥3',
  '9॥5',
  '9॥6',
  '9॥6॥3',
  '10॥0',
  '10॥2',
  '10॥3',
  '10॥5',
  '11॥0',
  '11॥1',
  '11॥2',
  '12॥0',
  '12॥1',
  '12॥2',
  '13॥0',
  '13॥1॥2',
];

const devanagariDigits = new Map(
  [...'०१२३४५६७८९'].map((digit, index) => [digit, String(index)]),
);

const chapterWords = new Map([
  ['प्रथम', 1],
  ['द्वितीय', 2],
  ['तृतीय', 3],
  ['चतुर्थ', 4],
  ['पञ्चम', 5],
  ['षष्ठ', 6],
  ['सप्तम', 7],
  ['अष्टम', 8],
  ['नवम', 9],
  ['दशम', 10],
  ['एकादश', 11],
  ['द्वादश', 12],
  ['त्रयोदश', 13],
  ['चतुर्दश', 14],
  ['पञ्चदश', 15],
  ['षोडश', 16],
  ['सप्तदश', 17],
  ['अष्टादश', 18],
  ['एकोनविंश', 19],
  ['विंश', 20],
]);

function asciiDigits(value) {
  return [...value].map(char => devanagariDigits.get(char) || char).join('');
}

function titleFromUrl(url) {
  return decodeURIComponent(new URL(url).pathname.replace(/^\/wiki\//, ''));
}

function cleanWikitext(value) {
  return value
    .replace(/\r/g, '')
    .replace(/&nbsp;|\u00a0/g, ' ')
    .replace(/<!--[^]*?-->/g, '')
    .replace(/<ref\b[^>]*>[^]*?<\/ref>|<ref\b[^>]*\/>/gi, '')
    .replace(/<inputbox\b[^>]*>[^]*?<\/inputbox>/gi, '')
    .replace(/<\/?(?:poem|div|span|center|small|big|br)\b[^>]*>/gi, '\n')
    .replace(/\{\{[^{}]*\}\}/g, '')
    .replace(/\[https?:\/\/\S+\s+([^\]]+)\]/g, '$1')
    .replace(/\[\[(?:[^\]|]*\|)?([^\]]+)\]\]/g, '$1')
    .replace(/'{2,}/g, '')
    .replace(/^:+/gm, '')
    .replace(/[ \t]+\n/g, '\n')
    .replace(/\n{3,}/g, '\n\n')
    .trim();
}

function headingChapter(line, fallback) {
  const wikiHeading = line.match(/^\s*=+\s*(.*?)\s*=+\s*$/)?.[1];
  const proseHeading = /अध्याय/.test(line) ? line : null;
  const heading = wikiHeading || proseHeading;
  if (!heading) return null;
  const numeric = asciiDigits(heading).match(/(?:^|\D)(\d{1,2})(?:\D|$)/);
  if (numeric) return Number(numeric[1]);
  for (const [word, number] of chapterWords) {
    if (heading.includes(word)) return number;
  }
  return fallback;
}

function cleanVerse(buffer) {
  return buffer
    .join('\n')
    .replace(/^\s*=+[^\n]*=+\s*$/gm, '')
    .replace(/^\s*\[[^\n]*सम्पाद्यताम्[^\n]*\]\s*$/gm, '')
    .replace(/^\s*(?:वर्गः|श्रेणी):.*$/gm, '')
    .replace(/\s+$/gm, '')
    .replace(/^\s+/gm, '')
    .replace(/\n{3,}/g, '\n\n')
    .trim();
}

function cleanScriptureVerse(buffer, scriptureId) {
  let verse = cleanVerse(buffer);
  if (scriptureId === 'gita') {
    verse = verse
      .replace(/^\s*(?:ॐ|श्रीपरमात्मने नमः|अथ श्रीमद्भगवद्गीता)\s*$/gm, '')
      .replace(/^\s*[^\n।॥]*ध्यायः\s*$/gm, '')
      .replace(/^\s*\n/gm, '')
      .trim();
  }
  if (scriptureId === 'katha') {
    verse = verse
      .replace(/^\s*ॐ\s*॥\s*अथ कठोपनिषद्\s*॥\s*$/gm, '')
      .replace(/^\s*ॐ सह नाववतु[^\n]*$/gm, '')
      .replace(/^\s*ॐ शान्तिः शान्तिः शान्तिः\s*॥\s*$/gm, '')
      .replace(/^\s*(?:सह नौ भुनक्तु ।|सहवीर्यं करवावहै ।|तेजस्वि नावधीतमस्तु ।|मा विद्विषावहै ॥)\s*$/gm, '')
      .replace(/^\s*\n/gm, '')
      .trim();
  }
  if (scriptureId === 'prashna') {
    verse = verse
      .replace(/^.*?ॐ शान्तिः शान्तिः शान्तिः\s*॥\s*/s, '')
      .replace(/^\s*(?:प्रथम|द्वितीय|तृतीय|चतुर्थ|पञ्चम|षष्ठ)ः प्रश्नः\s*$/gm, '')
      .replace(/^\s*॥[^\n]*प्रश्नः\s*॥\s*$/gm, '')
      .replace(/^\s*\n/gm, '')
      .trim();
  }
  if (scriptureId === 'shvetashvatara') {
    verse = verse
      .replace(/^.*?ॐ शान्तिः शान्तिः शान्तिः\s*॥\s*/s, '')
      .replace(/^\s*(?:\|\||॥)[^\n]*ध्यायः\s*(?:\|\||॥)\s*$/gm, '')
      .replace(/^\s*\n/gm, '')
      .trim();
  }
  if (scriptureId === 'kaivalya') {
    verse = verse
      .replace(/^\s*॥\s*कैवल्योपनिषत्\s*॥\s*$/gm, '')
      .replace(/^\s*ॐ सहनाववतु[^\n]*$/gm, '')
      .replace(/^\s*ॐ शान्तिः शान्तिः शान्तिः\s*(?:\|\||॥)\s*$/gm, '')
      .replace(/^\s*\n/gm, '')
      .trim();
  }
  if (scriptureId === 'mandukya') {
    verse = verse.replace(/^.*?हरिः ओम् ।\s*/s, '').trim();
  }
  if (scriptureId === 'isha') {
    verse = verse.replace(/^.*?(?=ॐ ईशावास्यमिद)/s, '').trim();
  }
  if (scriptureId === 'mundaka') {
    verse = verse
      .replace(/^.*?(?=ॐ ब्रह्मा देवानां प्रथमः)/s, '')
      .replace(/^(?:॥[^\n]*(?:मुण्डकोपनिषदि|मुण्डके)[^\n]*॥\s*)+/u, '')
      .trim();
  }
  if (scriptureId === 'aitareya') {
    verse = verse
      .replace(/^.*?(?=आत्मा वा इदमेक)/s, '')
      .replace(/^(?:॥[^\n]*(?:ऐतरेयोपनिषदि|ऐतरोपनिषदि)[^\n]*॥\s*)+/u, '')
      .trim();
  }
  if (scriptureId === 'atmabodha') {
    verse = verse.replace(/^॥ आत्मबोधः ॥\s*/s, '').trim();
  }
  if (scriptureId === 'nirvana_shatkam') {
    verse = verse.replace(/^निर्वाणषट्कम्\s*/s, '').trim();
  }
  if (scriptureId === 'kaivalya') {
    verse = verse.replace(/^इति प्रथमः खण्डः\s*/u, '').trim();
  }
  if (scriptureId === 'bhaja_govindam') {
    verse = verse
      .replace(/^हरे कृष्ण हरे कृष्ण[^]*?(?=भजगोविन्दं)/, '')
      .replace(/^द्वादशमञ्जरिकाभिरशेषः[^]*?॥\s*१२अ\s*॥\s*/s, '')
      // Correct two evident transcription slips in the cited Wikisource revision.
      // Both normalized readings are also identified in the staged source notes.
      .replace('सर्वत्रैषा विहिआ रीतिः', 'सर्वत्रैषा विहिता रीतिः')
      .replace('गुरुचरणाम्बुज निर्भर भकतः', 'गुरुचरणाम्बुज निर्भर भक्तः')
      .trim();
  }
  return verse;
}

function extractNumberedVerses(wikitext, scriptureId) {
  const text = cleanWikitext(wikitext);
  const lines = text.split('\n');
  const units = [];
  let chapter = 1;
  let inferredChapter = 0;
  let buffer = [];
  const chapterUnitCounts = new Map();

  for (const line of lines) {
    const heading = headingChapter(line, inferredChapter + 1);
    if (heading != null) {
      chapter = heading;
      inferredChapter = Math.max(inferredChapter, chapter);
      buffer = [];
      continue;
    }

    buffer.push(line);
    const prashnaMissingEnding = scriptureId === 'prashna' &&
      chapter === 3 &&
      /पृथगेव सन्निधत्ते\s*$/.test(line);
    if (!line.includes('॥') && !prashnaMissingEnding) continue;
    const normalized = asciiDigits(line);
    const tripleEnding = normalized.match(
      /[।॥]\s*(\d{1,2})\s*[.]\s*(\d{1,2})\s*[.]\s*(\d{1,3})\s*[।॥]/,
    );
    const ending =
      normalized.match(
        /[।॥]\s*(?:(\d{1,2})\s*[-–—.]\s*)?(\d{1,3})\s*[।॥]/,
      ) ||
      normalized.match(
        /^\s*(?:(\d{1,2})\s*[-–—.]\s*)?(\d{1,3})\s*॥/,
      );
    const kathaOpenEnding = scriptureId === 'katha'
      ? normalized.match(/॥\s*(\d{1,3})\s*$/)
      : null;
    const kathaFirstEnding = scriptureId === 'katha' &&
      chapter === 1 &&
      /नचिकेता नाम पुत्र आस\s*॥\s*$/.test(line);
    if (
      !tripleEnding &&
      !ending &&
      !kathaOpenEnding &&
      !kathaFirstEnding &&
      !prashnaMissingEnding
    ) {
      continue;
    }

    const parsedChapter = tripleEnding
      ? scriptureId === 'mundaka'
        ? (Number(tripleEnding[1]) - 1) * 2 + Number(tripleEnding[2])
        : Number(tripleEnding[1])
      : ending?.[1]
        ? Number(ending[1])
        : chapter;
    const sourceNumber = kathaFirstEnding
      ? 1
      : prashnaMissingEnding
        ? 4
      : tripleEnding
        ? Number(tripleEnding[3])
        : kathaOpenEnding
          ? Number(kathaOpenEnding[1])
          : Number(ending[2]);
    let sanskritVerse = cleanScriptureVerse(buffer, scriptureId);
    buffer = [];
    if (scriptureId === 'bhaja_govindam' && sourceNumber > 31) continue;
    if (prashnaMissingEnding) sanskritVerse = `${sanskritVerse} ॥ ४ ॥`;
    if (scriptureId === 'prashna' && parsedChapter === 2 && sourceNumber === 4) {
      sanskritVerse = prashnaTwoFour;
    }
    if (scriptureId === 'prashna' && parsedChapter === 3) {
      sanskritVerse = prashnaQuestionThree.get(sourceNumber) || sanskritVerse;
    }
    if (scriptureId === 'prashna' && parsedChapter === 4) {
      sanskritVerse = prashnaQuestionFour.get(sourceNumber) || sanskritVerse;
    }
    if (scriptureId === 'prashna' && parsedChapter === 5) {
      sanskritVerse = prashnaQuestionFive.get(sourceNumber) || sanskritVerse;
    }
    if (scriptureId === 'prashna' && parsedChapter === 6) {
      sanskritVerse = prashnaQuestionSix.get(sourceNumber) || sanskritVerse;
    }
    if (scriptureId === 'shvetashvatara') {
      for (const [sourceText, correctedText] of shvetashvataraTranscriptionCorrections) {
        sanskritVerse = sanskritVerse.replace(sourceText, correctedText);
      }
    }
    if (!sanskritVerse) continue;
    if (/^इति\s.*ध्यायः?[।॥]/s.test(sanskritVerse)) continue;
    if (/श्रीमद्भगवद्गीतासूपनिषत्सु[^]*ध्यायः?\s*॥/s.test(sanskritVerse)) {
      continue;
    }
    if (scriptureId === 'katha' && /सह नाववतु|सह नौ भुनक्तु/.test(sanskritVerse)) {
      continue;
    }
    const number = scriptureId === 'aitareya'
      ? (chapterUnitCounts.get(parsedChapter) || 0) + 1
      : sourceNumber;
    chapterUnitCounts.set(parsedChapter, number);
    units.push({
      id: `${scriptureId}_${parsedChapter}_${number}`,
      scriptureId,
      chapterNumber: parsedChapter,
      verseNumber: number,
      sanskritVerse,
    });
  }
  if (scriptureId === 'aitareya' && units.length === 33) {
    // The source page numbers each khanda locally, while its headings are not
    // consistently machine-readable. Preserve the canonical three-adhyaya
    // division (23 + 6 + 4 passages) instead of flattening the Upanishad.
    const chapterCounts = [23, 6, 4];
    let offset = 0;
    for (let chapterNumber = 1; chapterNumber <= chapterCounts.length; chapterNumber += 1) {
      for (let verseNumber = 1; verseNumber <= chapterCounts[chapterNumber - 1]; verseNumber += 1) {
        const unit = units[offset];
        unit.chapterNumber = chapterNumber;
        unit.verseNumber = verseNumber;
        unit.id = `aitareya_${chapterNumber}_${verseNumber}`;
        offset += 1;
      }
    }
  }
  return units;
}

function extractTaittiriyaAnuvakas(wikitext) {
  const lines = cleanWikitext(wikitext).split('\n');
  const units = [];
  let chapter = 1;
  let anuvaka = null;
  let buffer = [];
  let closed = false;

  function flush() {
    if (anuvaka == null) return;
    let sanskritVerse = cleanVerse(buffer);
    if (chapter >= 2) {
      const canonicalEnd = sanskritVerse.match(/॥\s*१\s*॥/);
      if (canonicalEnd) {
        sanskritVerse = sanskritVerse.slice(
          0,
          canonicalEnd.index + canonicalEnd[0].length,
        );
      }
    }
    if (sanskritVerse) {
      units.push({
        id: `taittiriya_${chapter}_${anuvaka}`,
        scriptureId: 'taittiriya',
        chapterNumber: chapter,
        verseNumber: anuvaka,
        sanskritVerse,
      });
    }
    buffer = [];
  }

  for (const line of lines) {
    const injectedChapter = line.match(/^\s*==\s*(\d+)\s*==\s*$/);
    if (injectedChapter) {
      flush();
      chapter = Number(injectedChapter[1]);
      anuvaka = null;
      buffer = [];
      closed = false;
      continue;
    }
    const heading = line.match(
      /^\s*=+\s*॥?\s*([^=]*?(?:नुवाक|नुवक|वाक)ः)\s*॥?\s*=+\s*$/,
    );
    if (heading) {
      flush();
      const word = [...chapterWords].find(([candidate]) =>
        heading[1].includes(candidate),
      );
      if (!word) throw new Error(`taittiriya: unknown anuvaka heading ${heading[1]}`);
      anuvaka = word[1];
      buffer = [];
      closed = false;
      continue;
    }
    if (anuvaka == null || closed) continue;
    if (/^\s*इति [^\n]*(?:नुवाक|नुवक|वाक)ः\s*॥/.test(line)) {
      closed = true;
      continue;
    }
    buffer.push(line);
  }
  flush();
  const finalAnuvaka = units.find(unit => unit.id === 'taittiriya_3_10');
  if (finalAnuvaka) finalAnuvaka.sanskritVerse = taittiriyaThreeTen;
  return units;
}

function extractBrahmaSutras(wikitext) {
  const text = cleanWikitext(wikitext);
  const units = [];
  const addressedLine = /^(.+?)\s*\(\s*ब्रसू\s*[-–—]?\s*([०-९0-9]+)\s*,\s*([०-९0-9]+)\s*[.]\s*([०-९0-9]+)\s*।?\s*\)\s*$/gm;
  for (const match of text.matchAll(addressedLine)) {
    const adhyayaNumber = Number(asciiDigits(match[2]));
    const padaNumber = Number(asciiDigits(match[3]));
    const sutraNumber = Number(asciiDigits(match[4]));
    units.push({
      id: `brahma_sutra_${adhyayaNumber}_${padaNumber}_${sutraNumber}`,
      scriptureId: 'brahma_sutras',
      chapterNumber: (adhyayaNumber - 1) * 4 + padaNumber,
      verseNumber: sutraNumber,
      adhyayaNumber,
      padaNumber,
      sanskritVerse: match[1].trim(),
    });
  }
  if (!units.some(unit => unit.id === 'brahma_sutra_3_4_2')) {
    const unaddressed = wikitext.match(
      /(शेषत्वात्पुरुषार्थवादो\s+यथान्येष्व्?\s+इति\s+जैमिनिः\s*।)/,
    );
    if (unaddressed) {
      units.push({
        id: 'brahma_sutra_3_4_2',
        scriptureId: 'brahma_sutras',
        chapterNumber: 12,
        verseNumber: 2,
        adhyayaNumber: 3,
        padaNumber: 4,
        sanskritVerse: unaddressed[1],
      });
    }
  }
  return units.sort(
    (left, right) =>
      left.chapterNumber - right.chapterNumber ||
      left.verseNumber - right.verseNumber,
  );
}

function decodeMinimalHtml(value) {
  return value
    .replace(/<vt\b[^>]*>[^]*?<\/vt>/gi, '')
    .replace(/<br\s*\/?\s*>/gi, '\n')
    .replace(/<[^>]+>/g, ' ')
    .replace(/&nbsp;|&#160;|&#x0*a0;/gi, ' ')
    .replace(/&amp;/gi, '&')
    .replace(/&lt;/gi, '<')
    .replace(/&gt;/gi, '>')
    .replace(/&quot;/gi, '"')
    .replace(/&#39;|&apos;/gi, "'")
    .replace(/[ \t]+/g, ' ')
    .replace(/\s*\n\s*/g, '\n')
    .trim();
}

function extractVivekachudamaniWitness(html) {
  const units = [];
  const section = /<div\s+class=["']verse-section["'][^>]*data-content-id=["']text-vivekachudamani-(\d+)["'][^>]*data-verse=["'](\d+)["'][^>]*>([^]*?)(?=<div\s+class=["']verse-section["']|$)/gi;
  for (const match of html.matchAll(section)) {
    const verseNumber = Number(match[2]);
    const sanskrit = match[3].match(
      /data-field=["']sanskrit["'][^>]*>[^]*?<div\s+class=["'][^"']*detail-sanskrit[^"']*["'][^>]*>([^]*?)<\/div>/i,
    );
    if (!sanskrit) continue;
    units.push({
      id: `vivekachudamani_1_${verseNumber}`,
      scriptureId: 'vivekachudamani',
      chapterNumber: 1,
      verseNumber,
      sanskritVerse: decodeMinimalHtml(sanskrit[1]),
    });
  }
  return units;
}

function extractBrihadaranyakaComparisonPages(pages) {
  const units = [];
  for (let pageIndex = 0; pageIndex < pages.length; pageIndex += 1) {
    const adhyayaNumber = pageIndex + 1;
    const html = pages[pageIndex];
    const block = /<h2\s+class=["']advr-section["'][^>]*id=["']advr-s-(\d+)["'][^>]*>[^]*?<\/h2>|<article\s+class=["']advr-verse["'][^>]*>([^]*?)<\/article>/gi;
    let brahmanaNumber = 0;
    let passageNumber = 0;
    let flattenedNumber = 0;
    for (const match of html.matchAll(block)) {
      if (match[1]) {
        brahmanaNumber = Number(match[1]);
        passageNumber = 0;
        continue;
      }
      if (!brahmanaNumber || !match[2]) continue;
      const sanskrit = match[2].match(
        /<p\s+class=["'][^"']*advr-dev[^"']*["'][^>]*>([^]*?)<\/p>/i,
      );
      if (!sanskrit) continue;
      passageNumber += 1;
      flattenedNumber += 1;
      units.push({
        id: `brihadaranyaka_${adhyayaNumber}_${brahmanaNumber}_${passageNumber}`,
        scriptureId: 'brihadaranyaka',
        chapterNumber: adhyayaNumber,
        verseNumber: flattenedNumber,
        adhyayaNumber,
        brahmanaNumber,
        passageNumber,
        canonicalReference: `${adhyayaNumber}.${brahmanaNumber}.${passageNumber}`,
        sanskritVerse: decodeMinimalHtml(sanskrit[1]),
      });
    }
  }
  return units;
}

function extractAdvaitaBrahmaSutras(html) {
  const units = [];
  const sutraParagraph = /<p\s+class=["']BSutras["'][^>]*>([^]*?)<\/p>/gi;
  const address = /॥\s*([०-९0-9]+)[.]([०-९0-9]+)[.]([०-९0-9]+)\s*॥/;
  for (const paragraph of html.matchAll(sutraParagraph)) {
    const text = decodeMinimalHtml(paragraph[1]);
    const match = text.match(address);
    if (!match) continue;
    const adhyayaNumber = Number(asciiDigits(match[1]));
    const padaNumber = Number(asciiDigits(match[2]));
    const sutraNumber = Number(asciiDigits(match[3]));
    const aphorism = text.slice(0, match.index).trim();
    const sanskritVerse = aphorism.endsWith('।') ? aphorism : `${aphorism} ।`;
    units.push({
      id: `brahma_sutra_${adhyayaNumber}_${padaNumber}_${sutraNumber}`,
      scriptureId: 'brahma_sutras',
      chapterNumber: (adhyayaNumber - 1) * 4 + padaNumber,
      verseNumber: sutraNumber,
      adhyayaNumber,
      padaNumber,
      sanskritVerse,
    });
  }
  return units;
}

function extractChandogyaMantras(wikitext) {
  const injectedPages = wikitext.split(/^==\s*(\d+)\s*==\s*$/m);
  const units = [];

  for (let index = 1; index < injectedPages.length; index += 2) {
    const adhyayaNumber = Number(injectedPages[index]);
    const page = injectedPages[index + 1] || '';
    const poemBlocks = [...page.matchAll(/<poem\b[^>]*>([^]*?)<\/poem>/gi)];
    const scriptureText = poemBlocks.length
      ? poemBlocks.map(match => match[1]).join('\n')
      : page;
    const lines = cleanWikitext(scriptureText).split('\n');
    let khandaNumber = 0;
    let mantraNumber = 0;
    let flattenedNumber = 0;
    let buffer = [];

    for (const line of lines) {
      if (/खण्डः/.test(line)) {
        const explicitAddress = asciiDigits(line).match(
          /(?:^|\s)(\d{1,2})[.]([0-9]{1,2})(?:\s|॥)/,
        );
        khandaNumber = explicitAddress
          ? Number(explicitAddress[2])
          : khandaNumber + 1;
        mantraNumber = 0;
        buffer = [];
        continue;
      }
      if (!khandaNumber) continue;
      const endings = [...asciiDigits(line).matchAll(/॥\s*(\d{1,3})\s*॥/g)];
      if (!endings.length) {
        buffer.push(line);
        continue;
      }
      let cursor = 0;
      for (const ending of endings) {
        buffer.push(line.slice(cursor, ending.index + ending[0].length));
        cursor = ending.index + ending[0].length;
        mantraNumber += 1;
        flattenedNumber += 1;
        const sourceMantraNumber = Number(ending[1]);
        const sanskritVerse = cleanVerse(buffer);
        buffer = [];
        if (!sanskritVerse) continue;
        units.push({
          id: `chandogya_${adhyayaNumber}_${flattenedNumber}`,
          scriptureId: 'chandogya',
          chapterNumber: adhyayaNumber,
          verseNumber: flattenedNumber,
          adhyayaNumber,
          khandaNumber,
          mantraNumber,
          ...(sourceMantraNumber !== mantraNumber ? { sourceMantraNumber } : {}),
          canonicalReference: `${adhyayaNumber}.${khandaNumber}.${mantraNumber}`,
          sanskritVerse,
        });
      }
      const remainder = line.slice(cursor).trim();
      if (remainder && !/^\([^)]*टिप्पणी[^)]*\)$/.test(remainder)) {
        buffer.push(remainder);
      }
    }
  }
  return units;
}

function cleanBrihadaranyakaPassage(buffer) {
  return cleanVerse(buffer)
    .split('\n')
    .filter(line => {
      const trimmed = line.trim();
      return trimmed &&
        !/^॥?\s*बृहदारण्यकोपनिष/.test(trimmed) &&
        !/^ॐ\s+(?:पूर्णमदः|शान्तिः)/.test(trimmed) &&
        !/^अथ\s+\S*ध्यायः\s*[।॥]?$/.test(trimmed) &&
        !/^(?:अथ\s+)?(?:प्रथमो|द्वितीयो|तृतीयो|चतुर्थो|पञ्चमो|षष्ठो)ऽध्यायः\s*[।॥]?$/.test(trimmed) &&
        !/^(?:इति\s+)?\S+ं\s+ब्राह्मणम्(?:\s*[।॥])?(?:\s*\([^)]*\))?$/.test(trimmed) &&
        !/^\([^]*\)$/.test(trimmed);
    })
    .join('\n')
    .trim();
}

function extractBrihadaranyakaPassages(wikitext) {
  const injectedPages = wikitext.split(/^==\s*(\d+)\s*==\s*$/m);
  const units = [];
  const flattenedByChapter = new Map();

  for (let index = 1; index < injectedPages.length; index += 2) {
    const text = cleanWikitext(injectedPages[index + 1] || '');
    let buffer = [];
    for (const line of text.split('\n')) {
      const normalized = asciiDigits(line);
      const endings = [...normalized.matchAll(
        /[।॥]\s*(?:बृह[.]\s*)?(\d{1,2})\s*,\s*(\d{1,2})\s*[.]\s*(\d{1,3})\s*॥/g,
      )];
      if (!endings.length) {
        buffer.push(line);
        continue;
      }
      let cursor = 0;
      for (const ending of endings) {
        buffer.push(line.slice(cursor, ending.index + ending[0].length));
        cursor = ending.index + ending[0].length;
        const adhyayaNumber = Number(ending[1]);
        const brahmanaNumber = Number(ending[2]);
        const passageNumber = Number(ending[3]);
        const verseNumber = (flattenedByChapter.get(adhyayaNumber) || 0) + 1;
        const sanskritVerse = cleanBrihadaranyakaPassage(buffer);
        buffer = [];
        if (!sanskritVerse) continue;
        flattenedByChapter.set(adhyayaNumber, verseNumber);
        units.push({
          id: `brihadaranyaka_${adhyayaNumber}_${brahmanaNumber}_${passageNumber}`,
          scriptureId: 'brihadaranyaka',
          chapterNumber: adhyayaNumber,
          verseNumber,
          adhyayaNumber,
          brahmanaNumber,
          passageNumber,
          canonicalReference: `${adhyayaNumber}.${brahmanaNumber}.${passageNumber}`,
          sanskritVerse,
        });
      }
      const remainder = line.slice(cursor).trim();
      if (remainder && !/^\([^]*\)$/.test(remainder)) buffer.push(remainder);
    }
  }
  return units;
}

function extractTattvabodhaSections(wikitext) {
  const poem = wikitext.match(/<poem\b[^>]*>([^]*?)<\/poem>/i)?.[1] || wikitext;
  const text = cleanWikitext(poem)
    .replace(/^.*?वासुदेवेन्द्रयोगीन्द्रं/s, 'वासुदेवेन्द्रयोगीन्द्रं')
    .replace(/^.*स्मल्ल्स्किप.*ह्रुले.*$/gm, '')
    .replace(
      /तद्यथा मदीयत्वेन ज्ञातं कटककुण्डल\s+गृहादिकं\s+तद्यथा मदीयत्वेन ज्ञातं\s+कटककुण्डलगृहादिकं/u,
      'तद्यथा मदीयत्वेन ज्ञातं कटककुण्डलगृहादिकं',
    )
    .replace(/गच्च्हति/gu, 'गच्छति')
    .replace(/\n{3,}/g, '\n\n')
    .trim();
  const boundaryIndex = new Map(
    tattvabodhaSectionStarts.map((address, index) => [address, index]),
  );
  const grouped = [];
  let sectionIndex = 0;
  let buffer = [];

  function flush() {
    const sanskritVerse = cleanVerse(buffer);
    if (sanskritVerse) grouped.push({ sectionIndex, sanskritVerse });
    buffer = [];
  }

  for (const line of text.split('\n')) {
    const normalized = asciiDigits(line);
    const heading = normalized.match(/^\s*(\d+(?:॥\d+)+)\s*(.*?)\s*$/);
    if (
      heading &&
      boundaryIndex.get(heading[1]) === sectionIndex + 1
    ) {
      flush();
      sectionIndex = boundaryIndex.get(heading[1]);
    }
    const content = heading ? heading[2].trim() : line.trim();
    if (content) buffer.push(content);
  }
  flush();

  const chapterEnds = [7, 14, 20, 26, 33, 38];
  const chapterCounts = new Map();
  return grouped.map(group => {
    const ordinal = group.sectionIndex + 1;
    const chapterNumber = chapterEnds.findIndex(end => ordinal <= end) + 1;
    const verseNumber = (chapterCounts.get(chapterNumber) || 0) + 1;
    chapterCounts.set(chapterNumber, verseNumber);
    return {
      id: `tattvabodha_${chapterNumber}_${verseNumber}`,
      scriptureId: 'tattvabodha',
      chapterNumber,
      verseNumber,
      sectionStart: tattvabodhaSectionStarts[group.sectionIndex],
      sanskritVerse: group.sanskritVerse,
    };
  });
}

function validateUnits(source, units) {
  const errors = [];
  const addresses = new Set();
  const chapterNumbers = new Map();
  for (const unit of units) {
    const address = `${unit.chapterNumber}.${unit.verseNumber}`;
    if (addresses.has(address)) errors.push(`duplicate address ${address}`);
    addresses.add(address);
    if (!chapterNumbers.has(unit.chapterNumber)) {
      chapterNumbers.set(unit.chapterNumber, new Set());
    }
    chapterNumbers.get(unit.chapterNumber).add(unit.verseNumber);
    const hasCanonicalTerminator = unit.scriptureId === 'brahma_sutras'
      ? unit.sanskritVerse.includes('।')
      : unit.scriptureId === 'tattvabodha'
        ? /[।॥]/.test(unit.sanskritVerse)
      : unit.sanskritVerse.includes('॥');
    if (!hasCanonicalTerminator) {
      errors.push(`${address} has no double danda`);
    }
  }
  if (units.length !== source.targetUnits) {
    errors.push(`extracted ${units.length}; inventory requires ${source.targetUnits}`);
  }
  for (const [chapterNumber, numbers] of chapterNumbers) {
    const maximum = Math.max(...numbers);
    for (let number = 1; number <= maximum; number += 1) {
      if (!numbers.has(number)) {
        errors.push(`chapter ${chapterNumber} missing verse ${number}`);
      }
    }
  }
  return errors;
}

async function fetchTitle(title, errorId = title, revisionId = null) {
  const endpoint = new URL('https://sa.wikisource.org/w/api.php');
  endpoint.search = new URLSearchParams({
    action: 'parse',
    ...(revisionId == null ? { page: title } : { oldid: String(revisionId) }),
    prop: 'wikitext|revid',
    redirects: '1',
    format: 'json',
    formatversion: '2',
  });
  for (let attempt = 0; attempt < 8; attempt += 1) {
    try {
      const response = await fetch(endpoint, {
        headers: { 'User-Agent': 'AtmaDeepaCorpusCuration/1.0 (source verification)' },
      });
      if (!response.ok) {
        if (response.status !== 429 && response.status < 500) {
          throw new Error(`${errorId}: HTTP ${response.status}`);
        }
        throw new Error(`HTTP ${response.status}`);
      }
      const body = await response.json();
      if (body.error) throw new Error(`${errorId}: ${body.error.info}`);
      return {
        title: body.parse.title,
        revisionId: body.parse.revid,
        wikitext: body.parse.wikitext,
      };
    } catch (error) {
      const permanent = error.message.startsWith(`${errorId}: HTTP 4`) &&
        !error.message.includes('HTTP 429');
      if (permanent || attempt === 7) {
        throw new Error(`${errorId}: ${error.message}`, { cause: error });
      }
      await new Promise(resolve =>
        setTimeout(resolve, Math.min(10_000, 1_500 * (attempt + 1))),
      );
    }
  }
  throw new Error(`${errorId}: retries exhausted`);
}

async function fetchPage(source) {
  return fetchTitle(
    titleFromUrl(source.sanskritSource),
    source.id,
    pinnedSourceRevisions.get(source.id),
  );
}

async function fetchText(url, errorId) {
  for (let attempt = 0; attempt < 8; attempt += 1) {
    try {
      const response = await fetch(url, {
        headers: { 'User-Agent': 'AtmaDeepaCorpusCuration/1.0 (source verification)' },
      });
      if (!response.ok) throw new Error(`HTTP ${response.status}`);
      return await response.text();
    } catch (error) {
      if (attempt === 7) throw new Error(`${errorId}: ${error.message}`, { cause: error });
      await new Promise(resolve =>
        setTimeout(resolve, Math.min(10_000, 1_500 * (attempt + 1))),
      );
    }
  }
  throw new Error(`${errorId}: retries exhausted`);
}

function internalLinks(wikitext, prefix) {
  const links = [];
  for (const match of wikitext.matchAll(/\[\[([^\]|#]+)(?:[|#][^\]]*)?\]\]/g)) {
    const title = match[1].trim();
    if (title.startsWith(prefix) && !links.includes(title)) links.push(title);
  }
  return links;
}

async function fetchMultipartPage(source) {
  const rootPage = await fetchPage(source);
  const rootTitle = titleFromUrl(source.sanskritSource);
  const titles = multipartPageTitles.get(source.id) ||
    internalLinks(rootPage.wikitext, `${rootTitle}/`);
  if (!titles.length) throw new Error(`${source.id}: no linked source pages found`);
  const pages = [];
  for (const title of titles) {
    await new Promise(resolve => setTimeout(resolve, 750));
    pages.push(await fetchTitle(title));
  }
  return {
    ...rootPage,
    pages,
    wikitext: pages
      .map((page, index) => `== ${index + 1} ==\n${page.wikitext}`)
      .join('\n\n'),
  };
}

async function main() {
  const requested = process.argv.slice(2).filter(arg => !arg.startsWith('--'));
  const selected = inventory.scriptures.filter(source =>
    (simpleVerseTexts.has(source.id) || multipartVerseTexts.has(source.id)) &&
      (!requested.length || requested.includes(source.id)),
  );
  if (!selected.length) {
    throw new Error(
      `Choose one or more supported IDs: ${[...simpleVerseTexts, ...multipartVerseTexts].join(', ')}`,
    );
  }
  fs.mkdirSync(outputDir, { recursive: true });
  const summary = [];
  let failed = false;
  for (const source of selected) {
    if (summary.length) await new Promise(resolve => setTimeout(resolve, 750));
    const page = multipartVerseTexts.has(source.id)
      ? await fetchMultipartPage(source)
      : await fetchPage(source);
    const brahmaSutraWitness = source.id === 'brahma_sutras'
      ? await fetchText(brahmaSutraAdvaitaWitnessUrl, source.id)
      : null;
    const vivekachudamaniWitness = source.id === 'vivekachudamani'
      ? await fetchText(vivekachudamaniWitnessUrl, source.id)
      : null;
    const brihadaranyakaComparisonPages = source.id === 'brihadaranyaka'
      ? await Promise.all(
          brihadaranyakaComparisonUrls.map(url => fetchText(url, source.id)),
        )
      : null;
    const units = source.id === 'taittiriya'
      ? extractTaittiriyaAnuvakas(page.wikitext)
      : source.id === 'tattvabodha'
        ? extractTattvabodhaSections(page.wikitext)
      : source.id === 'brahma_sutras'
        ? extractAdvaitaBrahmaSutras(brahmaSutraWitness)
        : source.id === 'vivekachudamani'
          ? extractVivekachudamaniWitness(vivekachudamaniWitness)
        : source.id === 'brihadaranyaka'
          ? extractBrihadaranyakaComparisonPages(brihadaranyakaComparisonPages)
        : source.id === 'chandogya'
          ? extractChandogyaMantras(page.wikitext)
        : extractNumberedVerses(page.wikitext, source.id);
    const errors = validateUnits(source, units);
    const artifact = {
      schemaVersion: 1,
      scriptureId: source.id,
      fetchedAt: new Date().toISOString(),
      source: {
        title: page.title,
        url: source.sanskritSource,
        revisionId: page.revisionId,
        revisionUrl: `${source.sanskritSource}?oldid=${page.revisionId}`,
        ...(page.pages
          ? {
              pages: page.pages.map(child => ({
                title: child.title,
                revisionId: child.revisionId,
                revisionUrl: `https://sa.wikisource.org/w/index.php?title=${encodeURIComponent(child.title)}&oldid=${child.revisionId}`,
              })),
            }
          : {}),
        license: source.sanskritLicense,
        recension: source.recension,
        unit: source.unit,
        ...(sourceNotes.has(source.id) ? { notes: sourceNotes.get(source.id) } : {}),
        ...(source.id === 'brahma_sutras'
          ? {
              comparisonWitness: {
                title: 'Brahma Sutras — Sanskrit Slokas (555-sutra Advaita enumeration)',
                url: brahmaSutraAdvaitaWitnessUrl,
                publicDomainText: true,
              },
            }
          : {}),
        ...(source.id === 'taittiriya'
          ? {
              completenessWitness: {
                title: 'Taittiriya Upanishads (Bhrigu Valli)',
                url: taittiriyaBhriguWitnessUrl,
                publisher: 'Government of India Vedic Heritage Portal',
                usedFor: 'Complete six-section text of Bhriguvalli 3.10',
              },
            }
          : {}),
        ...(source.id === 'prashna'
          ? {
              comparisonWitness: {
                title: 'Prashnopanishad — complete Sanskrit text',
                url: prashnaVedicHeritageWitnessUrl,
                publisher: 'Government of India Vedic Heritage Portal',
                usedFor: 'Normalized Sanskrit text of Prashna 2.4',
              },
              collationWitness: {
                title: 'Prasna Upanisad — Sanskrit text with Shankara Bhashya',
                url: prashnaSringeriCollationUrl,
                textSource: 'Sharada Peetham, Sringeri',
                usedFor: 'Collated Sanskrit text of Prashna 3.1–6.8',
              },
            }
          : {}),
        ...(source.id === 'shvetashvatara'
          ? {
              comparisonWitness: {
                title: 'Svetasvatara-Upanisad — text with pada markers',
                url: shvetashvataraGretilWitnessUrl,
                editorialBasis:
                  'Checked against V.P. Limaye and R.D. Vadekar, Eighteen Principal Upanisads, vol. 1 (Poona, 1958), and TITUS',
                usedFor:
                  'Confirmed narrowly scoped transcription repairs while preserving substantive readings from the pinned source',
              },
              supportingWitnesses: [
                {
                  title: 'Shvetashvatara Upanishad — SanskritDocuments',
                  url: shvetashvataraSanskritDocumentsWitnessUrl,
                  usedFor: 'Independent Sanskrit comparison only',
                },
                {
                  title: 'Svetasvatara Upanisad — Sanskrit text',
                  url: shvetashvataraUpasanaWitnessUrl,
                  usedFor: 'Independent Sanskrit comparison only',
                },
                {
                  title: 'Shwetashwataropanishad',
                  url: shvetashvataraVedicHeritageWitnessUrl,
                  publisher: 'Government of India Vedic Heritage Portal',
                  usedFor: 'Published Sanskrit witness spot checks',
                },
              ],
            }
          : {}),
        ...(source.id === 'vivekachudamani'
          ? {
              comparisonWitness: {
                title: 'Vivekachudamani — standard 580-verse Sanskrit text',
                url: vivekachudamaniWitnessUrl,
                publicDomainText: true,
              },
            }
          : {}),
        ...(source.id === 'brihadaranyaka'
          ? {
              comparisonWitness: {
                title: 'Brihadaranyaka Upanishad — 435-passage Kanva collation',
                url: 'https://adiveda.in/reading/upanishad/brihadaranyaka-upanishad/',
                pages: brihadaranyakaComparisonUrls,
                publicDomainText: true,
              },
            }
          : {}),
        ...(source.id === 'tattvabodha'
          ? {
              comparisonWitness: {
                title: 'Tattvabodha — SanskritDocuments complete text',
                url: 'https://sanskritdocuments.org/doc_z_misc_major_works/tattvabodharearranged.html',
              },
            }
          : {}),
      },
      expectedUnits: source.targetUnits,
      extractedUnits: units.length,
      validationErrors: errors,
      units,
    };
    const output = path.join(outputDir, `${source.id}.json`);
    fs.writeFileSync(output, `${JSON.stringify(artifact, null, 2)}\n`);
    summary.push({ id: source.id, expected: source.targetUnits, extracted: units.length, errors });
    if (errors.length) failed = true;
  }
  const artifactSummary = fs.readdirSync(outputDir)
    .filter(name => name.endsWith('.json') && name !== 'summary.json')
    .map(name => JSON.parse(fs.readFileSync(path.join(outputDir, name), 'utf8')))
    .map(artifact => ({
      id: artifact.scriptureId,
      expected: artifact.expectedUnits,
      extracted: artifact.extractedUnits,
      revisionId: artifact.source.revisionId,
      errors: artifact.validationErrors,
    }))
    .sort((a, b) => a.id.localeCompare(b.id));
  fs.writeFileSync(
    path.join(outputDir, 'summary.json'),
    `${JSON.stringify({ generatedAt: new Date().toISOString(), scriptures: artifactSummary }, null, 2)}\n`,
  );
  console.log(JSON.stringify(summary, null, 2));
  if (failed) process.exitCode = 1;
}

if (require.main === module) {
  main().catch(error => {
    console.error(error.stack || error.message);
    process.exitCode = 1;
  });
}

module.exports = {
  asciiDigits,
  cleanWikitext,
  extractNumberedVerses,
  extractTaittiriyaAnuvakas,
  extractBrahmaSutras,
  extractAdvaitaBrahmaSutras,
  extractVivekachudamaniWitness,
  extractBrihadaranyakaComparisonPages,
  extractChandogyaMantras,
  extractBrihadaranyakaPassages,
  extractTattvabodhaSections,
  validateUnits,
};

