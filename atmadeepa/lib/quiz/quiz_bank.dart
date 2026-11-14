import 'quiz_question.dart';
import 'quiz_translations.dart';

abstract final class QuizBank {
  static final List<QuizQuestion> questions = _load();
  static final Map<String, QuizQuestion> byId = Map.unmodifiable({
    for (final question in questions) question.id: question,
  });

  static List<QuizQuestion> _load() {
    final rows = englishQuiz.trim().split('\n');
    final hindi = hindiQuiz.trim().split('\n');
    final nepali = nepaliQuiz.trim().split('\n');
    if (rows.length != 200 || hindi.length != 200 || nepali.length != 200) {
      throw StateError(
        'Daily quiz requires 200 complete trilingual questions.',
      );
    }
    return List.unmodifiable(
      List.generate(rows.length, (i) {
        final fields = rows[i].trim().split('|');
        if (fields.length != 8) throw FormatException('Quiz row ${i + 1}');
        return QuizQuestion(
          id: 'vedanta_${(i + 1).toString().padLeft(3, '0')}',
          scriptureId: fields[0],
          location: fields[1],
          english: QuizText.fromFields(fields.sublist(2)),
          hindi: QuizText.fromFields(hindi[i].trim().split('|')),
          nepali: QuizText.fromFields(nepali[i].trim().split('|')),
        );
      }),
    );
  }

  /// Editorial comparison URLs only. Quiz navigation uses QuizReferences and
  /// never opens or sends these URLs. See Documentation/26_DAILY_QUIZ.md.
  static final Map<String, String> sources = {
    'gita': 'https://heritage.iitk.ac.in/SBG',
    'isha': 'https://www.shankaracharya.org/isa_upanishad.html',
    'kena': 'https://www.shankaracharya.org/kena_upanishad.html',
    'katha': 'https://www.shankaracharya.org/katha_upanishad.html',
    'mundaka': 'https://www.shankaracharya.org/mundaka_upanishad.html',
    'mandukya': 'https://www.shankaracharya.org/mandukya_upanishad.html',
    'chandogya':
        'https://sanskritdocuments.org/doc_upanishhat/chhaandogya.html',
    'brihadaranyaka':
        'https://sanskritdocuments.org/doc_upanishhat/bribasic.html',
    'taittiriya': 'https://sanskritdocuments.org/doc_upanishhat/tait.html',
    'aitareya': 'https://www.shankaracharya.org/aitareya_upanishad.html',
    'prashna': 'https://www.shankaracharya.org/prasna_upanishad.html',
    'shvetashvatara':
        'https://www.shankaracharya.org/svetasvatara_upanishad.html',
    'kaivalya': 'https://sanskritdocuments.org/doc_upanishhat/kaivalya.html',
    'brahma_sutras': 'https://www.swami-krishnananda.org/bs_0.html',
    'vivekachudamani':
        'https://sanskritdocuments.org/doc_z_misc_shankara/viveknew.html',
    'tattvabodha':
        'https://sanskritdocuments.org/doc_z_misc_major_works/tattvabodha.html',
    'atmabodha':
        'https://sanskritdocuments.org/doc_z_misc_shankara/aatmabodha.html',
    'aparokshanubhuti': 'https://sanskritdocuments.org/doc_z_misc_shankara/aparokshaanubhuuti.html',
    'drik_drishya_viveka': 'https://sanskritdocuments.org/doc_z_misc_major_works/drigdrishyaviveka.html',
    'nirvana_shatkam':
        'https://sanskritdocuments.org/doc_z_misc_shankara/aatmasha.html',
    'bhaja_govindam':
        'https://sanskritdocuments.org/doc_vishhnu/bhajagovindam.html',
    'ashtavakra_gita': 'https://sanskritdocuments.org/doc_giitaa/ashtgita.html',
    'avadhuta_gita':
        'https://sanskritdocuments.org/doc_giitaa/avadhutagiitaa.html',
  };

  static Uri sourceFor(QuizQuestion question) {
    if (question.scriptureId == 'gita') {
      return Uri.https('heritage.iitk.ac.in', '/SBG/${question.location}');
    }
    if (question.scriptureId == 'brahma_sutras') {
      // Use the application's 555-sutra (Advaita) numbering. The Sanskrit
      // Documents edition numbers tad-ananyatvam as 2.1.15 instead of 2.1.14.
      const sections = {
        '1.1.1': 'bs_1/bs_1-1-01.html',
        '1.1.2': 'bs_1/bs_1-1-02.html',
        '1.1.3': 'bs_1/bs_1-1-03.html',
        '1.1.4': 'bs_1/bs_1-1-04.html',
        '1.1.5': 'bs_1/bs_1-1-05.html',
        '1.1.12': 'bs_1/bs_1-1-06.html',
        '2.1.14': 'bs_2/bs_2-1-06.html',
        '4.1.1': 'bs_4/bs_4-1-01.html',
      };
      return Uri.https(
        'www.swami-krishnananda.org',
        '/${sections[question.location]}',
      );
    }
    return Uri.parse(sources[question.scriptureId]!);
  }
}

