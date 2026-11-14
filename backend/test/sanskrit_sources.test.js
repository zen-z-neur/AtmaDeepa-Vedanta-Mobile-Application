'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');
const {
  asciiDigits,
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
} = require('../scripts/fetch_sanskrit_sources');

const artifactDir = path.join(__dirname, '..', 'artifacts', 'sanskrit_sources');

test('source parser handles Devanagari addresses and chapter colophons', () => {
  const sample = `
== १ ==
जनक उवाच॥
कथं ज्ञानमवाप्नोति कथं मुक्तिर्भविष्यति।
वैराग्यं च कथं प्राप्तम् एतद् ब्रूहि मम प्रभो॥१- १॥
इति प्रथमोऽध्यायः॥१॥
`;
  assert.equal(asciiDigits('२.४७'), '2.47');
  assert.deepEqual(extractNumberedVerses(sample, 'sample'), [
    {
      id: 'sample_1_1',
      scriptureId: 'sample',
      chapterNumber: 1,
      verseNumber: 1,
      sanskritVerse:
        'जनक उवाच॥\nकथं ज्ञानमवाप्नोति कथं मुक्तिर्भविष्यति।\nवैराग्यं च कथं प्राप्तम् एतद् ब्रूहि मम प्रभो॥१- १॥',
    },
  ]);
});

test('source parser excludes Gita commentary markers and chapter colophons', () => {
  const sample = `
== ५ ==
ॐ
श्रीपरमात्मने नमः
अथ पञ्चमोऽध्यायः
यत्सांख्यैः प्राप्यते स्थानं तद्योगैरपि गम्यते ।
एकं सांख्यं च योगं च यः पश्यति स पश्यति ॥५- ५॥
श्री मध्वाचार्यव्याख्या
।।5.7।।एतदेव प्रपञ्चयति योगयुक्त इति।
ॐ तत्सदिति श्रीमद्भगवद्गीतासूपनिषत्सु ब्रह्मविद्यायां योगशास्त्रे
श्रीकृष्णार्जुनसंवादे कर्मसंन्यासयोगो नाम पञ्चमोऽध्यायः ॥ ५ ॥
`;
  assert.deepEqual(extractNumberedVerses(sample, 'gita'), [
    {
      id: 'gita_5_5',
      scriptureId: 'gita',
      chapterNumber: 5,
      verseNumber: 5,
      sanskritVerse:
        'यत्सांख्यैः प्राप्यते स्थानं तद्योगैरपि गम्यते ।\nएकं सांख्यं च योगं च यः पश्यति स पश्यति ॥५- ५॥',
    },
  ]);
});

test('source parser preserves the unnumbered opening Katha mantra', () => {
  const sample = `
== 1 ==
ॐ ॥ अथ कठोपनिषद् ॥
ॐ सह नाववतु । सह नौ भुनक्तु ॥
ॐ शान्तिः शान्तिः शान्तिः ॥
ॐ उशन् ह वै वाजश्रवसः सर्ववेदसं ददौ । तस्य ह नचिकेता नाम पुत्र आस ॥
तँ ह कुमारँ सन्तं दक्षिणासु नीयमानासु श्रद्धाविवेश सोऽमन्यत ॥ २ ॥
पीतोदका जग्धतृणा दुग्धदोहा निरिन्द्रियाः । अनन्दा नाम ते लोकास्तान् स गच्छति ता ददत् ॥ ३
स होवाच पितरं तत कस्मै मां दास्यसीति । द्वितीयं तृतीयं तँ होवाच मृत्यवे त्वा ददामीति ॥ ४ ॥
`;
  const units = extractNumberedVerses(sample, 'katha');
  assert.equal(units.length, 4);
  assert.equal(units[0].id, 'katha_1_1');
  assert.equal(
    units[0].sanskritVerse,
    'ॐ उशन् ह वै वाजश्रवसः सर्ववेदसं ददौ । तस्य ह नचिकेता नाम पुत्र आस ॥',
  );
  assert.equal(units[1].id, 'katha_1_2');
  assert.equal(units[2].id, 'katha_1_3');
  assert.match(units[2].sanskritVerse, /॥ ३$/);
  assert.equal(units[3].id, 'katha_1_4');
});

test('source parser records the documented missing Prashna 3.4 delimiter', () => {
  const sample = `
== 3 ==
प्रथमः प्रश्नः
॥तृतीयः प्रश्नः॥
यथा सम्रादेवाधिकृतान् विनियुङ्क्ते । एतान् ग्रामानधितिष्ठस्वेत्येवमेवैष प्राण इतरान् प्राणान् पृथक्
पृथगेव सन्निधत्ते
पायूपस्थेऽपानं चक्षुःश्रोत्रे मुखनासिकाभ्यां प्राणः स्वयं प्रतिष्ठते ॥ ५ ॥
`;
  const units = extractNumberedVerses(sample, 'prashna');
  assert.equal(units.length, 2);
  assert.equal(units[0].id, 'prashna_3_4');
  assert.match(units[0].sanskritVerse, /संनिधत्ते ॥ ४ ॥$/);
  assert.doesNotMatch(units[0].sanskritVerse, /प्रथमः प्रश्नः|तृतीयः प्रश्नः/);
  assert.equal(units[1].id, 'prashna_3_5');
});

