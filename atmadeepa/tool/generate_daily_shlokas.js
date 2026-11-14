const fs = require('fs');
const path = require('path');

const fixturePath = path.join(__dirname, '../assets/content/ui_fixture.json');
const fixture = JSON.parse(fs.readFileSync(fixturePath, 'utf8'));
const verseMap = new Map();
fixture.verses.forEach(v => verseMap.set(v.id, v));

console.log('Loaded ' + verseMap.size + ' verses.');

// Month lengths in leap year
const daysInMonths = [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
const seasons = [
  'Shishira (शीशिर - Winter)',
  'Shishira to Vasanta (शिशिर/वसन्त)',
  'Vasanta (वसन्त - Spring)',
  'Vasanta to Grishma (वसन्त/ग्रीष्म)',
  'Grishma (ग्रीष्म - Summer)',
  'Grishma to Varsha (ग्रीष्म/वर्षा)',
  'Varsha (वर्षा - Monsoon)',
  'Varsha (वर्षा - Monsoon)',
  'Sharad (शरद् - Autumn)',
  'Sharad to Hemanta (शरद्/हेमन्त)',
  'Hemanta (हेमन्त - Pre-Winter)',
  'Hemanta to Shishira (हेमन्त/शिशिर)'
];

const usedIds = new Set();

function pick(id, scriptureId, theme, themeSanskrit, occasion = null) {
  if (!verseMap.has(id)) {
    throw new Error('Verse ID not found in fixture: ' + id);
  }
  if (usedIds.has(id)) {
    throw new Error('Duplicate verse ID in calendar: ' + id);
  }
  usedIds.add(id);
  const verse = verseMap.get(id);
  return {
    verseId: id,
    scriptureId: scriptureId || verse.scriptureId,
    theme,
    themeSanskrit,
    occasion
  };
}

// Build 366 entries
const entries = [];

// -------------------------------------------------------------
// MONTH 1: January (31 days) - Shishira Ritu (Winter)
// Dawn of Spiritual Inquiry & The Four Qualifications
// -------------------------------------------------------------
entries.push(pick('isha_1', 'isha', 'The Inhabiting Divine Presence in All', 'ईशावास्यमिदं सर्वम्', 'New Year Auspicious Sankalpa'));
entries.push(pick('taittiriya_1_1', 'taittiriya', 'Vedic Peace Invocations for Seekers', 'शान्तिमन्त्रः - शं नो मित्रः', 'New Year Shanti'));
entries.push(pick('tattvabodha_1_1', 'tattvabodha', 'Salutation to the Guru who Bestows Knowledge', 'गुरु-मङ्गलाचरणम्'));
entries.push(pick('tattvabodha_1_2', 'tattvabodha', 'The Four Qualifications of a Seeker', 'साधनचतुष्टयम्'));
entries.push(pick('tattvabodha_1_3', 'tattvabodha', 'Discrimination of the Eternal from the Ephemeral', 'नित्यानित्यवस्तुविवेकः'));
entries.push(pick('tattvabodha_1_4', 'tattvabodha', 'Dispassion for Transient Fruits of Enjoyment', 'इहामुत्रार्थफलभोगविरागः'));
entries.push(pick('tattvabodha_1_5', 'tattvabodha', 'The Sixfold Inner Wealth of Equanimity', 'शमादिषट्कसम्पत्तिः'));
entries.push(pick('tattvabodha_1_6', 'tattvabodha', 'The Burning Yearning for Liberation', 'मुमुक्षुत्वम्'));
entries.push(pick('tattvabodha_1_7', 'tattvabodha', 'Inquiry into the Truth of Existence', 'तत्त्वविवेकः'));
entries.push(pick('isha_2', 'isha', 'Selfless Action and Hundred Years of Life', 'कुर्वन्नेवेह कर्माणि'));
entries.push(pick('isha_3', 'isha', 'The Peril of Slaying the Spirit', 'असुर्या नाम ते लोकाः'));
entries.push(pick('katha_3_14', 'katha', 'Arise! Awake! Seek the Wise & Realize!', 'उत्तिष्ठत जाग्रत प्राप्य वरान्निबोधत', 'National Youth Day / Swami Vivekananda Jayanti'));
entries.push(pick('isha_4', 'isha', 'The Self Swifter Than the Speed of Mind', 'अनेजदेकं मनसो जवीयो'));
entries.push(pick('gita_8_24', 'gita', 'Devayana: The Northern Solar Path of Light', 'देवयानः - उत्तरायण-प्रयाणम्', 'Makara Sankranti / Uttarayana'));
entries.push(pick('isha_16', 'isha', 'Prayer to the Sun: I Am That Supreme Being!', 'योऽसावसौ पुरुषः सोऽहमस्मि', 'Magha Mela / Pongal / Solar Ingress'));
entries.push(pick('isha_5', 'isha', 'It Moves and Moves Not; Near and Far', 'तदेजति तन्नैजति तद्दूरे तद्वन्तिके'));
entries.push(pick('isha_6', 'isha', 'Seeing All Beings in the Self: Beyond Grief', 'यस्तु सर्वाणि भूतान्यात्मन्येवानुपश्यति'));
entries.push(pick('isha_7', 'isha', 'Where is Delusion or Sorrow for the Knower?', 'तत्र को मोहः कः शोक एकत्वमनुपश्यतः'));
entries.push(pick('isha_8', 'isha', 'The Pure, Luminous, and Bodiless Self', 'स पर्यगाच्छुक्रमकायमव्रणम्'));
entries.push(pick('isha_9', 'isha', 'Harmonizing Action and Contemplation', 'विद्याविद्या-समन्वयः'));
entries.push(pick('isha_11', 'isha', 'Crossing Death Through Karma, Attaining Immortality', 'विद्यां चाविद्यां च यस्तद्वेदोभयं सह'));
entries.push(pick('tattvabodha_2_1', 'tattvabodha', 'The Three Bodies of the Individual', 'शरीरत्रयम्'));
entries.push(pick('tattvabodha_2_2', 'tattvabodha', 'The Physical Gross Body born of Elements', 'स्थूलशरीरम्'));
entries.push(pick('tattvabodha_2_3', 'tattvabodha', 'The Subtle Body of Mind and Pranas', 'सूक्ष्मशरीरम्'));
entries.push(pick('tattvabodha_2_4', 'tattvabodha', 'The Causal Body of Ignorance', 'कारणशरीरम्'));
entries.push(pick('tattvabodha_2_5', 'tattvabodha', 'The Five Concentric Sheaths of Identity', 'पञ्चकोशाः'));
entries.push(pick('isha_15', 'isha', 'Unveil the Golden Face of Truth', 'हिरण्मयेन पात्रेण सत्यस्यापिहितं मुखम्'));
entries.push(pick('tattvabodha_3_1', 'tattvabodha', 'The Waking State of Consciousness', 'जाग्रदवस्था'));
entries.push(pick('tattvabodha_3_2', 'tattvabodha', 'The Dream State of Subtle Creation', 'स्वप्नावस्था'));
entries.push(pick('tattvabodha_3_3', 'tattvabodha', 'The Deep Sleep of Undifferentiated Peace', 'सुषुप्त्यवस्था'));
entries.push(pick('tattvabodha_3_4', 'tattvabodha', 'Turiya: The Changeless Witnessing Fourth', 'तुरीयम्'));

console.log('Month 1 entries:', entries.length);

// -------------------------------------------------------------
// MONTH 2: February (29 days) - Shishira to Vasanta
// The Seer & The Seen: Formless Shiva Consciousness
// -------------------------------------------------------------
entries.push(pick('drik_drishya_1_1', 'drik_drishya_viveka', 'The Eye is the Seer, the Mind is Seen', 'रूपं दृश्यं लोचनं दृक्'));
entries.push(pick('drik_drishya_1_2', 'drik_drishya_viveka', 'The Eye Perceives Diversity, Remaining One', 'नेत्रैकत्वं रूपनानात्वम्'));
entries.push(pick('drik_drishya_1_3', 'drik_drishya_viveka', 'The Witness of the Eye and Mind', 'मनसो दृक् साक्षी'));
entries.push(pick('drik_drishya_1_4', 'drik_drishya_viveka', 'Thoughts Arise and Dissolve Before the Witness', 'चित्तवृत्तीनां साक्षी'));
entries.push(pick('kena_1_5', 'kena', 'That Which Speech Cannot Express: Brahman', 'यद्वाचाऽनभ्युदितं येन वागभ्युद्यते', 'Vasant Panchami / Saraswati Puja'));
entries.push(pick('drik_drishya_1_5', 'drik_drishya_viveka', 'The Self Ever Shines by Its Own Light', 'स्वयंप्रकाश आत्मा'));
entries.push(pick('drik_drishya_1_6', 'drik_drishya_viveka', 'The Mind Reflects Pure Awareness', 'चिच्छाया'));
entries.push(pick('atmabodha_1_1', 'atmabodha', 'Treatise for the Pure-Hearted Seeker', 'तपोभिः क्षीणपापानाम्'));
entries.push(pick('atmabodha_1_2', 'atmabodha', 'Knowledge Alone is the Direct Means to Freedom', 'बोधो हि साक्षात् मोक्षैकसाधनम्'));
entries.push(pick('atmabodha_1_3', 'atmabodha', 'Action Cannot Dispel Ignorance; Knowledge Dispels It', 'अविरोधितया कर्म नाविद्यां विनिवर्तयेत्'));
entries.push(pick('atmabodha_1_4', 'atmabodha', 'The Sun Behind the Clouds of Ignorance', 'मेघावरणम्'));
entries.push(pick('atmabodha_1_5', 'atmabodha', 'Purifying the Waters of the Mind', 'चित्तशुद्धिः'));
entries.push(pick('atmabodha_1_6', 'atmabodha', 'The Dream-World Ceases Upon Awakening', 'संसारः स्वप्नतुल्यो हि'));
entries.push(pick('atmabodha_1_7', 'atmabodha', 'The Silver in Mother-of-Pearl: Dissolving Illusion', 'शुक्तिकायां रजतम्'));
entries.push(pick('nirvana_shatkam_1', 'nirvana_shatkam', 'I am not Mind, Intellect, Memory, or Ego: Shivoham!', 'मनोबुद्ध्यहङ्कारचित्तानि नाहम्', 'Maha Shivaratri Season / Pure Awareness'));
entries.push(pick('nirvana_shatkam_2', 'nirvana_shatkam', 'Beyond Prana, Bodily Constituents, and Senses', 'न च प्राणसंज्ञो न वै पञ्चवायुः', 'Maha Shivaratri / Shivoham'));
entries.push(pick('nirvana_shatkam_3', 'nirvana_shatkam', 'Free from Raga, Dvesha, Greed, and Delusion', 'न मे द्वेषरागौ न मे लोभमोहौ', 'Maha Shivaratri / Shivoham'));
entries.push(pick('nirvana_shatkam_4', 'nirvana_shatkam', 'Beyond Merit, Sin, Pleasure, Pain, and Mantras', 'न पुण्यं न पापं न सौख्यं न दुःखम्', 'Maha Shivaratri / Shivoham'));
entries.push(pick('nirvana_shatkam_5', 'nirvana_shatkam', 'Untouched by Death, Doubt, Caste, or Bonds', 'न मृत्युर्न शङ्का न मे जातिभेदः', 'Maha Shivaratri / Shivoham'));
entries.push(pick('nirvana_shatkam_6', 'nirvana_shatkam', 'I am All-Pervading, Formless Shiva Consciousness!', 'अहं निर्विकल्पो निराकाररूपो', 'Maha Shivaratri Pinnacle / Shivoham'));
entries.push(pick('kaivalya_1_1', 'kaivalya', 'Ashvalayana Approaches Brahma for Highest Truth', 'अथाश्वलायनो भगवन्तं परमेष्ठिनमुपसमेत्य'));
entries.push(pick('kaivalya_1_2', 'kaivalya', 'Knowing the Truth through Faith, Devotion & Dhyana', 'श्रद्धाभक्तिध्यानयोगादवेहि'));
entries.push(pick('kaivalya_1_3', 'kaivalya', 'Not by Wealth or Progeny, but by Renunciation', 'त्यागेनैके अमृतत्वमानशुः'));
entries.push(pick('kaivalya_1_6', 'kaivalya', 'Meditating upon the Heart Cave Divine', 'हृत्पुण्डरीकं विरजं विशुद्धम्'));
entries.push(pick('kaivalya_1_18', 'kaivalya', 'The Ever-Blissful Shiva Witness of the Three States', 'त्रिषु धामसु यद् भोग्यं भोक्ता भोगश्च यद् भवेत्'));
entries.push(pick('kaivalya_1_19', 'kaivalya', 'From Me All is Born, In Me All Abides: I am Brahman', 'मय्येव सकलं जातं मयि सर्वं प्रतिष्ठितम्'));
entries.push(pick('shvetashvatara_3_11', 'shvetashvatara', 'All Faces, Heads, and Necks are the All-Pervading Lord', 'सर्वाननशिरोग्रीवः सर्वभूतगुहाशयः'));
entries.push(pick('shvetashvatara_4_10', 'shvetashvatara', 'Nature is Maya, and Maheshvara is the Lord of Maya', 'मायां तु प्रकृतिं विद्धि मायिनं तु महेश्वरम्'));
entries.push(pick('kaivalya_1_21', 'kaivalya', 'Without Hands or Feet, Grasping All: The Unattached Witness', 'अपाणिपादोऽहमचिन्त्यशक्तिः', 'Adhika Dina / Leap Day Sacred Transcendence'));

console.log('Month 2 entries:', entries.length);

// -------------------------------------------------------------
// MONTH 3: March (31 days) - Vasanta Ritu (Spring)
// Conquering Death: Katha Upanishad
// -------------------------------------------------------------
const kathaMarchVerses = [
  ['katha_1_1', 'Nachiketas Earnest Resolve', 'नचिकेता-सङ्कल्पः'],
  ['katha_1_2', 'Shraddha Enters the Heart of Nachiketa', 'श्रद्धाविवेश'],
  ['katha_1_3', 'Nachiketa Reaches the Abode of Yama', 'यमलोक-गमनम्'],
  ['katha_2_1', 'The Two Paths: The Good (Shreyas) and The Pleasant (Preyas)', 'श्रेयश्च प्रेयश्च'],
  ['katha_2_2', 'The Wise Chooses Shreyas, the Ignorant Chooses Preyas', 'श्रेयो हि धीरोऽभि प्रेयसो वृणीते'],
  ['katha_2_3', 'Nachiketa Rejects the Snares of Worldly Desires', 'कामत्यागः'],
  ['katha_2_4', 'Vidya and Avidya Lead to Contrary Goals', 'दूरमेते विपरीते विषूची अविद्या या च विद्या'],
  ['katha_2_5', 'The Blind Leading the Blind into Delusion', 'अन्धेनैव नीयमाना यथान्धाः'],
  ['katha_2_6', 'The Worldly Mind Thinks This World Alone Exists', 'अयं लोको नास्ति पर इति मानी'],
  ['katha_2_7', 'Rare is the Teacher, Rare is the Knower of the Self', 'आश्चर्यो वक्ता कुशलोऽस्य लब्धा'],
  ['katha_2_8', 'The Self Cannot be Understood Through Mere Debates', 'न नरेणावरोक्त एष सुविज्ञेयो'],
  ['katha_2_12', 'By Contemplating the Inner Deity, Grief and Joy are Vanquished', 'मत्वा धीरो हर्षशोकौ जहाति'],
  ['katha_2_14', 'Nachiketa Inquires of That Which Transcends Past and Future', 'अन्यत्र धर्मादन्यत्राधर्मात्'],
  ['katha_2_15', 'Omkara: The Highest Goal Declared by All the Vedas', 'सर्वे वेदा यत्पदमामनन्ति... ओमित्येतत्'],
  ['katha_2_18', 'The Knower is Never Born, Nor Does It Ever Die', 'न जायते म्रियते वा विपश्चित्'],
  ['katha_2_19', 'The Self Neither Slays Nor is Slain', 'हन्ता चेन्मन्यते हन्तुं... नायं हन्ति न हन्यते'],
  ['katha_2_20', 'Subtler than Subtle, Vaster than Vast, Residing in the Heart', 'अणोरणीयान्महतो महीयान्'],
  ['katha_2_23', 'The Self Reveals Itself to the One Who Chooses It', 'यमेवैष वृणुते तेन लभ्यः'],
  ['katha_3_1', 'The Two Inhabitants of the Heart Cave', 'ऋतं पिबन्तौ सुकृतस्य लोके'],
  ['katha_3_3', 'The Chariot Analogy: Self is Rider, Body is the Chariot', 'आत्मानँ रथिनं विद्धि शरीरँ रथमेव तु', 'Spring Equinox / Balance of Being'],
  ['katha_3_4', 'Senses are the Horses, Sense-Objects the Path', 'इन्द्रियाणि हयानाहुर्विषयांस्तेषु गोचरान्', 'Spring Equinox / Cosmic Harmony'],
  ['katha_3_9', 'The Wise Charioteer Reaches the Supreme Abode of Vishnu', 'तद्विष्णोः परमं पदम्'],
  ['katha_3_10', 'Hierarchy of Being: Higher than Mind is Intellect', 'इन्द्रियेभ्यः परा ह्यर्था'],
  ['katha_3_15', 'Soundless, Touchless, Formless: Conquering Death', 'अशब्दमस्पर्शमरूपमव्ययम्'],
  ['katha_4_1', 'The Creator Pierced Senses Outward; The Wise Looks Inward', 'पराञ्चि खानि व्यतृणत् स्वयम्भूः'],
  ['katha_4_3', 'That by Which One Knows Forms and Flavors: This is That!', 'येन रूपं रसं गन्धम्... एतद्वै तत्'],
  ['katha_4_10', 'What is Here is Also There: Perception of Oneness', 'यदेवेह तदमुत्र यदमुत्र तदन्विह'],
  ['katha_4_12', 'The Purusha in the Heart like a Smokeless Flame', 'अङ्गुष्ठमात्रः पुरुषो मध्य आत्मनि तिष्ठति'],
  ['katha_5_1', 'The City of Eleven Gates of the Unborn Lord', 'पुरमेकादशद्वारमजस्यावक्रचेतसः'],
  ['katha_5_15', 'There the Sun Shines Not: By Its Light Alone All Shines', 'न तत्र सूर्यो भाति न चन्द्रतारकम्'],
  ['katha_6_1', 'The Cosmic Ashvattha Tree with Roots Above and Branches Below', 'ऊर्ध्वमूलोऽवाक्शाख एषोऽश्वत्थः सनातनः']
];

kathaMarchVerses.forEach(v => entries.push(pick(v[0], 'katha', v[1], v[2], v[3] || null)));
console.log('Month 3 entries:', entries.length);

// -------------------------------------------------------------
// MONTH 4: April (30 days) - Vasanta to Grishma
// The Fire of Discrimination: Shankara & Mandukya
// -------------------------------------------------------------
entries.push(pick('vivekachudamani_1_1', 'vivekachudamani', 'Salutation to Sri Govinda: The Supreme Non-Dual Bliss', 'सर्ववेदान्तसिद्धान्तगोचरम्'));
entries.push(pick('vivekachudamani_1_2', 'vivekachudamani', 'Human Birth is the Rarest Privilege in Creation', 'जन्तूनां नरजन्म दुर्लभम्'));
entries.push(pick('vivekachudamani_1_20', 'vivekachudamani', 'Brahman Alone is Real, the Universe is Unreal Appearance', 'ब्रह्म सत्यं जगन्मिथ्येत्येवंरूपो विनिश्चयः', 'Mahavakya of Discrimination'));
entries.push(pick('vivekachudamani_2_1', 'vivekachudamani', 'Adhyasa: The Superimposition of the Non-Self upon the Self', 'अध्यासनिरूपणम्'));
entries.push(pick('gita_4_7', 'gita', 'Whenever Righteousness Declines, I Manifest Myself', 'यदा यदा हि धर्मस्य ग्लानिर्भवति भारत', 'Chaitra Navaratri / Rama Navami'));
entries.push(pick('vivekachudamani_3_1', 'vivekachudamani', 'The Nature of the Atman as Pure Witnessing Consciousness', 'साक्षिस्वरूपम्'));
entries.push(pick('vivekachudamani_4_1', 'vivekachudamani', 'Severing the Knot of Ignorance with the Sword of Discrimination', 'विवेकखड्गेन छिन्धि'));
entries.push(pick('vivekachudamani_5_1', 'vivekachudamani', 'The State of Jivanmukti: Living Free in Absolute Peace', 'जीवन्मुक्तिसुखम्'));
entries.push(pick('aparokshanubhuti_1_1', 'aparokshanubhuti', 'Salutation to Sri Hari: Supreme Bliss and Inner Teacher', 'श्रीहरिं परमानन्दमुपदेष्टारमीश्वरम्'));
entries.push(pick('aparokshanubhuti_1_2', 'aparokshanubhuti', 'Direct Experience for the Liberation of the Bound', 'अपरोक्षानुभूतिर्वै प्रोच्यते मोक्षसिद्धये'));
entries.push(pick('aparokshanubhuti_2_1', 'aparokshanubhuti', 'As Gold Endures in All Ornaments, Brahman Endures in All', 'सुवर्णाज्जायमानस्य सुवर्णत्वं च शाश्वतम्'));
entries.push(pick('aparokshanubhuti_3_1', 'aparokshanubhuti', 'The Wave is Nothing Other Than the Water of the Ocean', 'तरङ्गस्तरलोदकम्'));
entries.push(pick('aparokshanubhuti_3_2', 'aparokshanubhuti', 'The Clay Alone Exists in All Earthen Vessels', 'मृत्तिका विवर्ताः'));
entries.push(pick('mandukya_1', 'mandukya', 'Omkara is Verily All That Was, Is, and Shall Be!', 'ओमित्येतदक्षरमिदं सर्वम्', 'Solar New Year / Mesha Sankranti'));
entries.push(pick('mandukya_2', 'mandukya', 'All This is Brahman, and This Atman is Brahman', 'सर्वं ह्येतद् ब्रह्म अयमात्मा ब्रह्म', 'Mahavakya Revelation'));
entries.push(pick('mandukya_3', 'mandukya', 'First Quarter: Waking Consciousness (Vaishvanara)', 'जागरितस्थानो बहिष्प्रज्ञः'));
entries.push(pick('mandukya_4', 'mandukya', 'Second Quarter: Dream Consciousness (Taijasa)', 'स्वप्नस्थानोऽन्तःप्रज्ञः'));
entries.push(pick('mandukya_5', 'mandukya', 'Third Quarter: Deep Sleep Peace (Prajna)', 'सुषुप्तस्थान एकीभूतः प्रज्ञानघनः'));
entries.push(pick('mandukya_6', 'mandukya', 'The Inner Controller and Origin of All Experiences', 'एष सर्वेश्वर एष सर्वज्ञ एषोऽन्तर्यामी'));
entries.push(pick('mandukya_7', 'mandukya', 'Turiya: Unseen, Ineffable, Pure Non-Dual Self: Realize Him!', 'शान्तं शिवमद्वैतं चतुर्थं मन्यन्ते स आत्मा स विज्ञेयः', 'Pinnacle of Non-Duality'));
entries.push(pick('mandukya_8', 'mandukya', 'The Syllable Om Corresponding to the Four States', 'सोऽयमात्माध्यक्षरमोङ्कारोऽधिमात्रम्'));
entries.push(pick('mandukya_9', 'mandukya', 'The Letter A: Attainment of All Desires in Waking Awareness', 'जागरितस्थानो वैश्वानरोऽकारः'));
entries.push(pick('mandukya_10', 'mandukya', 'The Letter U: Exaltation of Knowledge in Dream Awareness', 'स्वप्नस्थानस्तैजस उकारः'));
entries.push(pick('mandukya_11', 'mandukya', 'The Letter M: Measure and Merging in Deep Sleep Awareness', 'सुषुप्तस्थानः प्राज्ञो मकारः'));
entries.push(pick('mandukya_12', 'mandukya', 'The Soundless Amatra Om: Non-Dual Blissful Peace Eternal', 'अमात्रश्चतुर्थोऽव्यवहार्यः प्रपञ्चोपशमः शिवोऽद्वैत एवम्', 'Adi Shankaracharya Jayanti Tribute'));
entries.push(pick('atmabodha_1_8', 'atmabodha', 'The Clay Vessel Analogy: The World Arises and Merges in Brahman', 'आकाश इव सर्वगतः'));
entries.push(pick('atmabodha_1_9', 'atmabodha', 'The Sky is Untouched by Passing Clouds: The Stainless Atman', 'सर्वोपाधिविनिर्मुक्तः'));
entries.push(pick('atmabodha_1_10', 'atmabodha', 'Like Water in Mirages, Worldly Delusion Vanishes', 'मृगतृष्णिका'));
entries.push(pick('atmabodha_2_1', 'atmabodha', 'The Space in a Jar Merges in Cosmic Space upon Shattering', 'घटाकाश-महाकाश-भेदः'));
entries.push(pick('atmabodha_2_2', 'atmabodha', 'The Five Sheaths Discarded: The Effulgent Jewel of the Self', 'पञ्चकोशातिक्तिः'));

console.log('Month 4 entries:', entries.length);

// -------------------------------------------------------------
// MONTH 5: May (31 days) - Grishma Ritu (Summer)
// Unconditional Freedom: Ashtavakra, Avadhuta & Brahma Sutras
// -------------------------------------------------------------
entries.push(pick('ashtavakra_1_1', 'ashtavakra_gita', 'King Janaka Asks: How is Knowledge and Freedom Attained?', 'कथं ज्ञानमवाप्नोति कथं मुक्तिर्भविष्यति', 'Buddha Purnima / Wisdom Awakening'));
entries.push(pick('ashtavakra_1_2', 'ashtavakra_gita', 'If You Long for Freedom, Shun Senses Like Poison', 'मुक्तिमिच्छसि चेत्तात विषयान्विषवत्त्यज'));
entries.push(pick('ashtavakra_1_3', 'ashtavakra_gita', 'You are Not Earth, Water, Fire, Wind, or Space: You are Awareness!', 'न पृथ्वी न जलं नाग्निर्न वायुर्द्यौर्न वा भवान्'));
entries.push(pick('ashtavakra_1_4', 'ashtavakra_gita', 'Detach Yourself from the Body and Rest in Awareness this Very Instant!', 'यदि देहं पृथक् कृत्य चिति विश्राम्य तिष्ठसि'));
entries.push(pick('ashtavakra_1_5', 'ashtavakra_gita', 'You Do Not Belong to Any Caste or Stage of Life: You are Unattached', 'न त्वं विप्रादिको वर्णो नाश्रमी नाक्षगोचरः'));
entries.push(pick('ashtavakra_1_11', 'ashtavakra_gita', 'You Alone are the Solitary Witness of All That Is: Be Ever Happy!', 'एको द्रष्टासि सर्वस्य मुक्तप्रायोऽसि सर्वदा'));
entries.push(pick('ashtavakra_2_1', 'ashtavakra_gita', 'Janaka Realizes: Spotless, Peaceful, Beyond Nature am I!', 'अहो निरञ्जनः शान्तो बोधोऽहं प्रकृतेः परः'));
entries.push(pick('ashtavakra_2_2', 'ashtavakra_gita', 'As Cloth is Only Threads, the Universe is Only Awareness', 'यथा न तोयतो भिन्नास्तरङ्गाः फेनबुद्बुदाः'));
entries.push(pick('ashtavakra_18_1', 'ashtavakra_gita', 'Praise to That Peace in Which All Doubts and Duality Dissolve', 'यस्य बोधोदये तावत् स्वप्नवद्भवति भ्रमः'));
entries.push(pick('avadhuta_1_1', 'avadhuta_gita', 'By the Grace of the Divine Alone Awakens the Desire for Non-Duality', 'ईश्वराद्यनुग्रहादेवेच्छा पुंसां प्रजायते'));
entries.push(pick('avadhuta_1_2', 'avadhuta_gita', 'All This is Pervaded by the Self within the Self Alone', 'येनेदं पूरितं सर्वमात्मनैवात्मनाऽऽत्मनि'));
entries.push(pick('avadhuta_1_5', 'avadhuta_gita', 'The Essence of all Vedanta: I am the Formless, Stainless Reality', 'वेदान्तसारसर्वस्वं ज्ञानं विज्ञानमेव च'));
entries.push(pick('avadhuta_1_25', 'avadhuta_gita', 'Pure, Untainted, Formless, Changeless: I am the Self', 'विशुद्धोऽहं निराकारः'));
entries.push(pick('avadhuta_3_1', 'avadhuta_gita', 'The Space of Consciousness Fills All Things Uniformly', 'व्योमवत्सर्वदा पूर्णः'));
entries.push(pick('avadhuta_4_1', 'avadhuta_gita', 'Neither Day nor Night, Neither Light nor Dark for the Self', 'न दिवा न च रात्रिः'));
entries.push(pick('avadhuta_8_1', 'avadhuta_gita', 'You are the Pure Immortal Self, Why Do You Grieve?', 'त्वमेवमेकं हि कथं न शोचसि'));
entries.push(pick('brahma_sutra_1_1_1', 'brahma_sutras', 'Now, Therefore, the Systematic Inquiry into Brahman', 'अथातो ब्रह्मजिज्ञासा ॥ १ ॥', 'Foundational Adhikarana'));
entries.push(pick('brahma_sutra_1_1_2', 'brahma_sutras', 'From Which Proceeds the Birth, Sustenance, and Dissolution of the Universe', 'जन्माद्यस्य यतः ॥ २ ॥', 'Janmadi Adhikarana'));
entries.push(pick('brahma_sutra_1_1_3', 'brahma_sutras', 'Because Scripture Alone is the Source of Valid Knowledge of Brahman', 'शास्त्रयोनित्वात् ॥ ३ ॥', 'Sastrayonitva Adhikarana'));
entries.push(pick('brahma_sutra_1_1_4', 'brahma_sutras', 'Because All Vedic Scriptures Harmoniously Converge in Brahman', 'तत्तु समन्वयात् ॥ ४ ॥', 'Samanvaya Adhikarana'));
entries.push(pick('brahma_sutra_1_1_5', 'brahma_sutras', 'Creation is Born of Conscious Will, Not Inanimate Matter', 'ईक्षतेर्नाशब्दम् ॥ ५ ॥', 'Ikshatyadhikarana'));
entries.push(pick('brahma_sutra_1_1_6', 'brahma_sutras', 'The Primal Cause is Denoted as the Innermost Self', 'गौणश्चेन्नात्मशब्दात् ॥ ६ ॥'));
entries.push(pick('brahma_sutra_1_1_7', 'brahma_sutras', 'Because Liberation is Declared for the One Devoted to It', 'तन्निष्ठस्य मोक्षोपदेशात् ॥ ७ ॥'));
entries.push(pick('brahma_sutra_1_1_8', 'brahma_sutras', 'Because Dissolution Takes Place into the Conscious Cause', 'हेयत्वावचनाच्च ॥ ८ ॥'));
entries.push(pick('brahma_sutra_1_1_9', 'brahma_sutras', 'Because the Origin and Return of the Soul is from the Self', 'स्वाप्ययात् ॥ ९ ॥'));
entries.push(pick('brahma_sutra_1_1_10', 'brahma_sutras', 'Because All Upanishads Uniformly Declare the Intelligent Cause', 'गतिसामान्यात् ॥ १० ॥'));
entries.push(pick('brahma_sutra_1_1_11', 'brahma_sutras', 'Because It is Directly Revealed in the Highest Shruti Mantras', 'श्रुतत्वाच्च ॥ ११ ॥'));
entries.push(pick('brahma_sutra_1_1_12', 'brahma_sutras', 'The Bliss-Filled Self (Anandamaya) is Supreme Brahman', 'आनन्दमयोऽभ्यासात् ॥ १२ ॥', 'Anandamaya Adhikarana'));
entries.push(pick('brahma_sutra_1_1_13', 'brahma_sutras', 'Abundance of Bliss Belongs Solely to the Infinite Reality', 'विकारशब्दान्नेति चेन्न प्राचुर्यात् ॥ १३ ॥'));
entries.push(pick('brahma_sutra_1_1_14', 'brahma_sutras', 'Because Brahman is Declared as the Cause of All Joy', 'तद्धेतुव्यपदेशाच्च ॥ १४ ॥'));
entries.push(pick('brahma_sutra_1_1_15', 'brahma_sutras', 'Because Shruti Declares That Very Bliss as the One Attained', 'मान्त्रवर्णिकमेव च गीयते ॥ १५ ॥'));

console.log('Month 5 entries:', entries.length);

// -------------------------------------------------------------
// MONTH 6: June (30 days) - Grishma to Varsha
// Inner Stillness, Yoga & Meditation: Gita Ch 6 & Shvetashvatara
// -------------------------------------------------------------
const gitaJuneDhyana = [
  ['gita_6_5', 'Elevate Yourself by Your Own Mind: The Mind is Friend and Foe', 'उद्धरेदात्मनाऽऽत्मानं नात्मानमवसादयेत्'],
  ['gita_6_6', 'To One Who Has Conquered the Mind, the Mind is the Greatest Friend', 'बन्धुरात्माऽऽत्मनस्तस्य येनैवात्माऽऽत्मना जितः'],
  ['gita_6_10', 'The Yogi in Seclusion, Mind and Body Controlled, Free from Possessions', 'योगी युञ्जीत सततमात्मानं रहसि स्थितः'],
  ['gita_6_11', 'Establishing a Steady Seat in a Clean and Sacred Place', 'शुचौ देशे प्रतिष्ठाप्य स्थिरमासनमात्मनः'],
  ['gita_6_12', 'Focusing the Mind on One Point for Self-Purification', 'तत्रैकाग्रं मनः कृत्वा यतचित्तेन्द्रियक्रियः'],
  ['gita_6_13', 'Holding the Body, Neck, and Head Erect and Steady in Stillness', 'समं कायशिरोग्रीवं धारयन्नचलं स्थिरः'],
  ['gita_6_14', 'Serene, Fearless, Mind Restrained, Intent on Me Alone', 'प्रशान्तात्मा विगतभीर्ब्रह्मचारिव्रते स्थितः'],
  ['gita_6_15', 'Thus Constantly Uniting the Mind, the Yogi Reaches Peace Supreme', 'युञ्जन्नेवं सदाऽऽत्मानं योगी नियतमानसः'],
  ['gita_6_19', 'As a Lamp in a Windless Place Flickers Not: The Steady Yogi in Dhyana', 'यथा दीपो निवातस्थो नेङ्गते सोपमा स्मृता', 'Summer Solstice / International Day of Yoga'],
  ['gita_6_20', 'Where the Mind is Restrained and Sees the Self by the Self, Rejoicing', 'यत्रोपरमते चित्तं निरुद्धं योगसेवया'],
  ['gita_6_22', 'Having Attained Which State, No Greater Gain is Conceived', 'यं लब्ध्वा चापरं लाभं मन्यते नाधिकं ततः'],
  ['gita_6_25', 'Gradually Attain Stillness through Firm Intellect, Thinking of Nothing Else', 'शनैः शनैरुपरमेद् बुद्ध्या धृतिगृहीतया'],
  ['gita_6_26', 'Wherever the Restless Mind Wanders, Bring It Back to the Self', 'यतो यतो निश्चरति मनश्चञ्चलमस्थिरम्'],
  ['gita_6_29', 'Seeing the Self in All Beings and All Beings in the Self: The United Eye', 'सर्वभूतस्थमात्मानं सर्वभूतानि चात्मनि'],
  ['gita_6_30', 'He Who Sees Me Everywhere and Sees All in Me is Never Lost to Me', 'यो मां पश्यति सर्वत्र सर्वं च मयि पश्यति']
];
gitaJuneDhyana.forEach(v => entries.push(pick(v[0], 'gita', v[1], v[2], v[3] || null)));

const shvJuneVerses = [
  ['shvetashvatara_2_1', 'Harnessing the Mind and Senses to the Light of the Sun of Truth', 'युञ्जानः प्रथमं मनः'],
  ['shvetashvatara_2_8', 'Holding the Three Portions of the Body Upright: Entering the Heart River', 'त्रिरुन्नतं स्थाप्य समं शरीरं'],
  ['shvetashvatara_2_9', 'Restraining the Breaths with Controlled Mind, Like Chariots with Wild Horses', 'प्राणान् प्रपीड्येह संयुक्तचेष्टः'],
  ['shvetashvatara_2_10', 'In a Level, Clean Place Free from Dust and Noise: Practice Meditation', 'समे शुचौ शर्करावह्निसैकतविवर्जिते'],
  ['shvetashvatara_2_11', 'Visions of Mist, Smoke, Sun, Wind, Fire, and Lightning Preceding Realization', 'नीहारधूमार्कानिलानलानां'],
  ['shvetashvatara_2_12', 'When the Fire of Yoga Arises, Sickness, Decay, and Death are Overcome', 'पृथ्व्यप्तेजोऽनिलखे समुत्थिते'],
  ['shvetashvatara_2_13', 'Lightness, Health, Non-Greediness, Pleasant Voice: First Signs of Yoga', 'लघुत्वमारोग्यमलोलुपत्वं'],
  ['shvetashvatara_2_14', 'As a Dirty Mirror Shines Bright When Polished, the Soul Shines Joyful', 'यथैव बिम्बं मृदयोपलिप्तं'],
  ['shvetashvatara_2_15', 'By the Truth of the Self, the Seeker Beholds the Unborn, Changeless Brahman', 'यदात्मतत्त्वेन तु ब्रह्मतत्त्वं'],
  ['shvetashvatara_1_1', 'The Great Inquiry of the Sages: What is the Primal Cause of the Universe?', 'किं कारणं ब्रह्म कुतः स्म जाता'],
  ['shvetashvatara_1_2', 'Time, Nature, Necessity, Chance, or Elements Cannot Explain the Soul', 'कालः स्वभावो नियतिर्यदृच्छा'],
  ['shvetashvatara_1_3', 'Through Dhyana Yoga, the Sages Discovered the Self-Power of the Divine', 'ते ध्यानयोगानुगता अपश्यन् देवात्मशक्तिं'],
  ['shvetashvatara_1_12', 'Knowing the Triad: The Experiencer, the Object, and the Supreme Ordainer', 'एतज्ज्ञेयं नित्यमेवात्मसंस्थं'],
  ['shvetashvatara_1_14', 'Making One Mind the Lower Fire-stick and Om the Upper: Striking the Fire of Truth', 'स्वदेहमरणिं कृत्वा प्रणवं चोत्तरारणिम्'],
  ['shvetashvatara_1_15', 'As Oil in Sesame Seeds, Butter in Milk: The Self Discovered through Truth & Tapas', 'तिलेषु तैलं दधनीव सर्पिरापः स्रोतःस्वग्निः']
];
shvJuneVerses.forEach(v => entries.push(pick(v[0], 'shvetashvatara', v[1], v[2])));

console.log('Month 6 entries:', entries.length);

// -------------------------------------------------------------
// MONTH 7: July (31 days) - Varsha Ritu (Monsoon)
// The Grace of the Teacher & Shruti: Taittiriya & Mundaka
// -------------------------------------------------------------
const taittiriyaJuly = [
  ['taittiriya_1_2', 'The Sacred Phonetics and Measure of Vedic Pronunciation (Shiksha)', 'शीक्षां व्याख्यास्यामः'],
  ['taittiriya_1_4', 'Prayer for Retentive Intellect and Immortality of Wisdom', 'यश्छन्दसामृषभो विश्वरूपः'],
  ['taittiriya_1_11', 'Speak Truth, Walk in Righteousness, Reverence the Teacher as Divine', 'सत्यं वद । धर्मं चर । आचार्यदेवो भव ।', 'Guru Purnima / Vyasa Jayanti'],
  ['taittiriya_2_1', 'The Knower of Brahman Attains the Supreme: Truth, Knowledge, Infinity', 'सत्यं ज्ञानमनन्तं ब्रह्म', 'Mahavakya of the Absolute'],
  ['taittiriya_2_2', 'The Sheath of Food and Physical Sustenance (Annamaya Kosha)', 'अन्नाद्भूतानि जायन्ते'],
  ['taittiriya_2_3', 'The Subtle Sheath of Vital Breath (Pranamaya Kosha)', 'प्राणं देवा अनु प्राणन्ति'],
  ['taittiriya_2_4', 'Where Words and Mind Turn Back, Failing to Reach: The Supreme Bliss', 'यतो वाचो निवर्तन्ते अप्राप्य मनसा सह'],
  ['taittiriya_2_5', 'The Sheath of Wisdom and Intellect (Vijnanamaya Kosha)', 'विज्ञानं यज्ञं तनुते'],
  ['taittiriya_2_6', 'He Desired: Let Me Project Many, Let Me Multiply!', 'सोऽकामयत बहु स्यां प्रजायेयेति'],
  ['taittiriya_2_7', 'He is Indeed the Essence of Supreme Ecstasy (Raso Vai Sah)', 'रसो वै सः । रसँ ह्येवायं लब्ध्वानन्दी भवति'],
  ['taittiriya_2_8', 'Inquiry into the Calculus of Bliss: From Human Joy to Brahmananda', 'सैषानन्दस्य मीमांसा भवति'],
  ['taittiriya_2_9', 'The Knower of Brahman Fears Nothing from Any Quarter', 'आनन्दं ब्रह्मणो विद्वान् न बिभेति कुतश्चन'],
  ['taittiriya_3_1', 'Bhrigu Approaches Varuna: That from Which All Beings Arise is Brahman', 'यतो वा इमानि भूतानि जायन्ते'],
  ['taittiriya_3_2', 'Matter and Food Recognized as the Primal Base of Embodiment', 'अन्नं ब्रह्मेति व्यजानात्'],
  ['taittiriya_3_6', 'Bliss is Brahman! From Bliss All Beings are Born, in Bliss They Rest!', 'आनन्दो ब्रह्मेति व्यजानात्']
];
taittiriyaJuly.forEach(v => entries.push(pick(v[0], 'taittiriya', v[1], v[2], v[3] || null)));

const mundakaJuly = [
  ['mundaka_1_1', 'Brahma Imparts the Foundation of All Knowledge to Atharvan', 'ब्रह्मा देवानां प्रथमः सम्बभूव'],
  ['mundaka_1_2', 'The Ancient Lineage of Sage Preceptors Transmitting Brahma-Vidya', 'अथर्वाणे यां प्रवदेत ब्रह्मा'],
  ['mundaka_1_3', 'Saunaka Inquires: Knowing What, O Lord, Does All This Become Known?', 'कस्मिन्नु भगवो विज्ञाते सर्वमिदं विज्ञातं भवतीति'],
  ['mundaka_1_4', 'Two Kinds of Knowledge to be Known: The Lower (Apara) and Higher (Para)', 'द्वे विद्ये वेदितव्ये परा चैवापरा च'],
  ['mundaka_1_5', 'The Lower Knowledge is the Sciences; The Higher is That by which the Imperishable is Known', 'तत्रापरा ऋग्वेदो... अथ परा यया तदक्षरमधिगम्यते'],
  ['mundaka_1_6', 'Unseen, Ungraspable, Without Origin or Form: The Eternal Sages Behold', 'यत्तदद्रेश्यमग्राह्यमगोत्रमवर्णम्'],
  ['mundaka_1_7', 'As a Spider Projects and Retracts Its Thread, So Does the Universe Arise', 'यथोर्णनाभिः सृजते गृह्णते च'],
  ['mundaka_2_1', 'Unchanging Truth: As Countless Sparks Fly from a Blazing Fire', 'तदेतत् सत्यं यथा सुदीप्तात् पावकात्'],
  ['mundaka_2_2', 'The Luminous, Formless Purusha Within and Without, Beyond Breath and Mind', 'दिव्यो ह्यमूर्तः पुरुषः सबाह्याभ्यन्तरो ह्यजः'],
  ['mundaka_2_4', 'The Bow is Pranava (Om), Arrow is the Self, Brahman is the Target: Strike Unwaveringly!', 'प्रणवो धनुः शरो ह्यात्मा ब्रह्म तल्लक्ष्यमुच्यते'],
  ['mundaka_2_6', 'Where All Channels Converge Like Spokes in a Wheel: Meditate on the Self as Om', 'अरा इव रथनाभौ संहता यत्र नाड्यः'],
  ['mundaka_4_8', 'The Knot of the Heart is Severed, All Doubts Shattered, Karma Dissolved!', 'भिद्यते हृदयग्रन्थिश्छिद्यन्ते सर्वसंशयाः', 'The Illumination of Truth'],
  ['mundaka_5_1', 'Two Birds Inseparable Companions on the Same Tree: One Eats, One Witnesses!', 'द्वा सुपर्णा सयुजा सखाया समानं वृक्षं परिषस्वजाते'],
  ['mundaka_5_2', 'Bound by Sorrow until One Beholds the Glorious Other Bird, the Witnessing Lord', 'समाने वृक्षे पुरुषो निमग्नोऽनीशया शोचति'],
  ['mundaka_5_6', 'Truth Alone Triumphs, Not Falsehood! By Truth the Divine Path is Laid!', 'सत्यमेव जयते नानृतं सत्येन पन्था विततो देवयानः', 'Mundaka Eternal Proclamation'],
  ['mundaka_5_8', 'Not by the Eye, Speech, or Senses, but by the Calm Purity of Intellect is He Seen', 'न चक्षुषा गृह्यते नापि वाचा']
];
mundakaJuly.forEach(v => entries.push(pick(v[0], 'mundaka', v[1], v[2], v[3] || null)));

console.log('Month 7 entries:', entries.length);

// -------------------------------------------------------------
// MONTH 8: August (31 days) - Varsha Ritu (Monsoon)
// The Song of the Divine: Karma, Bhakti & Avatara in Bhagavad Gita
// -------------------------------------------------------------
const gitaAugust = [
  ['gita_2_11', 'Grieving for the Ungrievable: The Wise Mourn Neither Living nor Dead', 'अशोच्यानन्वशोचस्त्वं प्रज्ञावादांश्च भाषसे'],
  ['gita_2_12', 'Never Did I Not Exist, Nor You, Nor These Rulers: Nor Shall We Ever Cease to Be', 'न त्वेवाहं जातु नासं न त्वं नेमे जनाधिपाः'],
  ['gita_2_13', 'As Childhood, Youth, and Old Age Befall the Body, So Does It Pass into Another', 'देहिनोऽस्मिन्यथा देहे कौमारं यौवनं जरा'],
  ['gita_2_14', 'Sensory Contacts Produce Cold, Heat, Pleasure, Pain: Fleeting, Endure Them!', 'मात्रास्पर्शास्तु कौन्तेय शीतोष्णसुखदुःखदाः'],
  ['gita_2_16', 'The Unreal Has No Existence; The Real Never Ceases to Be', 'नासतो विद्यते भावो नाभावो विद्यते सतः'],
  ['gita_2_17', 'Know That Pervading All This to be Indestructible: None Can Destroy It', 'अविनाशि तु तद्विद्धि येन सर्वमिदं ततम्'],
  ['gita_2_20', 'Unborn, Eternal, Everlasting, Primeval: The Self is Not Slain When Body is Slain', 'न जायते म्रियते वा कदाचिन्'],
  ['gita_2_22', 'As a Person Casts Off Worn-Out Garments and Takes New Ones', 'वासांसि जीर्णानि यथा विहाय'],
  ['gita_2_23', 'Weapons Cannot Cleave It, Fire Cannot Burn It, Water Wet It, Wind Dry It', 'नैनं छिन्दन्ति शस्त्राणि नैनं दहति पावकः'],
  ['gita_2_24', 'Uncleavable, Incombustible, All-Pervading, Stable, Immovable, Ancient', 'अच्छेद्योऽयमदाह्योऽयमक्लेद्योऽशोष store'],
  ['gita_2_38', 'Treating Pleasure and Pain, Gain and Loss, Victory and Defeat as Equal', 'सुखदुःखे समे कृत्वा लाभालाभौ जयाजयौ'],
  ['gita_2_47', 'Your Right is to Action Alone, Never to Its Fruits: Be Not Motivated by Fruits', 'कर्मण्येवाधिकारस्ते मा फलेषु कदाचन', 'Karma Yoga Foundational Principle'],
  ['gita_2_48', 'Perform Action Fixed in Yoga, Renouncing Attachment: Equanimity is Yoga!', 'योगस्थः कुरु कर्माणि सङ्गं त्यक्त्वा धनञ्जय । समत्वं योग उच्यते'],
  ['gita_2_55', 'When One Casts Off All Desires of the Mind, Delighting in the Self Alone: Sthitaprajna', 'प्रजहाति यदा कामान् सर्वान् पार्थ मनोगतान्'],
  ['gita_2_62', 'From Brooding on Objects Arises Attachment; From Attachment Arises Desire', 'ध्यायतो विषयान्पुंसः सङ्गस्तेषूपजायते'],
  ['gita_2_63', 'From Desire Springs Anger; From Anger Delusion; From Delusion Ruin', 'क्रोधाद्भवति संमोहः संमोहात्स्मृतिविभ्रमः'],
  ['gita_2_70', 'As the Ocean Remains Unmoved as Waters Flow In, the Sage Attains Peace', 'आपूर्यमाणमचलप्रतिष्ठं समुद्रमापः प्रविशन्ति यद्वत्'],
  ['gita_2_71', 'Abandoning All Desires, Moving Free from Longing, Without "Mine" or "I": Peace', 'विहाय कामान्यः सर्वान्पुमांश्चरति निःस्पृहः'],
  ['gita_3_8', 'Perform Your Allotted Duty: Action is Superior Indeed to Inaction', 'नियतं कुरु कर्म त्वं कर्म ज्यायो ह्यकर्मणः'],
  ['gita_3_19', 'Ever Perform Without Attachment the Work That Ought to be Done: Supreme Attained', 'तस्मादसक्तः सततं कार्यं कर्म समाचर'],
  ['gita_3_21', 'Whatever the Noble Person Does, Other People Follow: Setting the Standard', 'यद्यदाचरति श्रेष्ठस्तत्तदेवेतरो जनः'],
  ['gita_4_9', 'One Who Knows My Divine Birth and Actions Ceases to be Reborn: Krishna Janmashtami', 'जन्म कर्म च मे दिव्यमेवं यो वेत्ति तत्त्वतः', 'Krishna Janmashtami / Divine Incarnation'],
  ['gita_4_8', 'For the Protection of the Good, Destruction of Evil, and Restoring Dharma', 'परित्राणाय साधूनां विनाशाय च दुष्कृताम्', 'Krishna Janmashtami Revelation'],
  ['gita_4_18', 'He Who Sees Inaction in Action, and Action in Inaction: The Wise Among Men', 'कर्मण्यकर्म यः पश्येदकर्मणि च कर्म यः'],
  ['gita_4_38', 'There is No Purifier Comparable to Knowledge in This World', 'न हि ज्ञानेन सदृशं पवित्रमिह विद्यते'],
  ['gita_7_7', 'Nothing Higher Whatsoever Exists Than Me, Dhananjaya: All Strung Like Pearls', 'मत्तः परतरं नान्यत्किञ्चिदस्ति धनञ्जय'],
  ['gita_9_22', 'To Those Who Meditate on Me Exclusively, I Bear What They Lack and Preserve What They Have', 'अनन्याश्चिन्तयन्तो मां ये जनाः पर्युपासते'],
  ['gita_9_26', 'Whoever Offers Me with Devotion a Leaf, a Flower, a Fruit, or Water: I Accept', 'पत्रं पुष्पं फलं तोयं यो मे भक्त्या प्रयच्छति'],
  ['gita_11_32', 'I am Time, the Great Destroyer of Worlds, Risen to Annihilate', 'कालोऽस्मि लोकक्षयकृत्प्रवृद्धो'],
  ['gita_12_13', 'Without Hatred for Any Creature, Friendly and Compassionate, Free from Ego: Dear to Me', 'अद्वेष्टा सर्वभूतानां मैत्रः करुण एव च'],
  ['gita_12_15', 'By Whom the World is Not Agitated and Who is Not Agitated by the World: Dear to Me', 'यस्मान्नोद्विजते लोको लोकान्नोद्विजते च यः']
];
gitaAugust.forEach(v => entries.push(pick(v[0], 'gita', v[1], v[2], v[3] || null)));

console.log('Month 8 entries:', entries.length);

// -------------------------------------------------------------
// MONTH 9: September (30 days) - Sharad Ritu (Autumn)
// The Inward Source of Mind & Breath: Kena, Prashna & Aitareya
// -------------------------------------------------------------
const kenaSept = [
  ['kena_1_1', 'By Whom Willed and Directed Does the Mind Reach Its Object?', 'केनेषितं पतति प्रेषितं मनः'],
  ['kena_1_2', 'It is the Ear of the Ear, Mind of the Mind, Speech of Speech, Breath of Breath', 'श्रोत्रस्य श्रोत्रं मनसो मनो यद्'],
  ['kena_1_3', 'The Eye Reaches It Not, Nor Speech, Nor Mind: We Know Not How to Teach It', 'न तत्र चक्षुर्गच्छति न वाग्गच्छति नो मनः'],
  ['kena_1_4', 'It is Different from the Known, and Far Beyond the Unknown', 'अन्यदेव तद्विदितादथो अविदितादधि'],
  ['kena_1_6', 'That Which Cannot be Conceived by the Mind, but by Which the Mind is Known', 'यन्मनसा न मनुते येनाहुर्मनो मतम्'],
  ['kena_1_7', 'That Which Cannot be Seen by the Eye, but by Which Eyes Behold', 'यच्चक्षुषा न पश्यति येन चक्षूंषि पश्यति'],
  ['kena_1_8', 'That Which Cannot be Heard by the Ear, but by Which Ears Hear', 'यच्छ्रोत्रेण न शृणोति येन श्रोत्रमिदं श्रुतम्'],
  ['kena_2_1', 'If You Think You Know Brahman Well, You Know but Little Indeed', 'यदि मन्यसे सुवेदेति दभ्रमेवापि नूनं वित्थ'],
  ['kena_2_2', 'I Do Not Think I Know It Well, Nor That I Know It Not', 'नाहं मन्ये सुवेदेति नो न वेदेति वेद च'],
  ['kena_2_3', 'Known to Him to Whom It is Unknown; Unknown to Him Who Claims to Know It', 'यस्यामतं तस्य मतं मतं यस्य न वेद सः'],
  ['kena_2_4', 'Recognized in Every State of Cognition, Immortality is Attained', 'प्रतिबोधविदितं मतममृतत्वं हि विन्दते'],
  ['kena_2_5', 'If Realized Here, Life is True; If Not, Great is the Loss!', 'इह चेदवेदीदथ सत्यमस्ति न चेदिहावेदीन्महती विनष्टिः'],
  ['kena_3_1', 'The Devas Boasted in Victory, Failing to Recognize Brahman Standing Before Them', 'ब्रह्म ह देवेभ्यो विजिग्ये'],
  ['kena_3_2', 'They Asked Agni to Discover Who This Adorable Yaksha Was', 'तेऽग्निमब्रुवन् जातवेद एतद्विजानीहि'],
  ['kena_3_12', 'In the Sky Appeared Uma Haimavati, Daughter of the Himalayas, Revealing Brahman', 'स तस्मिन्नेवाकाशे स्त्रियमाजगाम बहुशोभमानामुमां हैमवतीम्', 'Sharad Ritu / Autumn Equinox']
];
kenaSept.forEach(v => entries.push(pick(v[0], 'kena', v[1], v[2], v[3] || null)));

const prashnaSept = [
  ['prashna_1_1', 'The Six Sages Devoted to Brahman Approach Pippalada with Fuel in Hand', 'सुकेशा च भारद्वाजः शैब्यश्च सत्यकामः'],
  ['prashna_1_2', 'Stay One Year with Faith, Self-Control, and Tapas; Then Ask Your Questions', 'तान्ह स ऋषिरुवाच भूय एव तपसा'],
  ['prashna_1_3', 'Kabandhi Inquires: Whence are All These Creatures Born?', 'अथ ह कबन्धी कात्यायन उपेत्य पप्रच्छ'],
  ['prashna_1_4', 'The Creator Desired Progeny and Produced Rayi (Matter) and Prana (Energy)', 'तस्मै स होवाच प्रजाकामो वै प्रजापतिः'],
  ['prashna_1_8', 'The Universal Cosmic Life: Radiant Sun, All-Knowing, Luminous Breath of Creation', 'विश्वरूपं हरिणं जातवेदसं'],
  ['prashna_2_1', 'Which Deities Sustain the Living Body and Which is Foremost Among Them?', 'अथ हैनं भार्गवो वैदर्भिः पप्रच्छ'],
  ['prashna_2_3', 'Prana Proclaims: Delude Yourselves Not, I Alone Sustain This Fabric of Being', 'तान् वरिष्ठः प्राण उवाच मा मोहमापद्यथ'],
  ['prashna_3_1', 'Whence is This Prana Born, and How Does It Enter the Body?', 'अथ हैनं कौसल्यश्चाश्वलायनः पप्रच्छ'],
  ['prashna_3_3', 'From the Atman is This Prana Born, Like a Shadow Cast by a Man', 'आत्मन एष प्राणो जायते यथैषा पुरुषे छायैतस्मिन्'],
  ['prashna_4_1', 'Which Senses Sleep in the Person, Which Remain Awake, and Who Enjoys Dreams?', 'अथ हैनं सौर्यायणी गार्ग्यः पप्रच्छ']
];
prashnaSept.forEach(v => entries.push(pick(v[0], 'prashna', v[1], v[2])));

const aitareyaSept = [
  ['aitareya_1_1', 'In the Beginning, the Self Alone Existed: One Without a Second', 'आत्मा वा इदमेक एवाग्र आसीत्', 'Autumn Equinox / Primordial Unity'],
  ['aitareya_1_2', 'He Projected the Worlds: Ambhas, Marichi, Mara, and Apas', 'स इमाँल्लोकानसृजत'],
  ['aitareya_1_3', 'He Thought: Here are the Worlds; Let Me Now Create Their Guardians', 'स ईक्षतेमे नु लोका लोकपालान्नु सृजा इति'],
  ['aitareya_1_11', 'The Open Gate (Vidriti): The Entering of Consciousness into the Body', 'स एतमेव सीमानं विदार्यैतया द्वारा प्रापद्यत'],
  ['aitareya_3_1', 'Consciousness is Brahman: Prajnanam Brahma!', 'प्रज्ञानं ब्रह्म', 'Great Rigvedic Mahavakya']
];
aitareyaSept.forEach(v => entries.push(pick(v[0], 'aitareya', v[1], v[2], v[3] || null)));

console.log('Month 9 entries:', entries.length);

// -------------------------------------------------------------
// MONTH 10: October (31 days) - Sharad to Hemanta
// Piercing the Veil of Maya & The Great Identity: Chandogya
// -------------------------------------------------------------
const chandogyaOct = [
  ['chandogya_1_1_1', 'Meditate on the Sacred Syllable Om as the Udgitha', 'ओमित्येतदक्षरमुद्गीथमुपासीत'],
  ['chandogya_1_1_2', 'The Earth is Essence of Beings, Water is Essence of Earth, Om is Essence of Speech', 'एषां भूतानां पृथिवी रसः'],
  ['chandogya_3_14_1', 'All This is Indeed Brahman: From It All Arises, In It Dissolves: Tranquil, Meditate', 'सर्वं खल्विदं ब्रह्म तज्जलानिति शान्त उपासीत', 'Grand Vedic Proclamation'],
  ['chandogya_3_14_2', 'Subtler than a Mustard Seed within the Heart, Vaster than the Entire Universe', 'एष म आत्माऽन्तर्हृदयेऽणीयान् व्रीहेर्वा यवाद्वा'],
  ['chandogya_4_1_1', 'Janasruti Hears the Swans Proclaiming the Wisdom of Raikva the Cart-Driver', 'जानश्रुतिर्ह पौत्रायणः'],
  ['chandogya_2_23_1', 'The Three Branches of Dharma: Sacrifice, Study, and Steadfast Abidance in Brahman', 'त्रयो धर्मस्कन्धाः'],
  ['chandogya_3_12_6', 'Such is the Grandeur of Brahman: All Beings are but One Quarter of Him', 'तावानस्य महिमा ततो ज्यायाँश्च पूरुषः'],
  ['chandogya_6_1_4', 'By Knowing One Clod of Clay, All Clay Artifacts Become Known', 'यथा सोम्यैकेन मृत्पिण्डेन सर्वं मृन्मयं विज्ञातं स्यात्'],
  ['chandogya_6_2_1', 'In the Beginning, My Dear, Existence Alone Was: One Without a Second', 'सदेव सोम्येदमग्र आसीदेकमेवाद्वितीयम्'],
  ['chandogya_6_2_2', 'How Could Existence Be Born from Non-Existence? Existence Alone Was!', 'कथमसतः सज्जायेतेति । सत्त्वेव सोम्येदमग्र आसीत्'],
  ['chandogya_4_4_5', 'Satyakama Jabala: He Who Swerves Not from Truth is Verily the True Seeker', 'नैतदब्राह्मणो विवक्तुमर्हति'],
  ['chandogya_6_8_1', 'In Deep Sleep, the Person Merges with Pure Existence: Returning to the Source', 'यत्रैतत्पुरुषः स्वपिति नाम सता सोम्य तदा सम्पन्नो भवति'],
  ['chandogya_6_8_7', 'That Subtle Essence is the Truth, That is the Self: Thou Art That, O Svetaketu!', 'तत् सत्यं स आत्मा तत्त्वमसि श्वेतकेतो', 'Vijaya Dashami / Grand Identity Mahavakya'],
  ['chandogya_6_14_1', 'As a Blindfolded Traveler Finding a Guide Returns Home, the Seeker Guided by Guru Reaches Truth', 'आचार्यान्पुरुषो वेद'],
  ['chandogya_6_10_1', 'Rivers Flowing from East and West Merge into the One Ocean, Forgetting Differentiation', 'इमाः सोम्य नद्यः पुरस्तात् प्राच्यः स्यन्दन्ते'],
  ['chandogya_6_12_1', 'Break Open the Nyagrodha Fruit: What Do You See? Nothing! Yet from That Arises the Tree', 'न्यग्रोधफलमत आहरेति'],
  ['chandogya_6_13_1', 'Drop Salt in Water: Though Invisible to the Eye, Every Drop is Saline: Truth Pervades All', 'लवणमेतदुदकेऽवधायाथ मा प्रातरुपसीदथा इति'],
  ['chandogya_7_1_1', 'Narada Approaches Sanatkumara: I Know the Four Vedas, Yet I am Filled with Sorrow!', 'अधीहि भगव इति होपससाद सनत्कुमारं नारदः'],
  ['chandogya_7_23_1', 'The Infinite Alone is Joy; In the Finite There is No Joy: Inquire into the Infinite!', 'यो वै भूमा तत्सुखं नाल्पे सुखमस्ति भूमैव सुखम्'],
  ['chandogya_7_24_1', 'Where One Sees Nothing Else, Hears Nothing Else, Knows Nothing Else: That is the Infinite!', 'यत्र नान्यत्पश्यति नान्यच्छृणोति नान्यद्विजानाति स भूमा']
];
chandogyaOct.forEach(v => entries.push(pick(v[0], 'chandogya', v[1], v[2], v[3] || null)));

const kenaUmaOct = [
  ['kena_4_1', 'Brahman Alone Bestowed the Glory: Realizing This, the Gods Attained Reverence', 'ब्रह्मणो वा एतद्विजये महीयध्वमिति'],
  ['kena_4_2', 'Indra, Vayu, and Agni Became Foremost Because They Touched Closest to Brahman', 'तस्माद्वा एते देवा अतितरामिवान्यान् देवान्'],
  ['kena_4_4', 'The Flash of Lightning and the Winking of the Eye: The Cosmic Mystery of Truth', 'तस्यैष आदेशो यदेतद्विद्युतो व्यद्युतदा३']
];
kenaUmaOct.forEach(v => entries.push(pick(v[0], 'kena', v[1], v[2])));

const bhajaOct = [
  ['bhaja_govindam_1_1', 'Seek Govinda, Seek Govinda, Seek Govinda, O Deluded Mind! Grammatical Rules Save Not!', 'भज गोविन्दं भज गोविन्दं गोविन्दं भज मूढमते', 'Vairagya Awakening'],
  ['bhaja_govindam_1_2', 'Restrain Your Thirst for Accumulating Wealth: Cultivate Contentment in What is Given', 'मूढ जहीहि धनागमतृष्णां कुरु सद्बुद्धिं मनसि वितृष्णाम्'],
  ['bhaja_govindam_1_3', 'Delude Not Yourself with Infatuation for Flesh: Discriminate the Fleeting Form', 'नारीस्तनभरनाभीदेशं दृष्ट्वा मा गा मोहावेशम्'],
  ['bhaja_govindam_1_4', 'Life is as Unstable as Water Drops Trembling on a Lotus Leaf: Fleeting is This World', 'नलिनीदलगतजलमतितरलं तद्वज्जीवितमतिशयचपलम्'],
  ['bhaja_govindam_1_5', 'As Long as You Earn, the Family Honors You; When the Body Decays, None Inquires', 'यावद्वित्तोपार्जनसक्तः तावन्निजपरिवारो रक्तः'],
  ['bhaja_govindam_1_6', 'Childhood is Lost in Play, Youth in Passion, Old Age in Anxieties: None Inquires of Brahman', 'बालस्तावत्क्रीडासक्तः तरुणस्तावत्तरुणीसक्तः'],
  ['bhaja_govindam_1_7', 'Who is Your Wife? Who is Your Son? Strange is This World: Ponder Deeply, O Brother!', 'का ते कान्ता कस्ते पुत्रः संसारोऽयमतीव विचित्रः'],
  ['bhaja_govindam_1_8', 'From Satsanga Springs Detachment; From Detachment Stillness; From Stillness Liberation!', 'सत्सङ्गत्वे निस्सङ्गत्वं निस्सङ्गत्वे निर्मोहत्वम्', 'Pinnacle of Dispassion']
];
bhajaOct.forEach(v => entries.push(pick(v[0], 'bhaja_govindam', v[1], v[2], v[3] || null)));

console.log('Month 10 entries:', entries.length);

// -------------------------------------------------------------
// MONTH 11: November (30 days) - Hemanta Ritu (Late Autumn / Pre-Winter)
// From Darkness to Light: Brihadaranyaka & Deepavali Radiance
// -------------------------------------------------------------
const brihadNov = [
  ['brihadaranyaka_1_3_28', 'Lead Me from the Unreal to the Real, from Darkness to Light, from Death to Immortality!', 'ॐ असतो मा सद्गमय । तमसो मा ज्योतिर्गमय । मृत्योर्माऽमृतं गमय ।', 'Deepavali / Festival of Inner Lights'],
  ['brihadaranyaka_1_4_10', 'I am Brahman: Realizing This, the Sage Becomes the Very Universe!', 'अहं ब्रह्मास्मीति तस्मात्तत्सर्वमभवत्', 'Supreme Identity Mahavakya'],
  ['brihadaranyaka_2_4_5', 'Not for the Sake of the All is the All Dear, but for the Sake of the Self: Realize the Self!', 'आत्मनस्तु कामाय सर्वं प्रियं भवति । आत्मा वा अरे द्रष्टव्यः श्रोतव्यो मन्तव्यो निदिध्यासितव्यः', 'Yajnavalkya Maitreyi Dialogue'],
  ['brihadaranyaka_2_4_14', 'Where There is Duality, One Sees Another; Where All is the Self, Who Sees Whom by What?', 'यत्र हि द्वैतमिव भवति तदितर इतरं पश्यति'],
  ['brihadaranyaka_3_8_11', 'O Gargi, That Imperishable Brahman is the Unseen Seer, Unheard Hearer, Unthought Thinker!', 'तद्वा एतदक्षरं गार्ग्यदृष्टं द्रष्ट्रश्रुतं श्रोत्रम्'],
  ['brihadaranyaka_4_3_7', 'What is That Light by Which Man Moves, Acts, and Returns? The Self is His Light!', 'कतम आत्मेति—योऽयं विज्ञानमयः प्राणेषु हृद्यन्तर्ज्योतिः पुरुषः', 'Atma Jyoti Illumination'],
  ['brihadaranyaka_5_2_3', 'The Divine Voice of the Thunder Proclaims: Self-Control, Charity, Compassion (Da, Da, Da)!', 'दाम्यत दत्त दयध्वमिति'],
  ['brihadaranyaka_6_1_1', 'He Who Knows the Foremost and Greatest Becomes Foremost and Greatest', 'यो ह वै ज्येष्ठं च श्रेष्ठं च वेद']
];
brihadNov.forEach(v => entries.push(pick(v[0], 'brihadaranyaka', v[1], v[2], v[3] || null)));

const shvetashvataraNov = [
  ['shvetashvatara_3_8', 'I Have Realized That Mighty Being of Sun-Like Splendor Beyond All Darkness!', 'वेदाहमेतं पुरुषं महान्तमादित्यवर्णं तमसः परस्तात्', 'Kartika Purnima / Dev Deepawali Radiance'],
  ['shvetashvatara_3_9', 'Than Whom There is Nothing Higher, Subtler, or Greater: Rooted Like a Tree in Heaven', 'यस्मात्परं नापरमस्ति किञ्चिद्यस्मान्नाणीयो न ज्यायोऽस्ति कश्चित्'],
  ['shvetashvatara_3_10', 'Those Who Know That Supreme Being Beyond All Suffering Become Immortal', 'ततो यदुत्तरतरं तदरूपमनामयम्'],
  ['shvetashvatara_3_12', 'The Great Lord Purusha Awakens the Purest Understanding in the Cave of the Heart', 'महान् प्रभुर्वै पुरुषः सत्त्वस्यैष प्रवर्तकः'],
  ['shvetashvatara_3_14', 'With a Thousand Heads, a Thousand Eyes, and a Thousand Feet: Pervading All Space', 'सहस्रशीर्षा पुरुषः सहस्राक्षः सहस्रपात्'],
  ['shvetashvatara_3_15', 'Purusha Verily is All This: What Was and What is to Be, the Lord of Immortality', 'पुरुष एवेदं सर्वं यद्भूतं यच्च भव्यम्'],
  ['shvetashvatara_3_16', 'With Hands and Feet Everywhere, Eyes, Heads, and Mouths Everywhere: He Enfolds All', 'सर्वतः पाणिपादं तत् सर्वतोऽक्षिशिरोमुखम्'],
  ['shvetashvatara_4_1', 'The One Who Being Formless Casts Forth Many Colors for Mysterious Purpose', 'य एकोऽवर्णो बहुधा शक्तियोगात्'],
  ['shvetashvatara_4_3', 'Thou Art Woman, Thou Art Man, Thou Art Youth and Maiden: Thou Manifestest in All Forms', 'त्वं स्त्री त्वं पुमानसि त्वं कुमार उत वा कुमारी'],
  ['shvetashvatara_4_4', 'Thou Art the Blue Bee, the Green Parrot with Red Eyes, the Lightning Cloud, the Seasons', 'नीलः पतङ्गो हरितो लोहिताक्षस्तडिद्गर्भ ऋतवः समुद्राः'],
  ['shvetashvatara_4_5', 'The Unborn Prakriti of Red, White, and Black Producing Countless Offspring', 'अजामेकां लोहितशुक्लकृष्णां'],
  ['shvetashvatara_6_8', 'He Has Neither Body nor Organs; None is Seen Equal or Superior to Him', 'न तस्य कार्यं करणं च विद्यते'],
  ['shvetashvatara_6_11', 'The One Hidden God in All Beings, All-Pervading, Witness, Pure Consciousness', 'एको देवः सर्वभूतेषु गूढः सर्वव्यापी सर्वभूतान्तरात्मा'],
  ['shvetashvatara_6_12', 'The One Ruler of the Many Inactive: Sages Who Behold Him Attain Eternal Joy', 'एको वशी निष्क्रियाणां बहूनाम्'],
  ['shvetashvatara_6_23', 'To Him Who Has Supreme Devotion to God, and as to God So to His Guru: Truth Shines Forth!', 'यस्य देवे परा भक्तिर्यथा देवे तथा गुरौ । तस्यैते कथिता ह्यर्थाः प्रकाशन्ते महात्मनः']
];
shvetashvataraNov.forEach(v => entries.push(pick(v[0], 'shvetashvatara', v[1], v[2], v[3] || null)));

const bhajaNov = [
  ['bhaja_govindam_1_9', 'Age Wanes, Strength Fades, Hair Whitens, Teeth Fall Out: The Staff of Desire Remains', 'अङ्गं गलितं पलितं मुण्डं दशनविहीनं जातं तुण्डम्'],
  ['bhaja_govindam_1_10', 'Fire in Front, Sun Behind, Knees to Chin, Living Under Trees: Yet Desire Abandons Not', 'अग्रे वह्निः पृष्ठे भानुः रात्रौ चुबुकसमर्पितजानुः'],
  ['bhaja_govindam_1_11', 'Travel to Ganga, Fast, Perform Penances: Without Knowledge, No Freedom in Hundred Births', 'कुरुते गङ्गासागरगमनं व्रतपरिपालनमथवा दानम्'],
  ['bhaja_govindam_1_12', 'Whether in Yoga or in Pleasure, in Company or Solitude: One in Brahman Rejoices!', 'योगरतो वा भोगरतो वा सङ्गरतो वा सङ्गविहीनः'],
  ['bhaja_govindam_2_6', 'Born Again, Dying Again, Lying Again in the Womb of a Mother: Rescue Me, O Murari!', 'पुनरपि जननं पुनरपि मरणं पुनरपि जननीजठरे शयनम् । कृपयापारे पाहि मुरारे', 'Dispassion & Rebirth Freedom'],
  ['bhaja_govindam_2_10', 'Control the Pranas, Withdraw the Senses, Ponder the Eternal and Transient: Attain Peace', 'प्राणायामं प्रत्याहारं नित्यानित्यविवेकविचारम्'],
  ['bhaja_govindam_2_16', 'Salutations to the Supreme Lord: The Direct Ferry Across the Ocean of Transmigration', 'गोविन्दं परमानन्दं भजे']
];
bhajaNov.forEach(v => entries.push(pick(v[0], 'bhaja_govindam', v[1], v[2], v[3] || null)));

console.log('Month 11 entries:', entries.length);

// -------------------------------------------------------------
// MONTH 12: December (31 days) - Hemanta to Shishira
// Pinnacle of Surrender, Jivanmukti & Gita Jayanti
// -------------------------------------------------------------
const gitaDec = [
  ['gita_13_1', 'The Body is Known as the Field (Kshetra), and He Who Knows It is the Knower (Kshetrajna)', 'इदं शरीरं कौन्तेय क्षेत्रमित्यभिधीयते'],
  ['gita_13_2', 'Know Me as the Knower of the Field in All Fields, O Bharata: This Knowledge is Real', 'क्षेत्रज्ञं चापि मां विद्धि सर्वक्षेत्रेषु भारत'],
  ['gita_13_13', 'With Hands and Feet Everywhere, Eyes, Heads, Faces Everywhere: Pervading All in the Universe', 'सर्वतः पाणिपादं तत्सर्वतोऽक्षिशिरोमुखम्'],
  ['gita_13_15', 'Without and Within All Beings, Immovable and Moving, Subtler than Subtle, Far and Near', 'बहिरन्तश्च भूतानामचरं चरमेव च'],
  ['gita_13_16', 'Undivided, Yet Appearing as if Divided Among Beings: Sustainer, Devourer, and Generator', 'अविभक्तं च भूतेषु विभक्तमिव च स्थितम्'],
  ['gita_13_17', 'The Light of All Lights, Beyond All Darkness: Knowledge, the Known, and Goal of Knowledge', 'ज्योतिषामपि तज्ज्योतिस्तमसः परमुच्यते'],
  ['gita_13_27', 'He Who Sees the Supreme Lord Abiding Equally in All Beings, Imperishable in Perishing: Sees!', 'समं सर्वेषु भूतेषु तिष्ठन्तं परमेश्वरम्'],
  ['gita_14_22', 'He Who Hates Not Illumination, Activity, or Delusion, Nor Longs for Them When Absent', 'प्रकाशं च प्रवृत्तिं च मोहमेव च पाण्डव'],
  ['gita_14_24', 'Alike in Pleasure and Pain, Abiding in the Self, to Whom a Clod, Stone, and Gold are Equal', 'समदुःखसुखः स्वस्थः समलोष्टाश्मकाञ्चनः'],
  ['gita_14_25', 'Alike to Friend and Foe, Renouncing All Selfish Undertakings: Transcending the Gunas', 'तुल्यप्रियाप्रियो धीरस्तुल्यनिन्दात्मसंस्तुतिः'],
  ['gita_15_1', 'The Imperishable Ashvattha Tree with Roots Above and Branches Below: Sages Know', 'ऊर्ध्वमूलमधःशाखमश्वत्थं प्राहुरव्ययम्'],
  ['gita_15_6', 'The Sun Does Not Illumine It, Nor the Moon, Nor Fire: Having Reached It, None Return', 'न तद्भासयते सूर्यो न शशाङ्को न पावकः'],
  ['gita_15_7', 'An Eternal Fragment of My Own Self Becomes a Living Being in the World', 'ममैवांशो जीवलोके जीवभूतः सनातनः'],
  ['gita_15_15', 'I am Seated in the Hearts of All: From Me Arise Memory, Knowledge, and Loss: I am Known by Vedas', 'सर्वस्य चाहं हृदि सन्निविष्टो मत्तः स्मृतिर्ज्ञानमपोहनं च', 'The Indwelling Knower'],
  ['gita_15_18', 'Because I Transcend the Perishable and am Higher than the Imperishable: Purushottama!', 'यस्मात्क्षरमतीतोऽहमक्षरादपि चोत्तमः'],
  ['gita_18_54', 'Becoming Brahman, Serene in Spirit, Grieving Not Nor Desiring, Equal to All: Supreme Bhakti', 'ब्रह्मभूतः प्रसन्नात्मा न शोचति न काङ्क्षति'],
  ['gita_18_61', 'The Supreme Lord Abides in the Heart of All Beings, Causing Them to Turn by Maya', 'ईश्वरः सर्वभूतानां हृद्देशेऽर्जुन तिष्ठति'],
  ['gita_18_65', 'Fix Your Mind on Me, Be Devoted to Me, Sacrifice to Me, Bow Down to Me: You Shall Come to Me', 'मन्मना भव मद्भक्तो मद्याजी मां नमस्कुरु', 'Gita Jayanti Celebrated Verse'],
  ['gita_18_66', 'Abandoning All Dharmas, Take Refuge in Me Alone: I Shall Liberate You from All Sins!', 'सर्वधर्मान्परित्यज्य मामेकं शरणं व्रज । अहं त्वा सर्वपापेभ्यो मोक्षयिष्यामि मा शुचः', 'Gita Jayanti Pinnacle Verse'],
  ['gita_18_78', 'Wherever is Krishna the Lord of Yoga, and Wherever is Partha the Archer: Victory & Peace!', 'यत्र योगेश्वरः कृष्णो यत्र पार्थो धनुर्धरः']
];
gitaDec.forEach(v => entries.push(pick(v[0], 'gita', v[1], v[2], v[3] || null)));

const winterSolsticeDec = [
  ['brahma_sutra_1_1_20', 'The Inner Golden Person in the Sun is Supreme Brahman, Not a Transmigrating Soul', 'अन्तस्तद्धर्मोपदेशात् ॥ २० ॥', 'Winter Solstice / Longest Night / Inner Sun'],
  ['brahma_sutra_1_1_21', 'Because the Distinct Characteristics of Brahman Belong Exclusively to Him', 'भेदव्यपदेशाच्चान्यः ॥ २१ ॥', 'Winter Solstice Light'],
  ['brahma_sutra_1_1_22', 'Akasha is Brahman, Because Its Characteristics Belong to the Supreme Source', 'आकाशस्तल्लिङ्गात् ॥ २२ ॥'],
  ['brahma_sutra_1_1_23', 'Prana is Brahman, Because in It All Worlds Rise and Set', 'अत एव प्राणः ॥ २३ ॥'],
  ['brahma_sutra_1_1_24', 'The Supreme Light is Brahman, Because It is Mentioned in Connection with All Beings', 'ज्योतिश्चरणाभिधानात् ॥ २४ ॥']
];
winterSolsticeDec.forEach(v => entries.push(pick(v[0], 'brahma_sutras', v[1], v[2], v[3] || null)));

const yearEndDec = [
  ['katha_6_14', 'When All Desires Clinging to the Heart Fall Away, the Mortal Becomes Immortal!', 'यदा सर्वे प्रमुच्यन्ते कामा येऽस्य हृदि श्रिताः । अथ मर्त्योऽमृतो भवत्यत्र ब्रह्म समश्नुते ॥', 'Immortal Jivanmukti'],
  ['katha_6_15', 'When All the Knots of the Heart are Shattered Here on Earth, One Attains Immortality', 'यदा सर्वे प्रभिद्यन्ते हृदयस्येह ग्रन्थयः'],
  ['katha_6_16', 'A Hundred and One are the Channels of the Heart: One Pierces Upward to Immortality', 'शतं चैका च हृदयस्य नाड्यस्तासां मूर्धानमभिनिःसृतैका'],
  ['katha_6_17', 'The Thumb-Sized Inner Self Resides Constantly in the Heart: Separate It with Firmness', 'अङ्गुष्ठमात्रः पुरुषोऽन्तरात्मा सदा जनानां हृदये सन्निविष्टः'],
  ['aitareya_3_3', 'All Gods, Elements, Creatures, Moving and Unmoving, are Guided by Consciousness!', 'एष ब्रह्मैष इन्द्र एष प्रजापतिरेते सर्वे देवा... सर्वं तत्प्रज्ञानेत्रं प्रज्ञाने प्रतिष्ठितम्'],
  ['katha_6_18', 'Nachiketa, Having Acquired This Knowledge and the Entire Method of Yoga, Became Free!', 'मृत्युप्रोक्तां नचिकेतोऽथ लब्ध्वा विद्यामेतां योगविधिं च कृत्स्नम्', 'Year-End Liberation & Peace']
];
yearEndDec.forEach(v => entries.push(pick(v[0], 'katha', v[1], v[2], v[3] || null)));

console.log('Month 12 entries:', entries.length);
console.log('Total entries generated:', entries.length);

if (entries.length !== 366) {
  throw new Error('Expected exactly 366 entries, but got ' + entries.length);
}

// Assign dayOfYear, month, day, season
let currentDayOfYear = 1;
for (let m = 0; m < 12; m++) {
  const daysInThisMonth = daysInMonths[m];
  const season = seasons[m];
  for (let d = 1; d <= daysInThisMonth; d++) {
    const idx = currentDayOfYear - 1;
    entries[idx].dayOfYear = currentDayOfYear;
    entries[idx].month = m + 1;
    entries[idx].day = d;
    entries[idx].season = season;
    currentDayOfYear++;
  }
}

// Check uniqueness
const uniqueVerseIds = new Set(entries.map(e => e.verseId));
console.log('Unique verse IDs count:', uniqueVerseIds.size);
if (uniqueVerseIds.size !== 366) {
  throw new Error('Entries are not all unique verses! Found ' + uniqueVerseIds.size + ' unique.');
}

console.log('All 366 verses are completely unique and valid!');

// Now let's see scriptures representation
const scriptureCounts = {};
entries.forEach(e => {
  scriptureCounts[e.scriptureId] = (scriptureCounts[e.scriptureId] || 0) + 1;
});
console.log('Scriptures distribution:');
console.log(scriptureCounts);
console.log('Total scriptures represented:', Object.keys(scriptureCounts).length);

// Generate Dart file
const dartCode = `// Generated automatically by tool/generate_daily_shlokas.js
// 366 Unique Famous Popular Verses across All 23 Vedantic Scriptures
// Mapped to specific dates, seasons (Ritus), themes, and sacred Vedic occasions.

import 'dart:math';
import '../content_catalog.dart';

/// Metadata record for a specific day in the 366-day Vedantic calendar.
class DailyShlokaRecord {
  final int dayOfYear;
  final int month;
  final int day;
  final String verseId;
  final String scriptureId;
  final String theme;
  final String themeSanskrit;
  final String? occasion;
  final String season;

  const DailyShlokaRecord({
    required this.dayOfYear,
    required this.month,
    required this.day,
    required this.verseId,
    required this.scriptureId,
    required this.theme,
    required this.themeSanskrit,
    this.occasion,
    required this.season,
  });
}

class DailyShlokaService {
  DailyShlokaService._();

  static final Random _random = Random();

  /// Total unique curated shlokas in the annual calendar pool.
  static const int totalVerses = 366;

  /// The complete 366-day canonical calendar pool.
  static const List<DailyShlokaRecord> calendarPool = [
${entries.map(e => `    DailyShlokaRecord(
      dayOfYear: ${e.dayOfYear},
      month: ${e.month},
      day: ${e.day},
      verseId: '${e.verseId}',
      scriptureId: '${e.scriptureId}',
      theme: '${e.theme.replace(/'/g, "\\'")}',
      themeSanskrit: '${e.themeSanskrit.replace(/'/g, "\\'")}',
      ${e.occasion ? `occasion: '${e.occasion.replace(/'/g, "\\'")}',` : 'occasion: null,'}
      season: '${e.season.replace(/'/g, "\\'")}',
    ),`).join('\n')}
  ];

  /// Fast index by (month, day) -> DailyShlokaRecord
  static final Map<int, DailyShlokaRecord> _monthDayIndex = {
    for (final record in calendarPool)
      (record.month * 100 + record.day): record,
  };

  /// Fast index by verseId -> DailyShlokaRecord
  static final Map<String, DailyShlokaRecord> _verseIdIndex = {
    for (final record in calendarPool)
      record.verseId: record,
  };

  /// Calculate Day of Year (1..366) for a given DateTime.
  static int getDayOfYear(DateTime date) {
    final diff = date.difference(DateTime(date.year, 1, 1)).inDays;
    return diff + 1;
  }

  /// Look up the record for any given calendar date.
  /// Seamlessly handles standard years (365 days) and leap years (366 days).
  static DailyShlokaRecord getRecordForDate(DateTime date) {
    final key = date.month * 100 + date.day;
    final match = _monthDayIndex[key];
    if (match != null) return match;

    // Fallback if somehow date not in standard table
    final dayIdx = ((getDayOfYear(date) - 1) % calendarPool.length).clamp(0, calendarPool.length - 1);
    return calendarPool[dayIdx];
  }

  /// Look up the record for a specific day of year (1 to 366).
  static DailyShlokaRecord getRecordForDayOfYear(int dayOfYear) {
    final index = ((dayOfYear - 1) % calendarPool.length).clamp(0, calendarPool.length - 1);
    return calendarPool[index];
  }

  /// Look up if a verse ID exists in the 366-day calendar pool.
  static DailyShlokaRecord? getRecordForVerse(String verseId) {
    return _verseIdIndex[verseId];
  }

  /// Get the Passage for today's date from the ContentCatalog.
  static Passage getTodaysPassage(ContentCatalog catalog, {DateTime? date}) {
    if (catalog.passages.isEmpty) {
      throw StateError('Catalog has no passages.');
    }
    final record = getRecordForDate(date ?? DateTime.now());
    final passage = catalog.findPassage(record.verseId);
    if (passage != null) return passage;

    // Graceful fallback if that specific passage was filtered out
    return catalog.passages.first;
  }

  /// Randomly pick a unique famous verse from the 366 pool.
  static ({Passage passage, DailyShlokaRecord record}) getRandomVerse(
    ContentCatalog catalog, {
    String? excludeVerseId,
  }) {
    if (catalog.passages.isEmpty) {
      throw StateError('Catalog has no passages.');
    }

    final candidates = calendarPool.where((r) => r.verseId != excludeVerseId).toList();
    if (candidates.isEmpty) {
      final rec = calendarPool.first;
      return (
        passage: catalog.findPassage(rec.verseId) ?? catalog.passages.first,
        record: rec,
      );
    }

    // Shuffle / pick random candidate until found in catalog
    final startIdx = _random.nextInt(candidates.length);
    for (var i = 0; i < candidates.length; i++) {
      final rec = candidates[(startIdx + i) % candidates.length];
      final passage = catalog.findPassage(rec.verseId);
      if (passage != null) {
        return (passage: passage, record: rec);
      }
    }

    // Fallback
    final fallbackRec = calendarPool.first;
    return (
      passage: catalog.passages.first,
      record: fallbackRec,
    );
  }
}
`;

fs.writeFileSync(path.join(__dirname, '../lib/services/daily_shloka_service.dart'), dartCode, 'utf8');
console.log('Successfully wrote daily_shloka_service.dart!');