// scripture | source address | question | answer | three distractors | rationale
const englishQuiz = r'''
gita|2.13|What remains through childhood, youth and old age?|The embodied Self|The same bodily cells|An unchanged personality|A fixed emotional state|The body passes through stages; the verse distinguishes the enduring embodied Self from those changes.
gita|2.14|How should passing pleasure and pain be met?|With patient endurance|By treating pleasure as permanent|By denying every sensation|By blaming the senses|Sense contacts produce changing experiences. Endurance rests on understanding their impermanence.
gita|2.20|Which description applies to the Self?|Unborn and undying|Produced by the body|Destroyed with the body|Renewed after every thought|Birth and death belong to embodied forms; the Self is not killed when the body is killed.
gita|2.22|What does changing worn-out garments illustrate?|Taking up another body|Attaining liberation at every death|A changing essential Self|Remembering every previous body|The garment changes while its wearer continues. The illustration distinguishes the embodied Self from the body.
gita|2.23|What can weapons do to the Self?|They cannot cut it|They divide its awareness|They destroy its knowledge|They wound it temporarily|Cutting, burning, wetting and drying concern material things; the Self is not a material object.
gita|2.47|What attitude toward action does Krishna teach?|Act without claiming its fruits|Avoid action to avoid failure|Act only for guaranteed success|Ignore the quality of work|The teaching joins responsible action with freedom from attachment to results and from attachment to inaction.
gita|2.48|What is called yoga in this verse?|Equanimity in success and failure|Unbroken success|Withdrawal from every duty|The absence of effort|Yoga here means acting with evenness of mind while relinquishing attachment to outcomes.
gita|2.55|What marks a person of steady wisdom?|Contentment in the Self|Dependence on constant praise|An abundance of possessions|The power to satisfy every desire|Steady wisdom is described through the relinquishment of mental cravings and contentment in the Self.
gita|2.58|What does the tortoise illustrate?|Withdrawing senses from their objects|Escaping all responsibility|Destroying the sense organs|Maintaining constant sleep|As a tortoise draws in its limbs, the discerning person can withdraw the senses instead of being driven by objects.
gita|2.62|What follows repeated dwelling on sense objects?|Attachment|Liberation|Discrimination|Permanent contentment|The sequence begins with dwelling on objects, which fosters attachment and then desire.
gita|2.63|What follows anger in the sequence described?|Delusion|Steady wisdom|Self-knowledge|Dispassion|Anger clouds understanding, leading to confused memory and the loss of discrimination.
gita|2.70|Which image describes peace amid incoming desires?|An ocean remaining full and still|A flame fed by every desire|A river seeking more tributaries|A vessel constantly emptied|Like an ocean receiving rivers without losing its stability, the peaceful person is not unsettled by desires.
gita|3.5|Why is mere physical inactivity insufficient?|The gunas continue to impel activity|Inactivity always destroys the body|Only ritual counts as action|Thought is never activity|Embodied beings cannot remain entirely without action; the qualities of nature impel activity.
gita|3.9|Which action is said to avoid binding?|Action offered as yajna|Action driven only by status|Action performed with resentment|Action done to defeat others|Action offered in a spirit of sacrifice loosens possessiveness; action otherwise performed binds.
gita|3.19|How should necessary action be performed?|Without attachment|Only when pleasant|Only in solitude|With a demand for recognition|Krishna urges the performance of what ought to be done while releasing attachment.
gita|3.21|Why does the conduct of an exemplary person matter?|Others follow the example|It removes everyone's free choice|It makes study unnecessary|It guarantees worldly success|The standards embodied by influential people become patterns that others tend to follow.
gita|3.27|What does ego mistakenly claim?|I alone am the doer|Nature performs its functions|The body changes|The senses encounter objects|Actions occur through the gunas of nature, while ego-identification appropriates them as exclusively its own.
gita|3.37|Which force is named as the enemy arising from rajas?|Desire, becoming anger|Discrimination|Compassion|Contentment|Unfulfilled desire can become anger. The verse identifies this consuming force as an obstacle.
gita|4.18|What does the wise person discern?|Inaction in action and action in inaction|That all duties are meaningless|That sleep is liberation|That movement itself is bondage|The verse challenges the equation of outer movement with inner agency; discernment reaches beyond appearances.
gita|4.24|What unifies the offering, instrument and sacrificial fire?|Brahman|Personal ambition|Social recognition|The physical flame alone|The verse presents the whole sacrificial act in the vision of Brahman rather than as separate independent realities.
gita|4.34|How should one approach a teacher of truth?|With humility, inquiry and service|By accepting without any inquiry|By demanding instant liberation|By displaying superiority|Reverence is joined with sincere questioning and service; the teacher is described as one who has seen truth.
gita|4.38|What is said to be supremely purifying?|Knowledge|Possession|Public praise|Mere physical strength|The verse praises knowledge as the unsurpassed purifier, realized in oneself through maturity in yoga.
gita|5.10|Which image describes acting without attachment?|A lotus leaf untouched by water|Clouds concealing the sun|A rope mistaken for a snake|Rivers merging in the ocean|One who offers action to Brahman without attachment is compared to a lotus leaf untainted by water.
gita|5.18|What does a wise person see equally in diverse beings?|The underlying spiritual reality|Identical bodily abilities|Identical social duties|Identical habits and conduct|Equal vision concerns the spiritual basis of beings; it does not erase practical differences in bodies or behavior.
gita|5.22|Why are sense-born enjoyments insufficient for lasting fulfillment?|They begin and end|They never occur|They always produce wisdom|They are independent of conditions|Enjoyments born of contact are temporary and linked with sorrow; the wise do not take them as lasting refuge.
gita|6.5|What is the practical instruction about oneself?|Lift oneself rather than degrade oneself|Wait for circumstances to change|Condemn oneself for every thought|Depend entirely on others' approval|The verse calls for inner responsibility: oneself can become an ally or an obstacle.
gita|6.17|What supports yoga in everyday living?|Moderation in food, activity and sleep|Continuous fasting and sleeplessness|Avoiding all bodily care|Indulgence followed by punishment|Balanced habits support the discipline that alleviates sorrow; extremes are not prescribed here.
gita|6.19|What image describes a disciplined meditative mind?|A lamp in a windless place|A flame in a storm|A river in flood|A mirror constantly shaken|The steady lamp illustrates an undistracted mind established in meditation on the Self.
gita|6.26|What should be done when the mind wanders?|Bring it back to the Self|Treat the practice as a failure|Follow every thought to its end|Suppress thoughts through aversion|The instruction is patient return whenever the restless mind moves away, rather than discouragement.
gita|6.29|What vision does the yogi have?|The Self in all beings and all beings in the Self|Only the self-interest of the body|Permanent separation from every being|The superiority of one body|The yogi's equal vision recognizes a spiritual unity that extends beyond individual identification.
gita|6.35|What helps restrain the restless mind?|Practice and dispassion|Argument and rivalry|Exhaustion and neglect|Possessions and status|Krishna acknowledges the mind's restlessness and gives repeated practice and dispassion as the means.
gita|7.14|What is said to help cross the divine maya?|Taking refuge in the Lord|Accumulating sensory pleasures|Denying ethical responsibility|Depending only on pride|The verse describes maya as difficult to cross and points to wholehearted refuge in the Lord.
gita|9.26|What makes a simple offering acceptable?|Devotion|Its market price|Public display|Its rarity alone|A leaf, flower, fruit or water is accepted when offered with devotion and a sincere heart.
gita|10.20|Where does Krishna identify himself as the Self?|In the hearts of all beings|Only in a distant heaven|Only in sacred buildings|Only in the body of a teacher|The verse locates the Self in all beings and identifies it as their beginning, middle and end.
gita|12.13|Which quality belongs to the devotee described here?|Friendliness and compassion without hatred|Hostility toward outsiders|Possessiveness toward others|Pride in spiritual achievement|The verse begins its portrait with non-hatred, friendliness and compassion, free from possessiveness and ego.
gita|14.22|How does one beyond the gunas meet their arising?|Without hatred or craving|By hating every active thought|By demanding permanent excitement|By denying that moods change|Illumination, activity and delusion are neither hated when present nor longed for when absent.
gita|15.7|What draws the mind and senses in embodied life?|The eternal jiva, spoken of as the Lord's portion|The physical organs alone|A completely independent second absolute|The absence of consciousness|The verse speaks of the eternal embodied jiva drawing the mind together with the five senses; 'portion' is not a physical fragment.
gita|16.21|Which three are called gates to ruin?|Desire, anger and greed|Study, reflection and meditation|Faith, courage and patience|Action, rest and sleep|These three tendencies are to be relinquished because they undermine one's well-being and spiritual clarity.
gita|18.63|What does Krishna ask Arjuna to do after hearing the teaching?|Reflect fully and then choose|Obey without reflection|Abandon discrimination|Repeat the words without understanding|The instruction invites thorough reflection before action, affirming the seeker's responsibility to understand.
gita|18.66|What is the central invitation of this verse?|Take refuge in the Lord alone|Treat harmful conduct as harmless|Assume duties have no practical value|Seek liberation through pride|The concluding invitation is wholehearted surrender and freedom from grief; it is not permission for irresponsible conduct.
isha|1|What attitude toward possession is taught?|Enjoy or protect through renunciation, without coveting|Claim everything as private entitlement|Reject care for the world|Measure the Self by wealth|The opening mantra joins the Lord's pervasion of the world with renunciation and the refusal to covet.
isha|2|What is affirmed alongside the wish to live a full life?|Performing action without being bound|Avoiding every activity|Accumulating possessions without limit|Abandoning all ethical concern|The mantra permits a life of action while pointing toward a way in which action does not cling.
isha|4|How is the Self described in relation to the mind?|Unmoving, yet swifter than the mind|A thought produced by the mind|Slower than every perception|Dependent on mental speed|The paradox indicates that the Self is already present wherever the mind goes, rather than a moving object.
isha|5|Which paired description is given of the Self?|Far and near, within and beyond|Only outside every being|Only in the distant past|Neither present nor knowable|The mantra resists treating the Self as a spatial object: it is intimate and all-pervading.
isha|6|What vision ends hatred or aversion?|All beings in the Self and the Self in all beings|Only one's own body as real|Every being as a rival|Social rank as ultimate reality|Recognizing the Self in all beings undermines the sense of radical otherness that feeds aversion.
isha|7|What is questioned when all beings are seen as one's Self?|The basis for delusion and sorrow|The need for compassion|The existence of ordinary duties|The value of understanding|For one who sees unity, the mantra asks where delusion or sorrow could find their basis.
isha|11|How are vidya and avidya treated in this mantra?|They must be understood together|Both words mean identical knowledge|Avidya alone gives immortality|Vidya is rejected outright|The mantra assigns distinct roles to vidya and avidya; their meanings must be read in this passage's context.
isha|15|What is symbolically covered by a golden lid?|The face of truth|The physical sun's fuel|A hidden store of wealth|The mind's memory|The prayer asks the nourisher to remove the dazzling covering so the seeker may behold truth.
kena|1.1|What does the opening question investigate?|What impels mind, breath and speech|How to increase physical speed|Which ritual yields the most wealth|How to avoid asking questions|The inquiry turns from the functions of experience to the principle by which they operate.
kena|1.2|What does 'ear of the ear' point toward?|That which enables hearing|A second physical ear|A more powerful sound|The memory of a sound|The expression directs attention to consciousness rather than to another sensory organ.
kena|1.3|Why cannot ordinary speech grasp Brahman as an object?|Speech and mind do not reach it in that way|Brahman is merely too far away|A louder voice is required|Only a rare physical language can describe it|The passage denies ordinary objectification of Brahman, rather than describing a distant thing.
kena|1.6|What should be recognized as Brahman?|That by which the mind thinks|Any thought one can imagine|The mind's favorite image|A thought that lasts longest|The mantra distinguishes the enabling reality from an object constructed or worshipped by the mind.
kena|2.1|What is challenged in 'I know Brahman very well'?|Overconfidence in limited understanding|All possibility of inquiry|The usefulness of a teacher|The existence of consciousness|The teacher unsettles a claim to complete object-like knowledge of Brahman and calls for deeper examination.
kena|2.4|Where is Brahman to be recognized according to this mantra?|In and through every cognition|Only after the senses are destroyed|Only in an unfamiliar location|Only in a remembered dream|Pratibodha-viditam points to the reality evident through each act of knowing, rather than a separate object.
kena|3.5|In the yaksha story, what does Agni claim he can do?|Burn everything on earth|Know Brahman without inquiry|Create every living being|Control time itself|Agni's claim to power is tested, revealing the limits of the gods' assumed independence.
kena|4.1|Who explains to Indra that the mysterious presence was Brahman?|Uma Haimavati|Agni|Vayu|Nachiketa|Uma reveals that the victory belonged to Brahman, correcting the gods' pride in their own powers.
katha|1.1.20|What is Nachiketa's third boon concerned with?|What remains after a person's death|Unlimited royal power|An endless supply of wealth|The longest possible worldly life|Nachiketa asks about the disputed question of existence after death, choosing knowledge over pleasures.
katha|1.2.1|Which two paths does Yama distinguish?|The good and the merely pleasant|Knowledge and all ethical conduct|Action and every form of learning|Speech and silence alone|Shreyas leads toward what is truly beneficial; preyas attracts through immediate pleasantness.
katha|1.2.2|What distinguishes the wise person's choice?|Choosing the good over the pleasant|Choosing whatever gives immediate comfort|Seeking approval before truth|Refusing to examine desire|The wise discriminate between the two paths and prefer the good even when the pleasant is attractive.
katha|1.2.18|What happens to the Self when the body is killed?|It is not killed|It becomes a material element|It is divided into pieces|It loses part of its awareness|Yama describes the Self as unborn and enduring, beyond bodily birth and death.
katha|1.3.3|In the chariot teaching, what is the intellect?|The charioteer|The horses|The road|The passenger|The Self is the rider, the body the chariot, the intellect the driver and the mind the reins.
katha|1.3.4|In the chariot teaching, what are the senses?|The horses|The rider|The chariot's axle|The charioteer|The senses move toward their objects like horses along roads; they need intelligent guidance.
katha|1.3.14|What is the seeker's instruction in this mantra?|Arise, awaken and learn from the wise|Wait passively for wisdom|Avoid teachers and reflection|Choose comfort above understanding|The razor-edge image calls for alertness and careful guidance on the subtle path.
katha|2.1.1|Why do people usually look outward?|The senses are directed outward|The Self exists only outside|Introspection is physically impossible|The mind is already liberated|The mantra contrasts the usual outward orientation with the discerning person's inward search for the Self.
katha|2.2.13|To whom does lasting peace belong in this verse?|Those who discern the eternal within|Those who acquire the most objects|Those who never encounter change|Those who suppress every question|The verse points to the eternal among transient beings and says peace belongs to those who discern it within.
katha|2.3.14|What is said to happen when heart-bound desires fall away?|The mortal becomes immortal and realizes Brahman here|The body becomes physically indestructible|All practical distinctions disappear|Past events are erased|Immortality here concerns realization of Brahman, not endless survival of a bodily form.
mundaka|1.1.4|Which two kinds of knowledge are distinguished?|Higher and lower knowledge|True knowledge and all ethical conduct|Memory and physical strength|Speech and social status|The text distinguishes para and apara vidya, preparing the inquiry into the imperishable.
mundaka|1.1.5|What characterizes higher knowledge?|Knowing the imperishable|Memorizing texts alone|Mastering pronunciation alone|Learning a profession|The Vedas and their auxiliary disciplines are listed as lower knowledge; higher knowledge reveals the imperishable.
mundaka|1.1.7|Which image illustrates the universe's emergence and return?|A spider releasing and drawing in its web|A potter shaping a separate material|Rivers losing names in the sea|Fire revealing a hidden form|The spider is an analogy for emergence from and return to the same ground, not a literal account of Brahman as an animal.
mundaka|1.2.12|What follows examination of worlds gained through action?|Seeking a teacher for knowledge of the uncreated|Expecting more action to produce the uncreated|Rejecting discernment|Confusing ritual reward with final freedom|The seeker recognizes that the uncreated is not produced by action and approaches a qualified teacher.
mundaka|2.1.1|What do sparks emerging from fire illustrate?|Beings arising from and returning to the imperishable|Beings eternally independent of Brahman|Brahman losing its nature through creation|Creation arising without any ground|The illustration presents the many as arising from a common imperishable ground.
mundaka|2.2.4|In the bow metaphor, what is the target?|Brahman|Om|The individual self|The physical body|Om is the bow, the self the arrow, and Brahman the target; concentrated understanding is the point of the image.
mundaka|2.2.8|What happens when the supreme reality is seen?|The heart's knot and doubts are cut|The body stops needing food|Every worldly wish is fulfilled|All memory disappears|Realization loosens binding ignorance, resolves doubts and exhausts the bondage of action.
mundaka|3.1.1|What distinguishes the two birds on one tree?|One eats the fruit; the other witnesses|Both eat different fruits|One creates the tree from wood|Neither remains on the tree|The image distinguishes the experiencing individual from the witnessing principle, developed in the following mantra.
mundaka|3.1.6|What triumphs according to this mantra?|Truth|Falsehood used skillfully|Worldly rank|Argument alone|Satyam eva jayate affirms truth and describes the path by which the seers reach its supreme abode.
mundaka|3.2.8|What do rivers losing names and forms in the sea illustrate?|Freedom from limiting individuality|The physical destruction of Brahman|The creation of a new eternal ego|A change in the sea's essential nature|The analogy points to release from limiting names and forms in the supreme reality.
mandukya|1|What does the opening mantra associate with all this?|Om|Only the waking body|A single passing thought|The physical sky alone|Om is presented as encompassing past, present, future and what is beyond the threefold division of time.
mandukya|2|What does 'ayam atma brahma' declare?|This Self is Brahman|The body alone is Brahman|Brahman is a distant object|The Self is created by sound|The mantra identifies the Self with Brahman before examining its four quarters.
mandukya|3|Which state is associated with Vaishvanara?|Waking|Dreaming|Deep sleep|Turiya alone|Vaishvanara is outwardly cognizing and experiences gross objects in the waking state.
mandukya|4|Which state is associated with Taijasa?|Dreaming|Waking|Deep sleep|The absence of the Self|Taijasa is inwardly cognizing and experiences subtle objects in dream.
mandukya|5|Which state is associated with Prajna?|Deep sleep|Ordinary waking|Dreaming|Conscious reflection on an object|Deep sleep is described as a unified condition without differentiated desire or dream experience.
mandukya|7|How is turiya described?|Peaceful, auspicious and nondual|Another sensory world|A permanent dream|The destruction of awareness|The fourth is not an ordinary object or merely another passing experience; the mantra calls it the Self to be known.
mandukya|7|What does 'prapanchopashama' indicate?|The quieting of phenomenal differentiation|An increase in mental imagery|A new physical universe|The permanence of dream objects|The expression points beyond the display of differentiated appearances to nondual reality.
mandukya|8|What correspondence is introduced here?|The Self's quarters and Om's elements|The senses and social rank|The body and four material metals|The Vedas and seasons alone|The teaching considers the quarters of the Self in relation to the elements of Om.
mandukya|9|Which sound corresponds to waking Vaishvanara?|A|U|M|The soundless fourth|The first element A is linked with the waking quarter; the following mantras relate U and M to dream and deep sleep.
mandukya|12|What does the measureless or soundless aspect of Om indicate?|The nondual fourth|Only the dream state|The waking body|A fourth physical syllable|Amatra points beyond the three sound-elements to the nondual Self, where ordinary transactions cease.
chandogya|6.1.4|What does knowing clay reveal about clay objects?|Their shared substance beneath names and forms|That each object has an unrelated substance|That naming creates the clay|That clay can never change shape|Clay objects differ in name and form; the teaching directs attention to their common reality.
chandogya|6.2.1|How is reality described before differentiation?|Being alone, one without a second|Many independent absolutes|Absolute nonexistence alone|Only physical air|The passage begins its teaching with sat, being, described as one without a second.
chandogya|6.8.7|What does 'tat tvam asi' teach Shvetaketu?|You are that underlying reality|You are only this body|You must become a new reality|You are separate from all being|The repeated instruction identifies the student's Self with the subtle reality underlying all beings.
chandogya|6.12.1–3|What does the banyan seed illustration emphasize?|A subtle unseen basis of visible life|That perception reveals everything|That trees arise without any basis|That the Self is a tiny physical seed|The visible tree arises from what is not visibly discerned in the seed; the illustration prepares insight into subtle being.
chandogya|6.13.1–3|What does salt dissolved in water illustrate?|An unseen yet pervasive presence|The disappearance of all reality|The need to see before knowing|A permanent division of water|Salt is not seen separately but is present throughout the water; the teacher uses this to indicate subtle reality.
chandogya|7.23.1|Where does the teaching locate true happiness?|In the infinite|In the limited alone|Only in possessions|Only in repeated sensation|Bhuma, the infinite, is contrasted with the limited, which cannot provide fullness.
chandogya|7.24.1|How is the infinite indicated?|Where no separate other is seen, heard or known|Where many independent selves compete|A place beyond the visible sky|A permanent absence of sensory activity|The teaching points to non-separation rather than to a physically large object or mere sensory absence.
chandogya|8.7.1|What is to be sought and understood?|The Self free from evil, age and death|Only the body's reflection|Only wealth and descendants|A dream image as final truth|Prajapati introduces the inquiry by describing the Self beyond the limitations later mistaken for it.
brihadaranyaka|1.3.28|What does 'asato ma sad gamaya' ask for?|A passage from the unreal to the real|More possessions|A longer dream|Victory over other seekers|The prayer seeks the real, light and immortality in place of unreality, darkness and death.
brihadaranyaka|1.4.10|What does 'aham brahmasmi' express?|I am Brahman|The ego controls the universe|The body is permanently young|Brahman is separate from the Self|In Advaita this is recognition of the Self's reality, not the elevation of the personal ego.
brihadaranyaka|2.3.6|What is the purpose of 'neti neti'?|Negating limiting descriptions of the Self|Declaring that nothing exists|Denying the need for inquiry|Rejecting every ethical duty|Not this, not this prevents a finite description or perceived object from being mistaken for the limitless reality.
brihadaranyaka|2.4.5|Why are things ultimately dear in Yajnavalkya's teaching?|For the sake of the Self|Only for their market value|Because all pleasure is permanent|Only because others desire them|The inquiry traces dearness to the Self and then directs the seeker to know that Self.
brihadaranyaka|2.4.5|Which sequence is prescribed for knowing the Self?|Hearing, reflection and contemplation|Possession, competition and praise|Fasting, pride and withdrawal|Belief without examination|The Self is to be heard about, reflected upon and deeply contemplated, rather than merely named.
brihadaranyaka|3.7.3|What characterizes the inner controller of earth?|Dwelling within it while remaining distinct from it|Being identical with one lump of soil|Being fully known by earth|Being only an external ruler|The antaryamin teaching distinguishes the indwelling principle from the object it inwardly governs.
brihadaranyaka|4.3.6|What is a person's light when sun, moon, fire and speech are absent?|The Self|Wealth|Public recognition|The bodily shadow|Yajnavalkya's sequence culminates in the Self as the light by which a person lives and acts.
brihadaranyaka|4.5.15|What difficulty does the question 'How know the knower?' expose?|Treating the knowing Self as another object|The impossibility of any understanding|A defect in the physical eyes|The need for a second independent Self|The knowing principle cannot be grasped as one more object standing apart from its own awareness.
taittiriya|1.11.1|Which instruction is given to the departing student?|Speak truth and practice dharma|Pursue gain by any means|Stop studying after graduation|Reject responsibility toward others|The convocation teaching links truthfulness, dharma and continued study with responsible living.
taittiriya|1.11.2|How are mother, father, teacher and guest to be regarded?|With reverence as divine|Only as sources of worldly benefit|Without examining any instruction|As identities that replace the Self|The passage calls for reverence and responsible conduct toward these relationships.
taittiriya|2.1.1|How is Brahman indicated?|Truth, knowledge and infinity|A changing body|A finite mental image|A temporary pleasure|Satyam jnanam anantam brahma points to limitless reality, not a bounded object possessing ordinary attributes.
taittiriya|2.1.1|What sustains the food-formed person described here?|Food|Speech alone|Social recognition|Dream objects|The inquiry starts with the food-formed person and proceeds inward; it does not stop at bodily identity.
taittiriya|2.2.1|What inner layer follows the food-formed person?|The vital-breath-formed person|The intellect-formed person directly|A second physical body|The soundless Om|The text moves inward from annamaya to pranamaya, then to further subtler layers.
taittiriya|2.4.1|What returns without reaching Brahman in this passage?|Words together with the mind|The body after travel|Only the sense of taste|A teacher's compassion|Speech and objectifying thought fail to contain Brahman; the passage points beyond their finite reach.
taittiriya|3.1.1|How is Brahman initially indicated to Bhrigu?|That from which beings arise, live and return|Whatever gives immediate pleasure|The body alone|An object created by ritual|Varuna gives a causal indication and asks Bhrigu to investigate it through tapas.
taittiriya|3.6.1|What does Bhrigu recognize as Brahman at this stage?|Bliss|Food alone as the final conclusion|Social duty alone|A passing emotion|The inquiry progresses through food, life, mind and understanding to ananda as the ground of beings.
aitareya|1.1.1|What alone existed in the beginning according to the opening?|The Self|Many unrelated creators|The human body|The senses already functioning|The opening places the Self before the differentiated worlds it proceeds to describe.
aitareya|1.1.2|What follows the Self's resolve to create?|The emergence of the worlds|The division of the Self into material parts|The creation of consciousness by matter|A second independent absolute|The creation account presents the worlds as emerging through the Self's resolve.
aitareya|1.3.12|What does the Self do after considering the body's functions?|Enters through the opening at the crown|Becomes only the sense of smell|Discards consciousness|Turns into food alone|The entry image points to the conscious principle in embodied experience rather than a merely assembled organism.
aitareya|3.1.1|What question begins the concluding inquiry?|Which is the Self we worship?|Which object is most expensive?|How can speech replace awareness?|Which body never changes?|The inquiry examines seeing, hearing and understanding to discern their conscious basis.
aitareya|3.1.3|What does 'prajnanam brahma' declare?|Consciousness is Brahman|Memory alone is Brahman|The body produces the absolute|Brahman is unconscious matter|The passage identifies the conscious ground of knowing and life as Brahman.
prashna|1.1|How do the six seekers approach Pippalada?|With fuel in hand, seeking Brahman|With a demand for wealth|To compete for royal status|To avoid all discipline|Their approach presents humility and earnest inquiry into the highest reality.
prashna|1.2|What preparation does Pippalada ask of the seekers?|A year of discipline, chastity and faith|An immediate public debate|A payment guaranteeing realization|Abandoning all questions|The teacher asks them to live a disciplined year before presenting their questions.
prashna|2.3–4|What does the departure-and-return demonstration establish?|The supporting role of prana|The independence of every organ|The uselessness of breathing|The superiority of speech over life|The faculties follow prana as bees follow their queen, illustrating their dependence on vital power.
prashna|3.3|From what is prana said to arise?|The Self|Speech alone|Food alone without a deeper basis|Social convention|Prana is said to arise from the Self, like a person's shadow, and enter the body through the mind's activity.
prashna|5.5|What is associated with meditation on Om's three measures?|Reaching the luminous path toward the supreme Purusha|Guaranteed worldly wealth|Only an increase in bodily strength|The denial of any higher reality|The fifth question distinguishes the fruits of partial and complete meditation on Om.
prashna|6.5|What do rivers merging in the ocean illustrate?|The sixteen parts resolving in the Purusha|The Purusha becoming a new river|The immortality of separate names|The permanent fragmentation of the Self|Names and forms lose their separate standing when the parts resolve into their ground.
shvetashvatara|1.2|What does the inquiry examine and question as sufficient causes?|Time, nature and other proposed causes|Only the rules of pronunciation|Only methods of acquiring wealth|The irrelevance of consciousness|The text examines causal proposals and seeks the deeper principle on which they depend.
shvetashvatara|1.3|What do the contemplative seers discern?|The divine power hidden by its own qualities|That time alone explains everything|That consciousness is absent|That ethics prevents knowledge|Meditative inquiry reveals the divine power underlying the factors previously considered.
shvetashvatara|3.8|What is said to carry one beyond death?|Knowing the great Purusha beyond darkness|Accumulating status|Perfecting bodily beauty|Merely lengthening one's lifespan|The verse speaks of knowing the luminous Purusha, not preserving the physical body forever.
shvetashvatara|4.6|What do the two birds share?|The same tree|The same act of eating fruit|Two unrelated worlds|A changing identity every moment|The paired birds image contrasts participation in experience with witnessing while placing both on one tree.
shvetashvatara|4.10|How are maya and its wielder distinguished?|Nature is maya; the great Lord is its wielder|Maya is the independent absolute|The Lord is merely a material tool|Both are identical physical objects|The verse distinguishes prakriti as maya from Maheshvara, the possessor of that power.
shvetashvatara|6.23|What disposition accompanies the illumination of these teachings?|Supreme devotion to the Lord and corresponding devotion to the teacher|Hostility toward all teachers|Desire for fame alone|Refusal to study|The closing mantra joins devotion to the divine and reverence for the teacher with the teaching becoming clear.
kaivalya|1|What does Ashvalayana ask Brahma to teach?|The highest knowledge of Brahman|A method for unlimited wealth|A way to preserve youth forever|A means to defeat other schools|The opening request seeks the knowledge by which the wise reach the supreme Purusha.
kaivalya|2|Which means are named in Brahma's initial reply?|Faith, devotion and meditation|Wealth, status and conquest|Argument without practice|The rejection of all teachers|The reply directs the seeker toward shraddha, bhakti and dhyana rather than external acquisition.
kaivalya|3|What is said to be the means of immortality here?|Renunciation|Wealth|Progeny alone|Action alone|The mantra contrasts renunciation with action, progeny and wealth as the means of immortality.
kaivalya|10|What recognition is linked with reaching supreme Brahman?|Seeing the Self in all beings and all beings in the Self|Seeing oneself as superior to all beings|Identifying only with the body|Treating consciousness as absent|The verse connects realization with the vision of the Self's presence in all beings.
kaivalya|11|What are the two fire-sticks in the meditation image?|The self as lower stick and Om as upper stick|Body and wealth|Desire and anger|Speech and social rank|Meditation is the churning that kindles knowledge and burns the bonds of ignorance.
brahma_sutras|1.1.1|What inquiry opens the Brahma Sutras?|Inquiry into Brahman|Inquiry into ritual action|Inquiry into sensory perception|Inquiry into ethical injunctions|Athato brahma jijnasa introduces the investigation of Brahman.
brahma_sutras|1.1.2|How is Brahman indicated here?|The source of the world's origin and continuance|A product of the world|One finite object among others|A name for matter alone|Janmady asya yatah points to the ground from which the universe originates, is sustained and resolves.
brahma_sutras|1.1.3|In Shankara's reading, what is the means of knowing Brahman here?|Scripture|Unaided eyesight|Public opinion|Personal preference alone|Shastra-yonitvat grounds the inquiry in scripture as the source of knowledge of Brahman; the sutra also admits another traditional reading.
brahma_sutras|1.1.4|What does 'tat tu samanvayat' affirm?|The concordant purport of Vedanta is Brahman|All texts teach only ritual results|Brahman is unrelated to the Upanishads|Every sentence has an identical literal meaning|The sutra identifies Brahman as the coherent central purport of the Vedantic passages.
brahma_sutras|1.1.5|What does the reference to seeing or deliberation support?|A conscious cause of the universe|An independently sufficient unconscious cause|The absence of any causal inquiry|The body as the only knower|The sutra appeals to the scriptural account of deliberation in arguing for a conscious ground.
brahma_sutras|1.1.12|What is the reason given for the interpretation of anandamaya?|Repeated emphasis on bliss|The grammatical suffix considered alone|The experience of pleasure alone|The passage's ritual application alone|Abhyasa, repetition, is cited in determining the purport of the passage about anandamaya.
brahma_sutras|2.1.14|What relation is affirmed between effect and cause?|The effect is non-separate from its cause|The effect is utterly unrelated to its cause|The cause is created by its effect in time|Naming alone creates the cause|The argument draws on passages such as the clay teaching to establish the effect's dependence on its cause.
brahma_sutras|4.1.1|Why is repeated practice of the teaching prescribed?|Because scripture repeatedly instructs it|Because one new Self must be produced daily|Because hearing is always useless|Because Brahman changes with repetition|Avritti points to repeated engagement with the teaching in light of its repeated scriptural instruction.
vivekachudamani|11|What is the relation of action to Self-knowledge here?|Action purifies the mind; inquiry reveals reality|Action alone directly reveals the Self|Inquiry is unnecessary after ritual|Purity means physical appearance alone|The verse distinguishes preparation through action from realization through inquiry.
vivekachudamani|12|What removes fear caused by mistaking a rope for a snake?|Correct discernment of the rope|Repeatedly striking the supposed snake|Increasing fear|Collecting unrelated objects|Right understanding removes the error; the illustration clarifies the role of inquiry.
vivekachudamani|19|What are the four qualifications listed?|Discrimination, dispassion, sixfold discipline and longing for liberation|Wealth, rank, youth and strength|Ritual, rivalry, fame and travel|Sleep, hunger, pleasure and fear|Sadhana-chatushtaya names the preparation that supports sustained inquiry into Brahman.
vivekachudamani|20|What is discrimination between eternal and non-eternal?|Certainty that Brahman is real and the world dependent|The ability to win every argument|Preferring expensive objects|Rejecting compassion as unreal|The text's Advaita formulation distinguishes independent reality from changing, dependent appearance.
vivekachudamani|22|What is shama?|The mind resting steadily in its aim|Forcing the body into stillness|Indifference to all ethical conduct|Acquiring more sense objects|Shama is the settling of the mind after recognizing the limitations of sense pursuits.
vivekachudamani|23|What is dama?|Restraint of the sense and action organs|The destruction of the mind|The end of all discrimination|The pursuit of every impulse|Dama means drawing the organs away from objects and placing them under appropriate discipline.
vivekachudamani|24|What is titiksha?|Endurance without anxious complaint|The denial that pain ever occurs|Retaliation against every discomfort|Seeking hardship for praise|The definition emphasizes steadiness through difficulty without the agitation of anxiety and lament.
vivekachudamani|25|What is shraddha in this teaching?|Trust in the truth of scripture and the teacher's words|Refusal to consider the teaching|Certainty that inquiry is forbidden|Trust only in public approval|Shraddha is a reasoned receptivity that enables the teaching to disclose its subject.
vivekachudamani|26|What is samadhana?|Steady placement of the intellect in Brahman|Satisfying each passing wish|An accumulation of information alone|Physical exhaustion|The verse distinguishes steady inner orientation from indulging the mind.
vivekachudamani|27|What is mumukshutva?|The desire to be free from ignorance-born bondage|The desire for endless pleasure|The wish to impress others|The urge to avoid every responsibility|The longing is for freedom through understanding one's true nature, not merely improved circumstances.
tattvabodha|Sadhana-chatushtaya: viveka|What does viveka distinguish?|The eternal from the non-eternal|One social rank from another|Pleasant tastes from unpleasant ones|Strong memories from weak ones|The text begins spiritual preparation with discernment of the enduring reality and what changes.
tattvabodha|Sadhana-chatushtaya: vairagya|What is vairagya directed toward?|Enjoyment of results here and hereafter|Compassion for living beings|Sincere inquiry|The pursuit of clarity|Dispassion loosens dependence on rewards in this life and imagined future worlds.
tattvabodha|Shama-adi-shatka-sampatti: uparama|What is uparama in this text's definition?|Abiding in one's own duty|Abandoning every duty at whim|Collecting sensory distractions|Seeking praise for withdrawal|Tattvabodha defines uparama as svadharma-anushthana, steady observance of one's duty.
tattvabodha|Atma-viveka|How is the Self distinguished in the initial inquiry?|Beyond the three bodies and five sheaths, witnessing the three states|Only the waking body|Only a particular emotion|Only the intellect's decisions|The text separates the Self from the bodies, sheaths and changing states it illuminates.
tattvabodha|Sthula-sharira|What is the gross body a seat of?|Experiences of pleasure and pain|The destruction of consciousness|Unconditioned infinity itself|Dream experience alone|The gross body is described as the instrument or abode for embodied experience.
tattvabodha|Sukshma-sharira|How many components are listed for the subtle body?|Seventeen|Five|Three|Twenty-four|The text counts five knowledge organs, five action organs, five pranas, mind and intellect.
tattvabodha|Karana-sharira|What characterizes the causal body?|Beginningless ignorance of one's true nature|The visible physical form|The movement of breathing alone|Clear knowledge of Brahman|The causal body is described through ignorance that is beginningless and not adequately classified as simply real or unreal.
tattvabodha|Avastha-traya: sushupti|Which state is recalled as 'I knew nothing'?|Deep sleep|Waking study|An ordinary dream|Focused sensory observation|The recollection points to deep sleep, where differentiated knowledge was absent, rather than the absence of the Self.
atmabodha|2|What is the direct means of liberation in this text?|Knowledge|Action alone|Wealth|Social recognition|As cooking requires fire, freedom from ignorance requires knowledge; other disciplines prepare the seeker.
atmabodha|3|Why cannot action itself destroy ignorance?|It is not opposed to ignorance|All action is inherently immoral|Action never has any effect|Ignorance is a physical substance|Knowledge opposes ignorance as light opposes darkness; action can prepare the mind without directly removing the error.
atmabodha|4|What do clouds concealing the sun illustrate?|Ignorance obscuring the ever-present Self|The creation of a new Self|The destruction of awareness|Brahman changing its nature|Removing the obscuration reveals what was already present; knowledge does not manufacture the Self.
atmabodha|15|What does a clear crystal appearing colored illustrate?|Apparent identification with the five sheaths|A permanent change in the Self's nature|The physical color of consciousness|The impossibility of discrimination|Nearby color seems to belong to the crystal, just as the sheaths' qualities are attributed to the Self.
atmabodha|18|How is the Self related to bodily and mental functions?|Their distinct witness|A product of each function|Identical with a single sensation|Destroyed whenever thought stops|The text compares the Self to a king witnessing the activities of body, senses, mind and intellect.
atmabodha|19|What does the moon seeming to move with clouds illustrate?|Activity mistakenly attributed to the Self|The Self literally traveling with the clouds|The nonexistence of all movement|The need to suppress vision|Activity belongs to the instruments, but non-discrimination attributes it to the witnessing Self.
atmabodha|29|Why does the Self need no other light to reveal it?|It is self-revealing consciousness|It is a very bright physical object|The eyes create it|A thought must first manufacture it|A lamp does not need another lamp to reveal its light; awareness is not dependent on a second awareness.
atmabodha|44|What does the supposedly lost neck-ornament illustrate?|Discovering the ever-present Self|Producing liberation as a new object|Obtaining the Self from another person|A permanent absence of reality|The ornament was already being worn; similarly, knowledge removes ignorance of an already present reality.
aparokshanubhuti|3|What preparation is named before direct inquiry?|Dispassion and the fourfold qualifications|Worldly fame|Mastery of argument alone|Physical beauty|The opening teaching calls for sustained preparation rather than treating realization as an intellectual contest.
aparokshanubhuti|5|What is the eternal reality distinguished by viveka?|The Self|The body|A passing thought|A ritual result|The verse distinguishes the enduring Self from the perishable field of experience.
aparokshanubhuti|6|How are shama and dama distinguished?|Settling mental tendencies and restraining external functions|Both mean acquiring pleasures|Shama is wealth and dama is status|Both mean avoiding inquiry|The text differentiates inward calming from the restraint of outward activity.
aparokshanubhuti|11|What is necessary for knowledge to arise?|Inquiry|Mere accumulation of objects|Avoiding every question|Imitation without understanding|The verse compares the need for inquiry in knowledge with the need for light in seeing things.
aparokshanubhuti|12|What is the opening direction of self-inquiry?|Who am I, and how has this world arisen?|How can I gain everyone's approval?|Which possession defines me best?|How can I avoid all responsibility?|The inquiry examines self, world and causality rather than assuming bodily identity.
aparokshanubhuti|16|What does the text distinguish from the body?|The witnessing Self|Only the body's shadow|A more attractive body|Social identity alone|The body is an object of awareness; the witness is distinguished from what is perceived.
drik_drishya_viveka|1|What witnesses the mind's changing states?|The witnessing consciousness|The physical eyes alone|A visible color|The body as an object|Forms are seen by the eyes, the eyes by the mind, and mental states by the witness, which is never itself an observed object.
drik_drishya_viveka|2|What remains one while seeing many colors and shapes?|The eye as the seer of forms|Each form as its own independent seer|The sense of hearing|A changing visible form|The text starts discrimination with one seeing faculty in relation to many changing forms.
drik_drishya_viveka|3|What knows the eyes' clarity, dullness or blindness?|The mind|The visible objects|The ear as a separate knower|The eye's own visible form|Since the conditions of the eyes are known, the eyes are themselves objects relative to the mind.
drik_drishya_viveka|4|What illuminates desire, doubt, faith and fear?|Consciousness|Desire itself alone|The organs of action alone|A particular visible form|One consciousness reveals diverse mental states without becoming identical with each of them.
drik_drishya_viveka|5|What is said of consciousness?|It neither rises nor sets|It increases with bodily size|It is created by each thought|It disappears whenever an object disappears|The verse describes consciousness as self-shining and free from growth and decline.
drik_drishya_viveka|13|Which two powers are attributed to maya?|Projection and concealment|Memory and digestion|Speech and walking|Pleasure and sound|Vikshepa projects appearances, while avriti conceals the distinctions needed for understanding.
drik_drishya_viveka|20|Which aspects are assigned to Brahman in the fivefold analysis?|Existence, shining and dearness|Name and form alone|Color, length and weight|Birth, age and death|Asti, bhati and priyam indicate reality; name and form account for differentiated appearance.
drik_drishya_viveka|21|What differs across beings while sat-chit-ananda is undivided?|Names and forms|The Self's essential reality|Consciousness as separate substances|Existence itself as many absolutes|The verse locates diversity in name and form while affirming the common reality of existence, consciousness and bliss.
nirvana_shatkam|1|What is negated as the Self in the opening verse?|Mind, intellect, ego and memory|Consciousness itself|Unconditioned reality|The possibility of understanding|The hymn distinguishes one's essential consciousness from the inner instruments commonly taken as oneself.
nirvana_shatkam|2|Which set is also denied as one's essential identity?|Prana, five vital airs and bodily layers|Consciousness and bliss|The possibility of liberation|The existence of awareness|The negation extends beyond thought to vital and bodily equipment, without denying their practical functioning.
nirvana_shatkam|3|What does the speaker decline to identify with?|Attachment, aversion, greed and delusion|Pure consciousness|The unchanging reality|Self-revealing awareness|These are conditions of the mind, rather than the essential nature affirmed by the refrain.
nirvana_shatkam|4|Which threefold distinction is negated?|Enjoyer, enjoyment and object enjoyed|Teacher, scripture and inquiry as practical aids|Day, month and year alone|Earth, water and fire alone|The verse negates the tripartite structure of enjoyment from the standpoint of the nondual Self.
nirvana_shatkam|5|Which fear is explicitly negated?|Fear of death|Fear of social rejection|Fear of sensory deprivation|Fear of mental restlessness|The hymn speaks from the standpoint of the birthless Self, beyond bodily death and social identity.
nirvana_shatkam|6|How does the closing verse describe the Self?|Formless and all-pervading|Restricted to one limb|A passing mental image|Made of physical elements|The final verse affirms freedom from limiting form and location, in keeping with the refrain of consciousness and bliss.
bhaja_govindam|1|What priority does the opening verse urge?|Turn to Govinda rather than rely on grammar at death|Abandon understanding altogether|Seek fame through debate|Assume bodily life never ends|The verse challenges misplaced reliance on scholastic accomplishment and calls for devotion and awakening.
bhaja_govindam|2|What does Bhaja Govindam teach about wealth?|Relinquish craving and be content with rightful earnings|Acquire it by any means|Treat others' possessions as one's own|Assume wealth guarantees freedom|The instruction concerns freedom from greed and contentment with what comes through one's work.
bhaja_govindam|4|What does water on a lotus leaf illustrate?|The instability of life|The permanence of youth|The indestructibility of possessions|The absence of bodily change|The fragile droplet image reminds the seeker of life's uncertainty and the need for clear priorities.
bhaja_govindam|9|What does association with the wise lead toward?|Freedom from attachment and delusion|Greater dependence on praise|Permanent bodily youth|The end of ethical responsibility|The verse traces a movement from good company through detachment and clarity toward liberation while living.
bhaja_govindam|10|What analogy is used for the world when truth is known?|A lake no longer a lake when its water is gone|A rope after the snake error is corrected|A crystal appearing colored by cloth|The sun concealed by passing clouds|The verse questions the continued standing of dependent appearances once their sustaining basis is removed or understood.
bhaja_govindam|11|What should one not be proud of?|Wealth, followers and youth|Humility|Discernment|Compassion|Time can take these away quickly; the verse directs attention toward knowledge of Brahman.
ashtavakra_gita|1.2|What should one cultivate when seeking freedom?|Contentment, compassion, honesty and forgiveness|Pride, greed and rivalry|Dependence on praise|Indifference to suffering|The opening guidance joins freedom from sense dependence with ethical qualities, not mere conceptual nonduality.
ashtavakra_gita|1.3|What is the Self distinguished from?|Earth, water, fire, air and space|Consciousness|The witness|Freedom itself|The seeker is directed to recognize consciousness as witness of the elements rather than identify with them.
ashtavakra_gita|1.4|What brings peace in this instruction?|Resting as consciousness, distinct from bodily identification|Perfecting one's public image|Satisfying every desire|Collecting more arguments|The teaching asks for a shift from identification with the body to abiding as awareness.
ashtavakra_gita|1.7|How does the text characterize the Self amid the world?|The single seer of all|One visible object among others|A product of social recognition|A thought that must be prolonged|Bondage is associated with failing to recognize oneself as the witnessing seer and seeking oneself among objects.
ashtavakra_gita|2.10|How will the universe resolve into the Self in this analogy?|Like a pot into clay and a wave into water|Like a traveler reaching another country|Like a ritual producing a new result|Like a seed becoming an unrelated substance|The illustrations emphasize that appearances never stand apart from their underlying reality.
avadhuta_gita|1.3|What image is used for the world of five elements?|Water in a mirage|A real snake moving across a rope|A pot existing independently of clay|A second absolute beside the Self|The radical nondual teaching compares elemental appearance to mirage water, cautioning against granting it independent reality.
avadhuta_gita|1.5|How is the Self described in this summary of Vedanta?|Formless and naturally all-pervading|Confined to one body|Produced by thought|A changing material object|The verse identifies the Self as formless and all-pervading, not a bounded thing among other things.
avadhuta_gita|1.25|What do statements such as 'tat tvam asi' indicate?|One's own Self|A distant object unrelated to oneself|A new bodily identity|A privilege of the ego|The verse says the great statements reveal one's Self and pairs this with the negation of elemental misidentification.
''';