test('source parser normalizes the damaged Prashna 2.4 witness', () => {
  const sample = `
== 2 ==
सोऽभिमानादूर्ध्वमुत्क्रामत इव तस्मिन्नुत्क्रामत्यथेतरे सर्व
एवोत्क्रामन्ते तस्मि/श्च प्रतिष्ठमाने सर्व एव प्रतिष्ठन्ते ।
तद्यथा मक्षिका मधुकरराजानमुत्क्रामन्तं सर्व एवोत्क्रमन्ते
तस्मि/ष्च प्रत्ष्ठमाने सर्व एव प्रतिष्टन्त एवम् वाङ्मनष्चक्षुः
श्रोत्रं च ते प्रीताः प्राणं स्तुन्वन्ति ॥ ४ ॥
`;
  const [unit] = extractNumberedVerses(sample, 'prashna');
  assert.equal(unit.id, 'prashna_2_4');
  assert.equal(
    unit.sanskritVerse,
    'सोऽभिमानादूर्ध्वमुत्क्रामत इव तस्मिन्नुत्क्रामत्यथेतरे सर्व एवोत्क्रामन्ते तस्मिंश्च प्रतिष्ठमाने सर्व एव प्रतिष्ठन्ते ।\n' +
      'तद्यथा मक्षिका मधुकरराजानमुत्क्रामन्तं सर्वा एवोत्क्रमन्ते तस्मिंश्च प्रतिष्ठमाने सर्वा एव प्रातिष्टन्त एवं वाङ्मनश्चक्षुः श्रोत्रं च ते प्रीताः प्राणं स्तुन्वन्ति ॥ ४ ॥',
  );
  assert.doesNotMatch(unit.sanskritVerse, /\/|प्रत्ष्ठ|प्रतिष्ट|मनष्च|सर्व एवोत्क्रमन्ते\nतस्मिंश्च/);
});

test('source parser collates the damaged Prashna third question', () => {
  const sample = `
== 3 ==
अथ हैनं कौशल्यष्चाश्वलायनः पप्रच्छ । भगवन् कुत
एष प्राणो जायते कथमायात्यस्मिञ्शरीर आत्मानं वा
प्रविभज्य कथं प्रतिष्ठते केनोत्क्रमते कथं बह्यमभिधते
कथमध्यात्ममिति ॥ १ ॥
तेजो ह वा उदानस्तस्मादुपशान्ततेजाः । पुनर्भवमिन्द्रियैर्मनसि सम्पध्यमानैः ॥ ९ ॥
`;
  const units = extractNumberedVerses(sample, 'prashna');
  assert.equal(units.length, 2);
  assert.equal(
    units[0].sanskritVerse,
    'अथ हैनं कौशल्यश्चाश्वलायनः पप्रच्छ । भगवन् कुत एष प्राणो जायते कथमायात्यस्मिञ्शरीर आत्मानं वा प्रविभज्य कथं प्रातिष्ठते केनोत्क्रमते कथं बाह्यमभिधत्ते कथमध्यात्ममिति ॥ १ ॥',
  );
  assert.equal(
    units[1].sanskritVerse,
    'तेजो ह वाव उदानस्तस्मादुपशान्ततेजाः पुनर्भवमिन्द्रियैर्मनसि सम्पद्यमानैः ॥ ९ ॥',
  );
});

test('source parser collates the damaged Prashna fourth question', () => {
  const sample = `
== 4 ==
अथ हैनं सौर्यायणि गार्ग्यः पप्रच्छ । भगवन्नेतस्मिन् पुरुषे
कानि स्वपन्ति कान्यस्मिञ्जाग्रति कतर एष देवः स्वप्नान् पश्यति
कस्यैतत् सुखं भवति कस्मिन्नु सर्वे सम्प्रतिष्टिता भवन्तीति ॥ १ ॥
परमेवाक्षरं प्रतिपद्यते स यो ह वै तदच्छायमशरीरम्लोहितं
शुभ्रमक्षरं वेदयते यस्तु सोम्य । स सर्वज्ञः सर्वो भवति ।
तदेष श्लोकः ॥ १० ॥
`;
  const units = extractNumberedVerses(sample, 'prashna');
  assert.equal(units.length, 2);
  assert.match(units[0].sanskritVerse, /सौर्यायणी गार्ग्यः/);
  assert.match(units[0].sanskritVerse, /संप्रतिष्ठिता भवन्तीति/);
  assert.match(units[1].sanskritVerse, /तदच्छायमशरीरमलोहितं शुभ्रमक्षरं/);
  assert.doesNotMatch(units.map(unit => unit.sanskritVerse).join('\n'), /प्रतिष्ट|म्लोहित/);
});

test('source parser removes the Prashna fifth-question line-break artifact', () => {
  const sample = `
== 5 ==
यः पुनरेतं त्रिमात्रेणोमित्येतेनैवाक्षरेण परं पुरुषमभि-
ध्यायीत स तेजसि सूर्ये संपन्नः । यथा पादोदरस्त्वचा
विनिर्मुच्यत एवं ह वै स पाप्मना विनिर्मुक्तः स
सामभिरुन्नीयते ब्रह्मलोकं स एतस्माज्जीवघनात् परात्परं
पुरिशयं पुरुषमीक्षते । तदेतौ श्लोकौ भवतः ॥ ५ ॥
`;
  const [unit] = extractNumberedVerses(sample, 'prashna');
  assert.equal(unit.id, 'prashna_5_5');
  assert.match(unit.sanskritVerse, /पुरुषमभिध्यायीत/);
  assert.doesNotMatch(unit.sanskritVerse, /अभि-|\n/);
});

test('source parser collates the damaged Prashna sixth question', () => {
  const sample = `
== 6 ==
तस्मै स होवाच । इहैवान्तःशरीरे सोभ्य स पुरुषो
यस्मिन्नताः षोडशकलाः प्रभवन्तीति ॥ २ ॥
ते तमर्चयन्तस्त्वं हि नः पिता योऽस्माकमविद्यायाः
परं परं तारयसीति । नमः परमऋषिभ्यो नमः परमऋषिभ्यः ॥ ८ ॥
`;
  const units = extractNumberedVerses(sample, 'prashna');
  assert.equal(units.length, 2);
  assert.match(units[0].sanskritVerse, /सोम्य स पुरुषो यस्मिन्नेताः षोडश कलाः/);
  assert.match(units[1].sanskritVerse, /योऽस्माकमविद्यायाः परं पारं तारयसीति/);
  assert.doesNotMatch(units.map(unit => unit.sanskritVerse).join('\n'), /सोभ्य|यस्मिन्नताः|परं परं/);
});

test('Taittiriya parser stages complete anuvakas instead of internal sub-verses', () => {
  const sample = `
== 1 ==
॥ शान्तिपाठः ॥
== ॥ प्रथमोऽनुवाकः ॥ ==
ॐ शं नो मित्रः ॥ १ ॥
इति शिक्षावल्यां प्रथमोऽनुवाकः ॥१॥
अनुवाकः १
non-canonical page note ॥ १ ॥
== ॥ द्वितीयोऽनुवाकः ॥ ==
ॐ शीक्षां व्याख्यास्यामः ॥ १ ॥
== 2 ==
== ॥ प्रथमोऽनुवाकः ॥ ==
ॐ ब्रह्मविदाप्नोति परम् ॥ १ ॥
page commentary that is not scripture
== 3 ==
== ॥ षष्ठोऽनुवकः ॥ ==
आनन्दो ब्रह्मेति व्यजानात् ॥ १ ॥
page commentary that is not scripture
`;
  assert.deepEqual(extractTaittiriyaAnuvakas(sample), [
    {
      id: 'taittiriya_1_1',
      scriptureId: 'taittiriya',
      chapterNumber: 1,
      verseNumber: 1,
      sanskritVerse: 'ॐ शं नो मित्रः ॥ १ ॥',
    },
    {
      id: 'taittiriya_1_2',
      scriptureId: 'taittiriya',
      chapterNumber: 1,
      verseNumber: 2,
      sanskritVerse: 'ॐ शीक्षां व्याख्यास्यामः ॥ १ ॥',
    },
    {
      id: 'taittiriya_2_1',
      scriptureId: 'taittiriya',
      chapterNumber: 2,
      verseNumber: 1,
      sanskritVerse: 'ॐ ब्रह्मविदाप्नोति परम् ॥ १ ॥',
    },
    {
      id: 'taittiriya_3_6',
      scriptureId: 'taittiriya',
      chapterNumber: 3,
      verseNumber: 6,
      sanskritVerse: 'आनन्दो ब्रह्मेति व्यजानात् ॥ १ ॥',
    },
  ]);
});

test('Taittiriya parser restores every internal section of Bhriguvalli 3.10', () => {
  const sample = `
== 3 ==
== ॥ दशमोऽनुवकः ॥ ==
न कञ्चन वसतौ प्रत्याचक्षीत ॥ १ ॥
page commentary that is not scripture
`;
  const [unit] = extractTaittiriyaAnuvakas(sample);
  assert.equal(unit.id, 'taittiriya_3_10');
  assert.match(unit.sanskritVerse, /योगक्षेम इति प्राणापानयोः/);
  assert.match(unit.sanskritVerse, /तन्मन इत्युपासीत/);
  assert.match(unit.sanskritVerse, /स यश्चायं पुरुषे/);
  assert.match(unit.sanskritVerse, /हा३वु हा३वु हा३वु/);
  assert.match(unit.sanskritVerse, /अहमन्नमहमन्नमहमन्नम्/);
  assert.match(unit.sanskritVerse, /इत्युपनिषत् ॥ ६ ॥$/);
});

test('Brahma Sutra parser extracts addressed sutras without commentary', () => {
  const sample = `
## जिज्ञासाधिकरणम्
अथातो ब्रह्मजिज्ञासा । ( ब्रसू-१,१.१ । )
शाङ्करभाष्यम्
अत्र अथशब्दः आनन्तर्यार्थः परिगृह्यते ।
जन्माद्यस्य यतः । ( ब्रसू-१,१.२ । )
शारीरश्चोभयेऽपि हि भेदेनैनमधीयते।(ब्रसू १,२.२१।)
}} शेषत्वात्पुरुषार्थवादो यथान्येष्व् इति जैमिनिः । <br><br>'''
`;
  assert.deepEqual(extractBrahmaSutras(sample), [
    {
      id: 'brahma_sutra_1_1_1',
      scriptureId: 'brahma_sutras',
      chapterNumber: 1,
      verseNumber: 1,
      adhyayaNumber: 1,
      padaNumber: 1,
      sanskritVerse: 'अथातो ब्रह्मजिज्ञासा ।',
    },
    {
      id: 'brahma_sutra_1_1_2',
      scriptureId: 'brahma_sutras',
      chapterNumber: 1,
      verseNumber: 2,
      adhyayaNumber: 1,
      padaNumber: 1,
      sanskritVerse: 'जन्माद्यस्य यतः ।',
    },
    {
      id: 'brahma_sutra_1_2_21',
      scriptureId: 'brahma_sutras',
      chapterNumber: 2,
      verseNumber: 21,
      adhyayaNumber: 1,
      padaNumber: 2,
      sanskritVerse: 'शारीरश्चोभयेऽपि हि भेदेनैनमधीयते।',
    },
    {
      id: 'brahma_sutra_3_4_2',
      scriptureId: 'brahma_sutras',
      chapterNumber: 12,
      verseNumber: 2,
      adhyayaNumber: 3,
      padaNumber: 4,
      sanskritVerse: 'शेषत्वात्पुरुषार्थवादो यथान्येष्व् इति जैमिनिः ।',
    },
  ]);
});

test('Advaita Brahma Sutra witness parser extracts only addressed Sanskrit aphorisms', () => {
  const sample = `
    <p class="BSanskrit"><strong>१ जिज्ञासाधिकरणम् । सूत्रम् १।</strong></p>
    <p class="BSutras">अथातो ब्रह्मजिज्ञासा ॥१.१.१॥</p>
    <p class="BSutras">जन्माद्यस्य यतः ॥१.१.२॥</p>
    <p class="BSutras">५ वायुक्रियाधिकरणम् । सू॰ ९-१२ ।</p>
    <p class="commentary">Modern commentary must not be imported.</p>
    <p class="BSutras">अनावृत्तिः शब्दादनावृत्तिः शब्दात् ॥४.४.२२॥</p>
  `;
  assert.deepEqual(extractAdvaitaBrahmaSutras(sample), [
    {
      id: 'brahma_sutra_1_1_1', scriptureId: 'brahma_sutras',
      chapterNumber: 1, verseNumber: 1, adhyayaNumber: 1, padaNumber: 1,
      sanskritVerse: 'अथातो ब्रह्मजिज्ञासा ।',
    },
    {
      id: 'brahma_sutra_1_1_2', scriptureId: 'brahma_sutras',
      chapterNumber: 1, verseNumber: 2, adhyayaNumber: 1, padaNumber: 1,
      sanskritVerse: 'जन्माद्यस्य यतः ।',
    },
    {
      id: 'brahma_sutra_4_4_22', scriptureId: 'brahma_sutras',
      chapterNumber: 16, verseNumber: 22, adhyayaNumber: 4, padaNumber: 4,
      sanskritVerse: 'अनावृत्तिः शब्दादनावृत्तिः शब्दात् ।',
    },
  ]);
});

test('Vivekachudamani witness parser ignores modern headings and prose', () => {
  const sample = `
    <div class="verse-section" data-content-id="text-vivekachudamani-1" data-verse="1">
      <div class="detail-section" data-field="sanskrit"><button>Modern label</button><div class="detail-text detail-sanskrit"><vt>Devoted Dedication</vt><br>सर्ववेदान्तसिद्धान्तगोचरं तमगोचरम् ।<br>गोविन्दं परमानन्दं सद्गुरुं प्रणतोऽस्म्यहम् ॥१॥</div></div>
      <div class="detail-section" data-field="translation"><div>Modern translation is excluded.</div></div>
    </div>
    <div class="verse-section" data-content-id="text-vivekachudamani-580" data-verse="580">
      <div class="detail-section" data-field="sanskrit"><div class="detail-text detail-sanskrit">संसाराध्वनि तापभानुकिरणप्रोद्भूतदाहव्यथा ।<br>एषा शंकरभारती विजयते निर्वाणसंदायिनी ॥ ५८० ॥</div></div>
    </div>
  `;
  assert.deepEqual(extractVivekachudamaniWitness(sample), [
    {
      id: 'vivekachudamani_1_1', scriptureId: 'vivekachudamani',
      chapterNumber: 1, verseNumber: 1,
      sanskritVerse: 'सर्ववेदान्तसिद्धान्तगोचरं तमगोचरम् ।\nगोविन्दं परमानन्दं सद्गुरुं प्रणतोऽस्म्यहम् ॥१॥',
    },
    {
      id: 'vivekachudamani_1_580', scriptureId: 'vivekachudamani',
      chapterNumber: 1, verseNumber: 580,
      sanskritVerse: 'संसाराध्वनि तापभानुकिरणप्रोद्भूतदाहव्यथा ।\nएषा शंकरभारती विजयते निर्वाणसंदायिनी ॥ ५८० ॥',
    },
  ]);
});

test('Brihadaranyaka comparison parser keeps Sanskrit and canonical divisions only', () => {
  const sample = `
    <article class="introduction"><p class="advr-row advr-dev">Editorial introduction</p></article>
    <h2 class="advr-section" id="advr-s-1">प्रथमं ब्राह्मणम्</h2>
    <article class="advr-verse"><p class="advr-row advr-dev" lang="sa">उषा वा अश्वस्य मेध्यस्य शिरः ॥ १ ॥</p><p class="advr-row advr-en">Modern English meaning.</p></article>
    <article class="advr-verse"><p class="advr-row advr-dev" lang="sa">अहर्वा अश्वं पुरस्तात् ॥ २ ॥</p><p class="advr-row advr-hi">आधुनिक हिन्दी अर्थ।</p></article>
    <h2 class="advr-section" id="advr-s-2">द्वितीयं ब्राह्मणम्</h2>
    <article class="advr-verse"><p class="advr-row advr-dev" lang="sa">नैवेह किं चनाग्र आसीत् ॥ १ ॥</p></article>
  `;
  assert.deepEqual(extractBrihadaranyakaComparisonPages([sample]), [
    {
      id: 'brihadaranyaka_1_1_1', scriptureId: 'brihadaranyaka',
      chapterNumber: 1, verseNumber: 1, adhyayaNumber: 1,
      brahmanaNumber: 1, passageNumber: 1, canonicalReference: '1.1.1',
      sanskritVerse: 'उषा वा अश्वस्य मेध्यस्य शिरः ॥ १ ॥',
    },
    {
      id: 'brihadaranyaka_1_1_2', scriptureId: 'brihadaranyaka',
      chapterNumber: 1, verseNumber: 2, adhyayaNumber: 1,
      brahmanaNumber: 1, passageNumber: 2, canonicalReference: '1.1.2',
      sanskritVerse: 'अहर्वा अश्वं पुरस्तात् ॥ २ ॥',
    },
    {
      id: 'brihadaranyaka_1_2_1', scriptureId: 'brihadaranyaka',
      chapterNumber: 1, verseNumber: 3, adhyayaNumber: 1,
      brahmanaNumber: 2, passageNumber: 1, canonicalReference: '1.2.1',
      sanskritVerse: 'नैवेह किं चनाग्र आसीत् ॥ १ ॥',
    },
  ]);
});

test('Chandogya parser preserves canonical khanda addresses and flattens app verses', () => {
  const sample = `
== 1 ==
<poem>
॥ प्रथमः खण्डः ॥
ओमित्येतदक्षर[https://example.test मुद्गीथ]मुपासीत ॥ १ ॥
द्वितीयो मन्त्रः ॥ २ ॥ तृतीयो मन्त्रः ॥ ३ ॥
॥ द्वितीयः खण्डः ॥
अयं स्थानीयसङ्ख्यादोषः ॥ ४ ॥
</poem>
related material ॥ ९९ ॥
== 2 ==
<poem>
2.1 ॥ प्रथमः खण्डः॥
द्वितीयाध्यायस्य प्रथमः ॥ १ ॥
</poem>
`;
  assert.deepEqual(extractChandogyaMantras(sample), [
    {
      id: 'chandogya_1_1',
      scriptureId: 'chandogya',
      chapterNumber: 1,
      verseNumber: 1,
      adhyayaNumber: 1,
      khandaNumber: 1,
      mantraNumber: 1,
      canonicalReference: '1.1.1',
      sanskritVerse: 'ओमित्येतदक्षरमुद्गीथमुपासीत ॥ १ ॥',
    },
    {
      id: 'chandogya_1_2',
      scriptureId: 'chandogya',
      chapterNumber: 1,
      verseNumber: 2,
      adhyayaNumber: 1,
      khandaNumber: 1,
      mantraNumber: 2,
      canonicalReference: '1.1.2',
      sanskritVerse: 'द्वितीयो मन्त्रः ॥ २ ॥',
    },
    {
      id: 'chandogya_1_3',
      scriptureId: 'chandogya',
      chapterNumber: 1,
      verseNumber: 3,
      adhyayaNumber: 1,
      khandaNumber: 1,
      mantraNumber: 3,
      canonicalReference: '1.1.3',
      sanskritVerse: 'तृतीयो मन्त्रः ॥ ३ ॥',
    },
    {
      id: 'chandogya_1_4',
      scriptureId: 'chandogya',
      chapterNumber: 1,
      verseNumber: 4,
      adhyayaNumber: 1,
      khandaNumber: 2,
      mantraNumber: 1,
      sourceMantraNumber: 4,
      canonicalReference: '1.2.1',
      sanskritVerse: 'अयं स्थानीयसङ्ख्यादोषः ॥ ४ ॥',
    },
    {
      id: 'chandogya_2_1',
      scriptureId: 'chandogya',
      chapterNumber: 2,
      verseNumber: 1,
      adhyayaNumber: 2,
      khandaNumber: 1,
      mantraNumber: 1,
      canonicalReference: '2.1.1',
      sanskritVerse: 'द्वितीयाध्यायस्य प्रथमः ॥ १ ॥',
    },
  ]);
});

test('Brihadaranyaka parser preserves brahmana addresses without editorial framing', () => {
  const sample = `
== 1 ==
{{header | title = बृहदारण्यकोपनिषत् }}
॥ बृहदारण्यकोपनिषत् ॥
ॐ शान्तिः शान्तिः शान्तिः ॥
[[बृहदारण्यक उपनिषद् 1a|प्रथमोऽध्यायः]]
<inputbox>
type=fulltext
prefix=बृहदारण्यक उपनिषद्
</inputbox>
अथ प्रथमोऽध्यायः ।
'''प्रथमं ब्राह्मणम् ।'''
उषा वा अश्वस्य मेध्यस्य शिरः ।
वागेवास्य वाक् ॥ बृह.१,१.१ ॥ (शतपथब्राह्मणम् [https://example.test १०.६.४.१])
अहर्वा अश्वं पुरस्तान्महिमान्वजायत ।
समुद्र एवास्य बन्धुः ॥ १,१.२ ॥
== 2 ==
अथ द्वितीयोऽध्यायः ।
प्रथमं ब्राह्मणम्
दृब्धं ब्रह्मेत्युपास्ते ॥ बृह.२,१.१ ॥
`;
  assert.deepEqual(extractBrihadaranyakaPassages(sample), [
    {
      id: 'brihadaranyaka_1_1_1',
      scriptureId: 'brihadaranyaka',
      chapterNumber: 1,
      verseNumber: 1,
      adhyayaNumber: 1,
      brahmanaNumber: 1,
      passageNumber: 1,
      canonicalReference: '1.1.1',
      sanskritVerse: 'उषा वा अश्वस्य मेध्यस्य शिरः ।\nवागेवास्य वाक् ॥ बृह.१,१.१ ॥',
    },
    {
      id: 'brihadaranyaka_1_1_2',
      scriptureId: 'brihadaranyaka',
      chapterNumber: 1,
      verseNumber: 2,
      adhyayaNumber: 1,
      brahmanaNumber: 1,
      passageNumber: 2,
      canonicalReference: '1.1.2',
      sanskritVerse: 'अहर्वा अश्वं पुरस्तान्महिमान्वजायत ।\nसमुद्र एवास्य बन्धुः ॥ १,१.२ ॥',
    },
    {
      id: 'brihadaranyaka_2_1_1',
      scriptureId: 'brihadaranyaka',
      chapterNumber: 2,
      verseNumber: 1,
      adhyayaNumber: 2,
      brahmanaNumber: 1,
      passageNumber: 1,
      canonicalReference: '2.1.1',
      sanskritVerse: 'दृब्धं ब्रह्मेत्युपास्ते ॥ बृह.२,१.१ ॥',
    },
  ]);
});

test('Tattvabodha parser groups prose by traceable source-outline boundaries', () => {
  const sample = `
<poem>
तत्त्वबोधः
१॥० साधनचतुष्टयम्
२॥० तत्त्वविवेकः
वासुदेवेन्द्रयोगीन्द्रं नत्वा ज्ञानप्रदं गुरुम् ।
मुमुक्षूणां हितार्थाय तत्त्वबोधोऽभिधीयते ॥
१॥० साधनचतुष्टयम्
साधनचतुष्टयं किम् ?
१॥१ नित्यानित्यवस्तुविवेकः ।
१॥१॥१ विवेकः
नित्यानित्यवस्तुविवेकः कः ?
नित्यवस्त्वेकं ब्रह्म तद्व्यतिरिक्तं सर्वमनित्यम् ।
।स्मल्ल्स्किप।ह्रुले।स्मल्ल्स्किप्
</poem>
`;
  assert.deepEqual(extractTattvabodhaSections(sample), [
    {
      id: 'tattvabodha_1_1',
      scriptureId: 'tattvabodha',
      chapterNumber: 1,
      verseNumber: 1,
      sectionStart: 'introduction',
      sanskritVerse:
        'वासुदेवेन्द्रयोगीन्द्रं नत्वा ज्ञानप्रदं गुरुम् ।\nमुमुक्षूणां हितार्थाय तत्त्वबोधोऽभिधीयते ॥',
    },
    {
      id: 'tattvabodha_1_2',
      scriptureId: 'tattvabodha',
      chapterNumber: 1,
      verseNumber: 2,
      sectionStart: '1॥0',
      sanskritVerse:
        'साधनचतुष्टयम्\nसाधनचतुष्टयं किम् ?\nनित्यानित्यवस्तुविवेकः ।',
    },
    {
      id: 'tattvabodha_1_3',
      scriptureId: 'tattvabodha',
      chapterNumber: 1,
      verseNumber: 3,
      sectionStart: '1॥1॥1',
      sanskritVerse:
        'विवेकः\nनित्यानित्यवस्तुविवेकः कः ?\nनित्यवस्त्वेकं ब्रह्म तद्व्यतिरिक्तं सर्वमनित्यम् ।',
    },
  ]);
});

test('pinned source artifacts have exact, unique canonical counts', () => {
  const expected = {
    isha: 18,
    mandukya: 12,
    kena: 35,
    mundaka: 64,
    aitareya: 33,
    atmabodha: 68,
    aparokshanubhuti: 144,
    drik_drishya_viveka: 46,
    nirvana_shatkam: 6,
    ashtavakra_gita: 298,
    avadhuta_gita: 271,
    gita: 700,
    katha: 119,
    kaivalya: 26,
    prashna: 67,
    shvetashvatara: 113,
    taittiriya: 31,
    tattvabodha: 38,
    bhaja_govindam: 31,
    brahma_sutras: 555,
    vivekachudamani: 580,
    brihadaranyaka: 435,
    chandogya: 631,
  };
  for (const [id, count] of Object.entries(expected)) {
    const artifact = JSON.parse(
      fs.readFileSync(path.join(artifactDir, `${id}.json`), 'utf8'),
    );
    assert.equal(artifact.expectedUnits, count, id);
    assert.equal(artifact.extractedUnits, count, id);
    assert.deepEqual(artifact.validationErrors, [], id);
    assert.match(artifact.source.revisionUrl, /oldid=\d+$/, id);
    assert.equal(artifact.source.license, 'CC BY-SA 4.0', id);
    assert.deepEqual(
      validateUnits({ targetUnits: count }, artifact.units),
      [],
      id,
    );
    for (const unit of artifact.units) {
      assert.doesNotMatch(
        unit.sanskritVerse,
        /^(?:॥[^\n]*(?:उपनिषदि|मुण्डके|खण्डः)[^\n]*॥|इति प्रथमः खण्डः|निर्वाणषट्कम्|॥ आत्मबोधः ॥)/u,
        unit.id,
      );
    }
    if (id === 'aitareya') {
      assert.deepEqual(
        artifact.units.reduce((counts, unit) => {
          counts[unit.chapterNumber - 1] += 1;
          return counts;
        }, Array(3).fill(0)),
        [23, 6, 4],
      );
    }
    if (id === 'gita') {
      assert.equal(artifact.source.pages.length, 18);
      for (const page of artifact.source.pages) {
        assert.match(page.revisionUrl, /oldid=\d+$/, page.title);
      }
      const chapterCounts = artifact.units.reduce((counts, unit) => {
        counts[unit.chapterNumber - 1] += 1;
        return counts;
      }, Array(18).fill(0));
      assert.deepEqual(
        chapterCounts,
        [47, 72, 43, 42, 29, 47, 30, 28, 34, 42, 55, 20, 34, 27, 20, 24, 28, 78],
      );
      for (const unit of artifact.units) {
        assert.doesNotMatch(unit.sanskritVerse, /श्रीपरमात्मने नमः|ध्यायः/);
      }
    }
    if (id === 'katha') {
      assert.equal(artifact.source.pages.length, 6);
      const chapterCounts = artifact.units.reduce((counts, unit) => {
        counts[unit.chapterNumber - 1] += 1;
        return counts;
      }, Array(6).fill(0));
      assert.deepEqual(chapterCounts, [29, 25, 17, 15, 15, 18]);
      assert.equal(artifact.units.some(unit => unit.id === 'katha_6_19'), false);
      assert.match(artifact.units.find(unit => unit.id === 'katha_1_3').sanskritVerse, /॥ ३$/);
      assert.match(
        artifact.units.find(unit => unit.id === 'katha_3_2').sanskritVerse,
        /नाचिकेतं शकेमहि/,
      );
      assert.match(
        artifact.units.find(unit => unit.id === 'katha_3_11').sanskritVerse,
        /सा काष्ठा सा परा गतिः/,
      );
      for (const unit of artifact.units) {
        assert.doesNotMatch(unit.sanskritVerse, /https?:\/\//, unit.id);
      }
    }
    if (id === 'kaivalya') {
      assert.equal(artifact.units.at(-1).id, 'kaivalya_1_26');
      assert.doesNotMatch(
        artifact.units[0].sanskritVerse,
        /कैवल्योपनिषत्|शान्तिः शान्तिः/,
      );
    }
    if (id === 'mandukya') {
      assert.equal(artifact.source.revisionId, 414993);
      assert.equal(artifact.source.notes.length, 1);
      assert.doesNotMatch(
        artifact.units[0].sanskritVerse,
        /भद्रं कर्णेभिः|अथ माण्डूक्योपनिषत्|हरिः ओम्/,
      );
    }
    if (id === 'prashna') {
      assert.equal(artifact.source.pages.length, 6);
      const chapterCounts = artifact.units.reduce((counts, unit) => {
        counts[unit.chapterNumber - 1] += 1;
        return counts;
      }, Array(6).fill(0));
      assert.deepEqual(chapterCounts, [16, 13, 12, 11, 7, 8]);
      assert.match(
        artifact.units.find(unit => unit.id === 'prashna_3_4').sanskritVerse,
        /॥ ४ ॥$/,
      );
      const normalizedTwoFour = artifact.units.find(
        unit => unit.id === 'prashna_2_4',
      ).sanskritVerse;
      assert.match(normalizedTwoFour, /सर्वा एवोत्क्रमन्ते/);
      assert.match(normalizedTwoFour, /सर्वा एव प्रातिष्टन्त/);
      assert.doesNotMatch(normalizedTwoFour, /\/|प्रत्ष्ठ|प्रतिष्ट|मनष्च/);
      const thirdQuestion = artifact.units.filter(
        unit => unit.chapterNumber === 3,
      );
      assert.equal(thirdQuestion.length, 12);
      for (const unit of thirdQuestion) {
        assert.doesNotMatch(
          unit.sanskritVerse,
          /ष्च|प्रष्न|ग्रामानोतान्|अधितिष्ट|सम्पध्य|बह्यमभिधते/,
        );
      }
      assert.match(thirdQuestion[0].sanskritVerse, /कौशल्यश्चाश्वलायनः/);
      assert.match(thirdQuestion[3].sanskritVerse, /एतान् ग्रामान् एतान् ग्रामानधितिष्ठस्व/);
      assert.match(thirdQuestion[8].sanskritVerse, /सम्पद्यमानैः/);
      const fourthQuestion = artifact.units.filter(
        unit => unit.chapterNumber === 4,
      );
      assert.equal(fourthQuestion.length, 11);
      for (const unit of fourthQuestion) {
        assert.doesNotMatch(
          unit.sanskritVerse,
          /होवच|यथ गार्ग्य|तर्ह्यॆष|पस्यति|सोभ्य|वसोवृक्ष|ग्राणं|द्रष्ट |म्लोहित|प्रतिष्ट/,
        );
      }
      assert.match(fourthQuestion[6].sanskritVerse, /सोम्य वयांसि वासोवृक्षं/);
      assert.match(fourthQuestion[9].sanskritVerse, /तदच्छायमशरीरमलोहितं/);
      const fifthQuestion = artifact.units.filter(
        unit => unit.chapterNumber === 5,
      );
      assert.equal(fifthQuestion.length, 7);
      assert.match(fifthQuestion[4].sanskritVerse, /पुरुषमभिध्यायीत/);
      assert.doesNotMatch(
        fifthQuestion.map(unit => unit.sanskritVerse).join('\n'),
        /अभि-|\r/,
      );
      const sixthQuestion = artifact.units.filter(
        unit => unit.chapterNumber === 6,
      );
      assert.equal(sixthQuestion.length, 8);
      assert.match(sixthQuestion[1].sanskritVerse, /यस्मिन्नेताः षोडश कलाः/);
      assert.match(sixthQuestion[7].sanskritVerse, /योऽस्माकमविद्यायाः परं पारं तारयसीति/);
      assert.doesNotMatch(
        sixthQuestion.map(unit => unit.sanskritVerse).join('\n'),
        /यध्यहम्|सोभ्य|यस्मिन्नताः|यथ मा|परं परं/,
      );
      assert.equal(artifact.source.notes.length, 6);
      assert.equal(
        artifact.source.comparisonWitness.publisher,
        'Government of India Vedic Heritage Portal',
      );
      assert.match(
        artifact.source.comparisonWitness.url,
        /vedicheritage[.]gov[.]in\/hi\/upanishads\/prashnopanishad/,
      );
      assert.equal(
        artifact.source.collationWitness.textSource,
        'Sharada Peetham, Sringeri',
      );
      assert.match(
        artifact.source.collationWitness.url,
        /upasanayoga[.]org\/PrasU[.]htm/,
      );
      assert.equal(
        artifact.source.collationWitness.usedFor,
        'Collated Sanskrit text of Prashna 3.1–6.8',
      );
    }
    if (id === 'shvetashvatara') {
      assert.equal(artifact.source.pages.length, 6);
      const chapterCounts = artifact.units.reduce((counts, unit) => {
        counts[unit.chapterNumber - 1] += 1;
        return counts;
      }, Array(6).fill(0));
      assert.deepEqual(chapterCounts, [16, 17, 21, 22, 14, 23]);
      for (const unit of artifact.units) {
        assert.doesNotMatch(unit.sanskritVerse, /शान्तिः शान्तिः|ध्यायः/);
      }
      const text = artifact.units.map(unit => unit.sanskritVerse).join('\n');
      assert.match(text, /पञ्चयोन्युग्रवक्रां/);
      assert.match(text, /क्षीणैः क्लेशैर्जन्ममृत्युप्रहाणिः/);
      assert.match(text, /मूर्तिर्न दृश्यते/);
      assert.match(text, /पश्येन्निगूढवत्/);
      assert.match(text, /यो देवोऽग्नौ योऽप्सु/);
      assert.match(text, /या ते रुद्र शिवा तनूरघोराऽपापकाशिनी/);
      assert.match(text, /यामिषुं गिरिशन्त हस्ते/);
      assert.match(text, /त्वं स्त्री त्वं पुमानसि/);
      assert.match(text, /तस्यावयवभूतैस्तु/);
      assert.match(text, /क्षरं त्वविद्या ह्यमृतं तु विद्या/);
      assert.match(text, /यद्यच्छरीरमादत्ते तेन तेन स युज्यते/);
      assert.match(text, /निष्कलं निष्क्रियं शान्तं निरवद्यं निरञ्जनम्/);
      assert.match(text, /अमृतस्य परं सेतुं दग्धेन्धनमिवानलम्/);
      assert.doesNotMatch(
        text,
        /वक्त्रां|क्लेशेर्जन्म|मूर्तिनर्दृश्यते|पश्यन्निगूढवत्|ॊ|रुद्रा शिवा|गिरिशतं|त्वं स्त्री पुमानसि|तस्यवयव|त्वविद्यां|तेने तेने|निष्क्रियंशान्तं|परंसेतुं|दग्धेन्दन/,
      );
      assert.equal(artifact.source.notes.length, 3);
      assert.match(
        artifact.source.comparisonWitness.url,
        /gretil[.]sub[.]uni-goettingen[.]de\/gretil\/1_sanskr\/1_veda\/4_upa\/svetu_au[.]htm/,
      );
      assert.equal(artifact.source.supportingWitnesses.length, 3);
      assert.equal(
        artifact.source.supportingWitnesses[2].publisher,
        'Government of India Vedic Heritage Portal',
      );
    }
    if (id === 'taittiriya') {
      assert.equal(artifact.source.pages.length, 3);
      const chapterCounts = artifact.units.reduce((counts, unit) => {
        counts[unit.chapterNumber - 1] += 1;
        return counts;
      }, Array(3).fill(0));
      assert.deepEqual(chapterCounts, [12, 9, 10]);
      for (const unit of artifact.units) {
        assert.doesNotMatch(unit.sanskritVerse, /भाष्यम्|तैत्तिरीयकसारस्य/);
      }
      assert.equal(artifact.source.notes.length, 3);
      assert.match(
        artifact.source.completenessWitness.url,
        /vedicheritage[.]gov[.]in\/upanishads\/taittiriya-upanishadsbhighu-valli/,
      );
      const finalAnuvaka = artifact.units.find(
        unit => unit.id === 'taittiriya_3_10',
      ).sanskritVerse;
      assert.equal((finalAnuvaka.match(/॥\s*[१-६]\s*॥/g) || []).length, 6);
      assert.match(finalAnuvaka, /इत्युपनिषत् ॥ ६ ॥$/);
    }
    if (id === 'tattvabodha') {
      assert.equal(artifact.source.revisionId, 212537);
      assert.equal(artifact.source.notes.length, 3);
      assert.match(artifact.source.comparisonWitness.url, /tattvabodharearranged[.]html$/);
      assert.deepEqual(
        artifact.units.reduce((counts, unit) => {
          counts[unit.chapterNumber - 1] += 1;
          return counts;
        }, Array(6).fill(0)),
        [7, 7, 6, 6, 7, 5],
      );
      assert.equal(new Set(artifact.units.map(unit => unit.sectionStart)).size, 38);
      for (const unit of artifact.units) {
        assert.doesNotMatch(unit.sanskritVerse, /स्मल्ल्स्किप|ह्रुले|वर्गः|गच्च्हति/);
      }
      assert.equal(
        (artifact.units.find(unit => unit.id === 'tattvabodha_3_6').sanskritVerse.match(/तद्यथा मदीयत्वेन/g) || []).length,
        1,
      );
    }
    if (id === 'bhaja_govindam') {
      assert.equal(artifact.source.notes.length, 3);
      assert.equal(artifact.units.at(-1).id, 'bhaja_govindam_1_31');
      assert.doesNotMatch(
        artifact.units[0].sanskritVerse,
        /हरे कृष्ण|हरे राम/,
      );
      assert.doesNotMatch(
        artifact.units.find(unit => unit.id === 'bhaja_govindam_1_13').sanskritVerse,
        /द्वादशमञ्जरिकाभिरशेषः|१२अ/,
      );
      assert.match(
        artifact.units.find(unit => unit.id === 'bhaja_govindam_1_29').sanskritVerse,
        /विहिता रीतिः/,
      );
      assert.match(
        artifact.units.find(unit => unit.id === 'bhaja_govindam_1_31').sanskritVerse,
        /निर्भर भक्तः/,
      );
    }
    if (id === 'brahma_sutras') {
      assert.equal(artifact.source.pages.length, 16);
      assert.equal(artifact.source.notes.length, 2);
      assert.equal(artifact.source.comparisonWitness.publicDomainText, true);
      assert.match(artifact.source.comparisonWitness.url, /Brahma[.]Sutra[.]Slokas[.]html$/);
      assert.deepEqual(
        artifact.units.reduce((counts, unit) => {
          counts[unit.chapterNumber - 1] += 1;
          return counts;
        }, Array(16).fill(0)),
        [31, 32, 43, 28, 37, 45, 53, 22, 27, 41, 66, 52, 19, 21, 16, 22],
      );
    }
    if (id === 'vivekachudamani') {
      assert.equal(artifact.source.notes.length, 2);
      assert.equal(artifact.source.comparisonWitness.publicDomainText, true);
      assert.equal(artifact.units[0].id, 'vivekachudamani_1_1');
      assert.equal(artifact.units.at(-1).id, 'vivekachudamani_1_580');
      for (const unit of artifact.units) {
        assert.doesNotMatch(unit.sanskritVerse, /Devoted Dedication|Modern translation/);
      }
    }
    if (id === 'brihadaranyaka') {
      assert.equal(artifact.source.notes.length, 3);
      assert.equal(artifact.source.comparisonWitness.publicDomainText, true);
      assert.equal(artifact.source.comparisonWitness.pages.length, 6);
      assert.deepEqual(
        artifact.units.reduce((counts, unit) => {
          counts[unit.chapterNumber - 1] += 1;
          return counts;
        }, Array(6).fill(0)),
        [80, 66, 92, 92, 30, 75],
      );
      assert.equal(
        new Set(artifact.units.map(unit => unit.canonicalReference)).size,
        435,
      );
      assert.equal(
        artifact.units.some(unit => unit.canonicalReference === '3.9.28'),
        true,
      );
    }
    if (id === 'chandogya') {
      assert.equal(artifact.source.pages.length, 8);
      assert.equal(artifact.source.notes.length, 3);
      assert.deepEqual(
        artifact.units.reduce((counts, unit) => {
          counts[unit.chapterNumber - 1] += 1;
          return counts;
        }, Array(8).fill(0)),
        [104, 82, 95, 79, 89, 69, 51, 62],
      );
      assert.equal(new Set(artifact.units.map(unit => unit.canonicalReference)).size, 631);
      assert.equal(
        artifact.units.filter(unit => unit.sourceMantraNumber != null).length,
        2,
      );
    }
  }
});

test('new Kena 1.9 curation is pinned, complete and uniquely addressed', () => {
  const fixture = JSON.parse(
    fs.readFileSync(
      path.join(__dirname, '..', '..', 'atmadeepa', 'assets', 'content', 'ui_fixture.json'),
      'utf8',
    ),
  );
  const source = JSON.parse(
    fs.readFileSync(path.join(artifactDir, 'kena.json'), 'utf8'),
  );
  const rows = fixture.verses.filter(verse => verse.id === 'kena_1_9');
  assert.equal(rows.length, 1);
  const verse = rows[0];
  assert.equal(
    verse.sanskritVerse,
    source.units.find(unit => unit.id === 'kena_1_9').sanskritVerse,
  );
  for (const locale of ['hi', 'ne']) {
    assert.equal(verse.translations[locale].reviewStatus, 'reviewed', locale);
    assert.match(verse.translations[locale].source, /revision 407400/, locale);
    for (const field of ['meaning', 'commentary', 'contemplation', 'anvaya']) {
      assert.ok(verse.translations[locale][field].trim(), `${locale}.${field}`);
    }
    assert.equal(
      verse.translations[locale].words.length,
      verse.wordBreakdown.length,
      locale,
    );
  }
});
