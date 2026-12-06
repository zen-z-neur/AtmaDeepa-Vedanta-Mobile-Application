import 'package:flutter/material.dart';

import 'ai_localizations.dart';
import 'onboarding_localizations.dart';
import 'rewards_localizations.dart';
import 'notification_localizations.dart';
import 'sadhana_localizations.dart';
import 'sangha/sangha_localizations.dart';
import 'services/nepali_date_service.dart';

/// The UI language is deliberately independent from scripture and discourse
/// language. Changing it never machine-translates canonical source material.
enum AppLanguage { english, hindi, nepali }

extension AppLanguageDetails on AppLanguage {
  String get code => switch (this) {
    AppLanguage.english => 'en',
    AppLanguage.hindi => 'hi',
    AppLanguage.nepali => 'ne',
  };

  String get nativeLabel => switch (this) {
    AppLanguage.english => 'English',
    AppLanguage.hindi => 'हिन्दी',
    AppLanguage.nepali => 'नेपाली',
  };

  String get shortLabel => switch (this) {
    AppLanguage.english => 'EN',
    AppLanguage.hindi => 'हि',
    AppLanguage.nepali => 'ने',
  };

  /// Language names follow the script of the interface that is currently in
  /// use. This keeps the English experience entirely Latin-script while still
  /// giving Hindi and Nepali readers their familiar native labels.
  String labelFor(AppLanguage interfaceLanguage) {
    if (interfaceLanguage == AppLanguage.english) {
      return switch (this) {
        AppLanguage.english => 'English',
        AppLanguage.hindi => 'Hindi',
        AppLanguage.nepali => 'Nepali',
      };
    }
    return nativeLabel;
  }

  Locale get locale => Locale(code);
}

class AtmaLocaleScope extends InheritedWidget {
  const AtmaLocaleScope({
    super.key,
    required this.language,
    required super.child,
  });

  final AppLanguage language;

  static AppLanguage languageOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AtmaLocaleScope>()?.language ??
      AppLanguage.english;

  @override
  bool updateShouldNotify(AtmaLocaleScope oldWidget) =>
      language != oldWidget.language;
}

extension AtmaTranslation on BuildContext {
  AppLanguage get appLanguage => AtmaLocaleScope.languageOf(this);
  String tr(String source) => UiCopy.translate(source, appLanguage);
  String displayText(String source, {bool translate = false}) =>
      UiCopy.forDisplay(source, appLanguage, translate: translate);
  String localizeNumbers(dynamic input) {
    final str = input.toString();
    if (appLanguage == AppLanguage.english) return str;
    return NepaliDateService.toDevanagariDigits(str);
  }
}

/// Stage-one interface copy. Scripture text remains in the catalog so a later
/// editorial backend can version translations independently from app releases.
abstract final class UiCopy {
  static String translate(String source, AppLanguage language) {
    if (language == AppLanguage.english) {
      return _latinOnly(_englishPolish[source] ?? source);
    }
    final copy =
        notificationCopy[source] ??
        rewardsCopy[source] ??
        sanghaCopy[source] ??
        aiCopy[source] ??
        _copy[source] ??
        sadhanaCopy[source] ??
        onboardingCopy[source];
    if (copy != null) {
      return language == AppLanguage.hindi ? copy.$1 : copy.$2;
    }
    return _dynamic(source, language);
  }

  /// Interface copy follows the UI locale. Canonical and editorial content
  /// explicitly opts out of translation and must retain its original script,
  /// including Hindi/Nepali study text inside an English interface.
  static String forDisplay(
    String source,
    AppLanguage language, {
    bool translate = false,
  }) {
    return translate ? UiCopy.translate(source, language) : source;
  }

  static final RegExp _devanagari = RegExp(
    r'[\u0900-\u097F\u1CD0-\u1CFF\uA8E0-\uA8FF]+',
  );

  static String _latinOnly(String source) {
    if (!_devanagari.hasMatch(source)) return source;
    return source
        .replaceAll(_devanagari, '')
        .split('\n')
        .map(
          (line) => line
              .replaceAll(RegExp(r'^[\s!·•|—–-]+'), '')
              .replaceAll(RegExp(r'[\s!·•|—–-]+$'), '')
              .replaceAll(RegExp(r' {2,}'), ' ')
              .trim(),
        )
        .where((line) => line.isNotEmpty)
        .join('\n');
  }

  static String _dynamic(String source, AppLanguage language) {
    final translated = _dynamicInternal(source, language);
    if (language != AppLanguage.english && translated != source) {
      return NepaliDateService.toDevanagariDigits(translated);
    }
    return translated;
  }

  static final RegExp _chapterVerseRe = RegExp(
    r'^Chapter (\d+) · Verse (\d+)$',
  );
  static final RegExp _verseRe = RegExp(r'^Verse (\d+)$');
  static final RegExp _countRe = RegExp(r'^(\d+) (chapters|verses|words)$');
  static final RegExp _availableScripturesRe = RegExp(
    r'^(\d+) available scriptures$',
  );
  static final RegExp _chaptersInCollectionRe = RegExp(
    r'^(\d+) chapters in this collection$',
  );
  static final RegExp _availableVersesRe = RegExp(
    r'^(\d+) available verses in this chapter$',
  );
  static final RegExp _savedVersesRe = RegExp(
    r'^(\d+) verses saved on this device$',
  );
  static final RegExp _matchingVersesRe = RegExp(r'^(\d+) matching verses$');
  static final RegExp _resultsRe = RegExp(r'^Results · (\d+) verses$');
  static final RegExp _remainingRe = RegExp(r'^Show more · (\d+) remaining$');
  static final RegExp _compactCatalogRe = RegExp(r'^(\d+) ch · (\d+) v$');
  static final RegExp _compactSutrasRe = RegExp(r'^(\d+) ch · (\d+) s$');
  static final RegExp _compactMantrasRe = RegExp(r'^(\d+) ch · (\d+) m$');
  static final RegExp _searchResultsCountRe = RegExp(
    r'^Search Results \((\d+)\)$',
  );
  static final RegExp _matchesForQueryRe = RegExp(r'^Matches for "(.+)"$');
  static final RegExp _chapterUpperRe = RegExp(r'^CHAPTER (\d+)$');
  static final RegExp _chapterDotVerseRe = RegExp(
    r'^Chapter (\d+)\s*[.•·]\s*Verse (\d+)$',
  );
  static final RegExp _versesSavedShortRe = RegExp(r'^(\d+) verses? saved$');
  static final RegExp _principalUpanishadsCountRe = RegExp(
    r'^(\d+) Principal Upanishads of pure Non-Duality$',
  );
  static final RegExp _dayNumMatchRe = RegExp(r'^Day (\d+)$');
  static final RegExp _claimDayMatchRe = RegExp(
    r'^Claim Day (\d+) \(\+7, 14, or 21 Dipas\)$',
  );
  static final RegExp _plusDipasMatchRe = RegExp(r'^(\+?\d+) Dipas$');
  static final RegExp _dipasRangeMatchRe = RegExp(r'^(\d+)[–-](\d+) Dipas$');
  static final RegExp _dipasPerInquiryRe = RegExp(r'^(\d+) Dipas per inquiry$');
  static final RegExp _dipasPerRecitationRe = RegExp(
    r'^(\d+) Dipas per shloka recitation$',
  );
  static final RegExp _dipasPerMeditationRe = RegExp(
    r'^(\d+) Dipas per meditation guide$',
  );
  static final RegExp _plusBonusMatchRe = RegExp(r'^\+(\d+) bonus$');
  static final RegExp _minutesAgoRe = RegExp(r'^(\d+) minutes ago$');
  static final RegExp _hoursAgoRe = RegExp(r'^(\d+) hours ago$');
  static final RegExp _pronunciationRe = RegExp(r'^Pronunciation for (.+)$');
  static final RegExp _syncedItemsRe = RegExp(
    r'^Cloud confirmed (\d+) synchronized items\.$',
  );

  static String _dynamicInternal(String source, AppLanguage language) {
    final chapterVerse = _chapterVerseRe.firstMatch(source);
    if (chapterVerse != null) {
      return '${language == AppLanguage.hindi ? 'अध्याय' : 'अध्याय'} ${chapterVerse.group(1)} · '
          '${language == AppLanguage.hindi ? 'श्लोक' : 'श्लोक'} ${chapterVerse.group(2)}';
    }
    final verse = _verseRe.firstMatch(source);
    if (verse != null) return 'श्लोक ${verse.group(1)}';
    final count = _countRe.firstMatch(source);
    if (count != null) {
      final noun = switch (count.group(2)) {
        'chapters' => 'अध्याय',
        'verses' => 'श्लोक',
        _ => language == AppLanguage.hindi ? 'शब्द' : 'शब्द',
      };
      return '${count.group(1)} $noun';
    }
    final availableScriptures = _availableScripturesRe.firstMatch(source);
    if (availableScriptures != null) {
      return language == AppLanguage.hindi
          ? '${availableScriptures.group(1)} उपलब्ध ग्रन्थ'
          : '${availableScriptures.group(1)} उपलब्ध ग्रन्थ';
    }
    final chaptersInCollection = _chaptersInCollectionRe.firstMatch(source);
    if (chaptersInCollection != null) {
      return language == AppLanguage.hindi
          ? 'इस संग्रह में ${chaptersInCollection.group(1)} अध्याय'
          : 'यस सङ्ग्रहमा ${chaptersInCollection.group(1)} अध्याय';
    }
    final availableVerses = _availableVersesRe.firstMatch(source);
    if (availableVerses != null) {
      return language == AppLanguage.hindi
          ? 'इस अध्याय में ${availableVerses.group(1)} उपलब्ध श्लोक'
          : 'यस अध्यायमा ${availableVerses.group(1)} उपलब्ध श्लोक';
    }
    final savedVerses = _savedVersesRe.firstMatch(source);
    if (savedVerses != null) {
      return language == AppLanguage.hindi
          ? 'इस उपकरण पर ${savedVerses.group(1)} श्लोक सङ्गृहीत हैं'
          : 'यस उपकरणमा ${savedVerses.group(1)} श्लोक सङ्गृहीत छन्';
    }
    final matchingVerses = _matchingVersesRe.firstMatch(source);
    if (matchingVerses != null) {
      return language == AppLanguage.hindi
          ? '${matchingVerses.group(1)} मिलते श्लोक'
          : '${matchingVerses.group(1)} मिल्दा श्लोक';
    }
    final results = _resultsRe.firstMatch(source);
    if (results != null) {
      return language == AppLanguage.hindi
          ? 'परिणाम · ${results.group(1)} श्लोक'
          : 'नतिजा · ${results.group(1)} श्लोक';
    }
    final remaining = _remainingRe.firstMatch(source);
    if (remaining != null) {
      return language == AppLanguage.hindi
          ? 'और दिखाएँ · ${remaining.group(1)} शेष'
          : 'थप देखाउनुहोस् · ${remaining.group(1)} बाँकी';
    }
    final compactCatalog = _compactCatalogRe.firstMatch(source);
    if (compactCatalog != null) {
      return '${compactCatalog.group(1)} अध्याय · ${compactCatalog.group(2)} श्लोक';
    }
    final compactSutras = _compactSutrasRe.firstMatch(source);
    if (compactSutras != null) {
      return '${compactSutras.group(1)} अध्याय · ${compactSutras.group(2)} सूत्र';
    }
    final compactMantras = _compactMantrasRe.firstMatch(source);
    if (compactMantras != null) {
      return '${compactMantras.group(1)} अध्याय · ${compactMantras.group(2)} मन्त्र';
    }
    final searchResultsCount = _searchResultsCountRe.firstMatch(source);
    if (searchResultsCount != null) {
      return language == AppLanguage.hindi
          ? 'खोज परिणाम (${searchResultsCount.group(1)})'
          : 'खोज परिणाम (${searchResultsCount.group(1)})';
    }
    final matchesForQuery = _matchesForQueryRe.firstMatch(source);
    if (matchesForQuery != null) {
      return language == AppLanguage.hindi
          ? '"${matchesForQuery.group(1)}" के परिणाम'
          : '"${matchesForQuery.group(1)}" का परिणामहरू';
    }
    final chapterUpper = _chapterUpperRe.firstMatch(source);
    if (chapterUpper != null) {
      return 'अध्याय ${chapterUpper.group(1)}';
    }
    final chapterDotVerse = _chapterDotVerseRe.firstMatch(source);
    if (chapterDotVerse != null) {
      return 'अध्याय ${chapterDotVerse.group(1)} · श्लोक ${chapterDotVerse.group(2)}';
    }
    final versesSavedShort = _versesSavedShortRe.firstMatch(source);
    if (versesSavedShort != null) {
      return language == AppLanguage.hindi
          ? '${versesSavedShort.group(1)} श्लोक सहेजे गए'
          : '${versesSavedShort.group(1)} श्लोक संग्रह गरियो';
    }
    final principalUpanishadsCount = _principalUpanishadsCountRe.firstMatch(
      source,
    );
    if (principalUpanishadsCount != null) {
      return language == AppLanguage.hindi
          ? 'शुद्ध अद्वैत के ${principalUpanishadsCount.group(1)} प्रमुख उपनिषद्'
          : 'शुद्ध अद्वैतका ${principalUpanishadsCount.group(1)} प्रमुख उपनिषद्';
    }
    final dayNumMatch = _dayNumMatchRe.firstMatch(source);
    if (dayNumMatch != null) {
      return 'दिन ${dayNumMatch.group(1)}';
    }
    final claimDayMatch = _claimDayMatchRe.firstMatch(source);
    if (claimDayMatch != null) {
      return language == AppLanguage.hindi
          ? 'दिन ${claimDayMatch.group(1)} का अर्पण प्राप्त करें (+7, 14, या 21 दीप)'
          : 'दिन ${claimDayMatch.group(1)} को अर्पण प्राप्त गर्नुहोस् (+7, 14, वा 21 दीप)';
    }
    final plusDipasMatch = _plusDipasMatchRe.firstMatch(source);
    if (plusDipasMatch != null) {
      return '${plusDipasMatch.group(1)} दीप';
    }
    final dipasRangeMatch = _dipasRangeMatchRe.firstMatch(source);
    if (dipasRangeMatch != null) {
      return '${dipasRangeMatch.group(1)}–${dipasRangeMatch.group(2)} दीप';
    }
    final dipasPerInquiry = _dipasPerInquiryRe.firstMatch(source);
    if (dipasPerInquiry != null) {
      return 'प्रति प्रश्न ${dipasPerInquiry.group(1)} दीप';
    }
    final dipasPerRecitation = _dipasPerRecitationRe.firstMatch(source);
    if (dipasPerRecitation != null) {
      return 'प्रति श्लोक पाठ ${dipasPerRecitation.group(1)} दीप';
    }
    final dipasPerMeditation = _dipasPerMeditationRe.firstMatch(source);
    if (dipasPerMeditation != null) {
      return 'प्रति ध्यान मार्गदर्शन ${dipasPerMeditation.group(1)} दीप';
    }
    final plusBonusMatch = _plusBonusMatchRe.firstMatch(source);
    if (plusBonusMatch != null) {
      return language == AppLanguage.hindi
          ? '+${plusBonusMatch.group(1)} अतिरिक्त'
          : '+${plusBonusMatch.group(1)} बोनस';
    }
    final minutesAgo = _minutesAgoRe.firstMatch(source);
    if (minutesAgo != null) {
      return language == AppLanguage.hindi
          ? '${minutesAgo.group(1)} मिनट पहले'
          : '${minutesAgo.group(1)} मिनेटअघि';
    }
    final hoursAgo = _hoursAgoRe.firstMatch(source);
    if (hoursAgo != null) {
      return language == AppLanguage.hindi
          ? '${hoursAgo.group(1)} घंटे पहले'
          : '${hoursAgo.group(1)} घण्टाअघि';
    }
    final pronunciation = _pronunciationRe.firstMatch(source);
    if (pronunciation != null) {
      return language == AppLanguage.hindi
          ? '${pronunciation.group(1)} का उच्चारण'
          : '${pronunciation.group(1)} को उच्चारण';
    }
    final syncedItems = _syncedItemsRe.firstMatch(source);
    if (syncedItems != null) {
      return language == AppLanguage.hindi
          ? 'क्लाउड ने ${syncedItems.group(1)} समन्वित वस्तुओं की पुष्टि की।'
          : 'क्लाउडले ${syncedItems.group(1)} समक्रमित वस्तु पुष्टि गर्‍यो।';
    }
    if (source.startsWith('Could not access device photos: ')) {
      final detail = source.substring(
        'Could not access device photos: '.length,
      );
      return language == AppLanguage.hindi
          ? 'उपकरण के चित्र नहीं खोले जा सके: $detail'
          : 'उपकरणका तस्बिर खोल्न सकिएन: $detail';
    }
    return source;
  }

  // In English mode:
  // - Navigation guide elements use pure English (Home, Reader, Vocabulary, etc.)
  // - Scripture names and standard terminologies use readable Roman transliteration (IAST).
  static const _englishPolish = <String, String>{
    'वेदान्त आत्मदीपः': 'Vedānta ĀtmaDīpa',
    'वेदान्त दर्शनम्': 'Vedānta Darśanam',
    'वेदान्त साहित्यम्': 'Vedānta Granthāḥ',
    'वेदान्त आचार्य': 'Vedānta Ācārya',
    'वेदान्त-शब्दकोशः': 'Vedānta Śabdāvalī',
    'वेदान्त-शब्दावली': 'Vedānta Śabdāvalī',
    'शब्दावली': 'Śabdāvalī',
    'सङ्गृहीतमन्त्राः': 'Saved Verses',
    'अन्वेषणम्': 'Search',
    'शास्त्र परिचयः': 'Scripture Overview',
    'वेदान्त सिद्धान्ताः': 'Vedānta Siddhāntāḥ',
    'Navigation Hub': 'Navigation Hub',
    'Home\nदर्शनम्': 'Home',
    'Scriptures\nग्रन्था:': 'Scriptures',
    'Reader\nग्रन्थः': 'Reader',
    'Dictionary\nशब्दकोशः': 'Vocabulary',
    'Vocabulary\nशब्दावली': 'Vocabulary',
    'AI Acharya\nआचार्यः': 'AI Acharya',
    'Settings': 'Settings',
    'Search': 'Search',
    'Saved': 'Saved',
    'Concepts': 'Concepts',
    'SCRIPTURE READING': 'SCRIPTURE READING',
    'VEDANTA AI PRECEPTOR': 'VEDANTA AI ACHARYA',
    'Original Sanskrit Verse': 'Mūla Śloka',
    'Sanskrit shloka size': 'Source verse size',
    'Sanskrit Verse Font Size': 'Source Verse Font Size',
    'Sanskrit Verse Font': 'Sanskrit Verse Font',
    'Sanskrit font': 'Sanskrit font',
    'Verse Study Language': 'Verse Study Language',
    'Verse study language': 'Verse study language',
    'Play chant': 'Play chant',
    'Stop chant': 'Stop chant',
    'Namaste, Seeker': 'Namaste, Seeker',
    'Namaskaram Sadhak!': 'Namaskaram Sadhak!',
    'प्रणाम साधक!\nNamaste, Seeker': 'Namaste, Seeker',
    'प्रणाम साधक!': 'Namaste, Seeker',
    'Sanskrit shlokas only': 'Source verse only',
    'Only the original Sanskrit verse changes.':
        'Only the source verse text changes.',
    'Choose interface language. Original Sanskrit verses remain unchanged.':
        'Choose interface language. Original Sanskrit verses remain unchanged.',
    'Vedanta': 'Vedānta',
    'Reader': 'Reader',
    'Dictionary': 'Vocabulary',
    'Vocabulary': 'Vocabulary',
    'AI Acharya': 'AI Acharya',
    'प्रस्थानत्रयी · Prasthāna Trayī': 'Prasthānatrayī · The Three Pillars',
    'प्रस्थानत्रयी एवं प्रकरणग्रन्थाः': 'Prasthānatrayī & Prakaraṇa Granthāḥ',
    'पठनं प्रारभताम् · Start Reading': 'Start Reading',
    'Sanskrit vocabulary & roots': 'Sanskrit vocabulary & roots',
    'Search word in Sanskrit or English': 'Search word in Sanskrit or English',
    'Try: atman, maya, moksha, आत्मन्...':
        'Try: atman, maya, moksha, आत्मन्...',
  };

  // (Hindi, Nepali). Major product terms intentionally retain Sanskrit.
  static const _copy = <String, (String, String)>{
    'Milestones': ('उपलब्धी', 'उपलब्धी'),
    'Your streak': ('उपलब्धी', 'उपलब्धी'),
    'Daily quiz': ('दैनिक प्रश्नोत्तरी', 'दैनिक प्रश्नोत्तरी'),
    'My Notes': ('मेरी टिप्पणियाँ', 'मेरा टिप्पणीहरू'),
    'My Note': ('मेरी टिप्पणी', 'मेरो टिप्पणी'),
    'Add Note': ('टिप्पणी जोड़ें', 'टिप्पणी थप्नुहोस्'),
    'Edit Note': ('टिप्पणी सम्पादित करें', 'टिप्पणी सम्पादन गर्नुहोस्'),
    'Delete Note': ('टिप्पणी हटाएँ', 'टिप्पणी हटाउनुहोस्'),
    'Save Note': ('टिप्पणी सहेजें', 'टिप्पणी सुरक्षित गर्नुहोस्'),
    'Note saved': ('टिप्पणी सहेजी गई', 'टिप्पणी सुरक्षित गरियो'),
    'Note deleted': ('टिप्पणी हटाई गई', 'टिप्पणी हटाइयो'),
    'Personal Notes': ('व्यक्तिगत टिप्पणी', 'व्यक्तिगत टिप्पणी'),
    'Personal notes & reflections for this verse': (
      'इस श्लोक पर व्यक्तिगत टिप्पणी एवं मनन',
      'यस श्लोकमा व्यक्तिगत टिप्पणी र मनन',
    ),
    'Write your personal reflection, insight, or inquiry on this verse…': (
      'इस श्लोक पर अपना मनन, अनुभव या विचार लिखें…',
      'यस श्लोकमा आफ्नो मनन, अनुभव वा विचार लेख्नुहोस्…',
    ),
    'Record your personal reflections, insights, or contemplation on this verse.':
        (
          'इस श्लोक पर अपने व्यक्तिगत विचार, अनुभव अथवा मनन यहाँ अंकित करें।',
          'यस श्लोकमा आफ्ना व्यक्तिगत विचार, अनुभव वा मनन यहाँ अङ्कित गर्नुहोस्।',
        ),
    'Namaste, Seeker': ('प्रणाम साधक!', 'प्रणाम साधक!'),
    'Namaskaram Sadhak!': ('नमस्कारम् साधक!', 'नमस्कारम् साधक!'),
    'प्रणाम साधक!\nNamaste, Seeker': ('प्रणाम साधक!', 'प्रणाम साधक!'),
    'प्रणाम साधक!': ('प्रणाम साधक!', 'प्रणाम साधक!'),
    'SCRIPTURE SYNC': ('ग्रन्थ समन्वयन', 'ग्रन्थ समक्रमण'),
    'Scripture sync': ('ग्रन्थ समन्वयन', 'ग्रन्थ समक्रमण'),
    'Downloading scriptures': (
      'ग्रन्थ डाउनलोड हो रहे हैं',
      'ग्रन्थ डाउनलोड हुँदै छन्',
    ),
    'Checking scripture updates': (
      'ग्रन्थ के अद्यतन जाँचे जा रहे हैं',
      'ग्रन्थका अद्यावधिक जाँचिँदै छन्',
    ),
    'Scripture update ready': (
      'ग्रन्थ का अद्यतन तैयार है',
      'ग्रन्थको अद्यावधिक तयार छ',
    ),
    'Scripture update available': (
      'ग्रन्थ अद्यतन उपलब्ध है',
      'ग्रन्थ अद्यावधिक उपलब्ध छ',
    ),
    'Update': ('अद्यतन करें', 'अद्यावधिक गर्नुहोस्'),
    'Applying scripture update': (
      'ग्रन्थ अद्यतन लागू हो रहा है',
      'ग्रन्थ अद्यावधिक लागू हुँदै छ',
    ),
    'Verifying connection and checking for updates...': (
      'कनेक्शन और अद्यतन की जाँच हो रही है...',
      'जडान र अद्यावधिक जाँच हुँदै छ...',
    ),
    'Updating your offline library. You can keep reading.': (
      'आपका ऑफ़लाइन संग्रह अद्यतन हो रहा है। आप पढ़ना जारी रख सकते हैं।',
      'तपाईंको अफलाइन संग्रह अद्यावधिक हुँदै छ। तपाईं पढ्न जारी राख्न सक्नुहुन्छ।',
    ),
    'Updating your offline library...': (
      'आपका ऑफ़लाइन संग्रह अद्यतन हो रहा है...',
      'तपाईंको अफलाइन संग्रह अद्यावधिक हुँदै छ...',
    ),
    'Already on the latest edition.': (
      'आप पहले से ही नवीनतम संस्करण पर हैं।',
      'तपाईं पहिले नै नवीनतम संस्करणमा हुनुहुन्छ।',
    ),
    'Scripture edition updated and ready.': (
      'ग्रन्थ संस्करण अद्यतन होकर तैयार है।',
      'ग्रन्थ संस्करण अद्यावधिक भई तयार छ।',
    ),
    'Could not connect. Check your internet and try again.': (
      'कनेक्शन नहीं हो सका। इंटरनेट जाँचें और फिर प्रयास करें।',
      'जडान हुन सकेन। इन्टरनेट जाँचेर फेरि प्रयास गर्नुहोस्।',
    ),
    'Scriptures are up to date': ('ग्रन्थ अद्यतन हैं', 'ग्रन्थ अद्यावधिक छन्'),
    'Reading offline': ('ऑफ़लाइन अध्ययन', 'अफलाइन अध्ययन'),
    'Scripture sync needs attention': (
      'ग्रन्थ समन्वयन में समस्या है',
      'ग्रन्थ समक्रमणमा समस्या छ',
    ),
    'Scripture sync unavailable': (
      'ग्रन्थ समन्वयन उपलब्ध नहीं है',
      'ग्रन्थ समक्रमण उपलब्ध छैन',
    ),
    'Scriptures available offline': (
      'ग्रन्थ ऑफ़लाइन उपलब्ध हैं',
      'ग्रन्थ अफलाइन उपलब्ध छन्',
    ),
    'You can keep reading while scriptures sync.': (
      'समन्वयन के दौरान अध्ययन जारी रख सकते हैं।',
      'समक्रमण हुँदा पनि अध्ययन जारी राख्न सक्नुहुन्छ।',
    ),
    'Apply the downloaded edition, or it will open next launch.': (
      'डाउनलोड किया संस्करण लागू करें, या अगली बार ऐप खोलने पर यह खुलेगा।',
      'डाउनलोड गरिएको संस्करण लागू गर्नुहोस्, वा अर्को पटक एप खोल्दा यो खुल्नेछ।',
    ),
    'The latest published edition is saved on this device.': (
      'नवीनतम प्रकाशित संस्करण इस उपकरण पर सुरक्षित है।',
      'नवीनतम प्रकाशित संस्करण यस उपकरणमा सुरक्षित छ।',
    ),
    'No published update yet. Reading the bundled edition.': (
      'अभी कोई प्रकाशित अद्यतन नहीं है। ऐप का मूल संस्करण पढ़ रहे हैं।',
      'अहिले प्रकाशित अद्यावधिक छैन। एपको मूल संस्करण पढ्दै हुनुहुन्छ।',
    ),
    'Automatic updates are unavailable. Reading the saved edition.': (
      'स्वचालित अद्यतन उपलब्ध नहीं हैं। सुरक्षित संस्करण पढ़ रहे हैं।',
      'स्वचालित अद्यावधिक उपलब्ध छैनन्। सुरक्षित संस्करण पढ्दै हुनुहुन्छ।',
    ),
    'The bundled edition is ready. Check for published updates.': (
      'ऐप का मूल संस्करण तैयार है। प्रकाशित अद्यतन जाँचें।',
      'एपको मूल संस्करण तयार छ। प्रकाशित अद्यावधिक जाँच्नुहोस्।',
    ),
    'Cannot connect. Your saved scriptures are still available offline.': (
      'कनेक्शन नहीं हो सका। सुरक्षित ग्रन्थ ऑफ़लाइन उपलब्ध हैं।',
      'जडान हुन सकेन। सुरक्षित ग्रन्थ अफलाइन उपलब्ध छन्।',
    ),
    'The scripture update could not be verified. Your current edition is safe.':
        (
          'ग्रन्थ के अद्यतन की पुष्टि नहीं हो सकी। वर्तमान संस्करण सुरक्षित है।',
          'ग्रन्थको अद्यावधिक प्रमाणित हुन सकेन। हालको संस्करण सुरक्षित छ।',
        ),
    'Scripture sync could not finish. Your current edition is safe. Try again.':
        (
          'ग्रन्थ समन्वयन पूरा नहीं हुआ। वर्तमान संस्करण सुरक्षित है। फिर प्रयास करें।',
          'ग्रन्थ समक्रमण पूरा भएन। हालको संस्करण सुरक्षित छ। फेरि प्रयास गर्नुहोस्।',
        ),
    'Current edition': ('वर्तमान संस्करण', 'हालको संस्करण'),
    'Bundled edition': ('ऐप का मूल संस्करण', 'एपको मूल संस्करण'),
    'Downloaded edition': ('डाउनलोड किया संस्करण', 'डाउनलोड गरिएको संस्करण'),
    'Last download': ('अंतिम डाउनलोड', 'अन्तिम डाउनलोड'),
    'Last checked': ('अंतिम जाँच', 'अन्तिम जाँच'),
    'Only published scripture updates are downloaded. No sign-in is needed.': (
      'केवल प्रकाशित ग्रन्थ अद्यतन डाउनलोड होते हैं। साइन इन आवश्यक नहीं है।',
      'प्रकाशित ग्रन्थ अद्यावधिक मात्र डाउनलोड हुन्छन्। साइन इन आवश्यक छैन।',
    ),
    'Apply update': ('अद्यतन लागू करें', 'अद्यावधिक लागू गर्नुहोस्'),
    'Check for updates': ('अद्यतन जाँचें', 'अद्यावधिक जाँच्नुहोस्'),
    'Retry sync': ('समन्वयन फिर करें', 'समक्रमण पुनः गर्नुहोस्'),
    'Cloud backup confirmed': (
      'क्लाउड बैकअप की पुष्टि हुई',
      'क्लाउड ब्याकअप पुष्टि भयो',
    ),
    'No confirmed cloud backup yet': (
      'अभी क्लाउड बैकअप की पुष्टि नहीं हुई',
      'अहिलेसम्म क्लाउड ब्याकअप पुष्टि भएको छैन',
    ),
    'LANGUAGE': ('भाषा', 'भाषा'),
    'EXPLORE': ('अन्वेषणम्', 'अन्वेषणम्'),
    'Meaning language': ('अर्थ की भाषा', 'अर्थको भाषा'),
    'Tap a word to inspect its grammar and contextual meaning.': (
      'व्याकरण और सन्दर्भगत अर्थ के लिए पद चुनें।',
      'व्याकरण र सन्दर्भगत अर्थका लागि पद छान्नुहोस्।',
    ),
    'Curated translation is not yet available. English study text is shown; the original Sanskrit is unchanged.':
        (
          'सम्पादित अनुवाद अभी उपलब्ध नहीं है। अंग्रेज़ी अध्ययन-पाठ दिखाया गया है; मूल संस्कृत अपरिवर्तित है।',
          'सम्पादित अनुवाद अझै उपलब्ध छैन। अंग्रेजी अध्ययन-पाठ देखाइएको छ; मूल संस्कृत अपरिवर्तित छ।',
        ),
    'App language': ('ऐप की भाषा', 'एपको भाषा'),
    'Choose interface language. Original Sanskrit verses remain unchanged.': (
      'इंटरफ़ेस की भाषा चुनें। मूल संस्कृत श्लोक अपरिवर्तित रहेंगे।',
      'इन्टरफेसको भाषा छान्नुहोस्। मूल संस्कृत श्लोक अपरिवर्तित रहन्छन्।',
    ),
    'Back': ('वापस', 'पछाडि'),
    'Verse': ('श्लोक', 'श्लोक'),
    'Sanskrit shlokas only': ('केवल संस्कृत श्लोक', 'संस्कृत श्लोक मात्र'),
    'Search': ('अन्वेषणम्', 'अन्वेषणम्'),
    'Search · Anveṣaṇa': ('अन्वेषणम्', 'अन्वेषणम्'),
    'Settings': ('विन्यासः', 'विन्यासः'),
    'Settings · Vinyāsa': ('विन्यासः', 'विन्यासः'),
    'Home\nदर्शनम्': ('दर्शनम्', 'दर्शनम्'),
    'Reader\nग्रन्थः': ('ग्रन्थः', 'ग्रन्थः'),
    'Dictionary\nशब्दकोशः': ('शब्दावली', 'शब्दावली'),
    'Vocabulary\nशब्दावली': ('शब्दावली', 'शब्दावली'),
    'AI Acharya\nआचार्यः': ('आचार्यः', 'आचार्यः'),
    'Darśanam': ('दर्शनम्', 'दर्शनम्'),
    'Grantha': ('ग्रन्थः', 'ग्रन्थः'),
    'Śabdakośa': ('शब्दावली', 'शब्दावली'),
    'Śabdāvalī': ('शब्दावली', 'शब्दावली'),
    'Ācārya': ('आचार्यः', 'आचार्यः'),
    'Navigation Hub': ('मार्गदर्शनम्', 'मार्गदर्शनम्'),
    'Mārga · Your path': ('मार्गदर्शनम्', 'मार्गदर्शनम्'),
    'Select a portal to begin your contemplation.': (
      'मनन आरम्भ करने के लिए एक मार्ग चुनें।',
      'मनन आरम्भ गर्न एउटा मार्ग छान्नुहोस्।',
    ),
    'Vedanta': ('वेदान्तम्', 'वेदान्तम्'),
    'Reader': ('ग्रन्थ-पठनम्', 'ग्रन्थ-पठनम्'),
    'Dictionary': ('शब्दावली', 'शब्दावली'),
    'Vocabulary': ('शब्दावली', 'शब्दावली'),
    'वेदान्त-शब्दावली': ('वेदान्त-शब्दावली', 'वेदान्त-शब्दावली'),
    'शब्दावली': ('शब्दावली', 'शब्दावली'),
    'AI Acharya': ('आचार्यः', 'आचार्यः'),
    'Saved': ('सङ्ग्रहः', 'सङ्ग्रहः'),
    'Nididhyāsana': ('निदिध्यासनम्', 'निदिध्यासनम्'),
    'Continue reading': ('पठन जारी रखें', 'पठन जारी राख्नुहोस्'),
    'Vedantic concepts & classical analogies': (
      'वेदान्त-सिद्धान्त एवं दृष्टान्त',
      'वेदान्त-सिद्धान्त र दृष्टान्त',
    ),
    'Pause your journey': ('यात्रा को विराम दें', 'यात्रालाई विश्राम दिनुहोस्'),
    'Your reading place is kept for your return.': (
      'आपका पठन-स्थान सुरक्षित है।',
      'तपाईंको पठन-स्थान सुरक्षित छ।',
    ),
    'Saved verses': ('सङ्गृहीत श्लोक', 'सङ्गृहीत श्लोक'),
    'Stay here': ('यहीं रहें', 'यहीँ रहनुहोस्'),
    'Close app': ('ऐप बन्द करें', 'एप बन्द गर्नुहोस्'),
    'The library could not open': (
      'ग्रन्थालय नहीं खुल सका',
      'ग्रन्थालय खुल्न सकेन',
    ),
    'Please try again.': ('पुनः प्रयास करें।', 'फेरि प्रयास गर्नुहोस्।'),
    'Retry': ('पुनः प्रयास', 'फेरि प्रयास'),
    'Skip': ('छोड़ें', 'छोड्नुहोस्'),
    'Continue': ('आगे बढ़ें', 'अगाडि बढ्नुहोस्'),
    'Choose Language': ('भाषा चुनें', 'भाषा छान्नुहोस्'),
    'Select your preferred language for study and reflection. You can change this anytime in Settings.':
        (
          'अध्ययन एवं स्वाध्याय हेतु अपनी भाषा चुनें। इसे बाद में सेटिंग्स से बदला जा सकता है।',
          'अध्ययन तथा स्वाध्यायका लागि आफ्नो भाषा छान्नुहोस्। यसलाई पछि सेटिङ्सबाट परिवर्तन गर्न सकिन्छ।',
        ),
    'Language can be changed anytime in Settings': (
      'भाषा कभी भी सेटिंग्स में बदली जा सकती है',
      'भाषा जुनसुकै बेला सेटिङ्समा परिवर्तन गर्न सकिन्छ',
    ),
    'Language & theme can be changed anytime in Settings': (
      'भाषा एवं स्वरूप कभी भी सेटिंग्स में बदले जा सकते हैं',
      'भाषा तथा स्वरूप जुनसुकै बेला सेटिङ्समा परिवर्तन गर्न सकिन्छ',
    ),
    'Begin your journey': ('यात्रा आरम्भ करें', 'यात्रा आरम्भ गर्नुहोस्'),
    'Start Journey': ('यात्रा आरम्भ करें', 'यात्रा आरम्भ गर्नुहोस्'),
    'The Three Pillars of Vedanta': (
      'वेदान्त की प्रस्थानत्रयी',
      'वेदान्तको प्रस्थानत्रयी',
    ),
    'Read Like a Sacred Book': (
      'श्रद्धापूर्वक ग्रन्थ-पठन',
      'श्रद्धापूर्वक ग्रन्थ-पठन',
    ),
    'Research, Vocabulary & Acharya': (
      'अन्वेषण, शब्दावली एवं आचार्य',
      'अन्वेषण, शब्दावली र आचार्य',
    ),
    'Research, Dictionary & Acharya': (
      'अन्वेषण, शब्दावली एवं आचार्य',
      'अन्वेषण, शब्दावली र आचार्य',
    ),
    'Welcome to Vedanta — ĀtmaDīpa': (
      'वेदान्त आत्मदीप में स्वागतम्',
      'वेदान्त आत्मदीपमा स्वागतम्',
    ),
    'Choose your intention · सङ्कल्प': (
      'अपना सङ्कल्प चुनें',
      'आफ्नो सङ्कल्प छान्नुहोस्',
    ),
    'Daily Contemplation & Sanctuary': (
      'नित्य मनन एवं शरणम्',
      'नित्य मनन र शरणम्',
    ),
    'Browse verses, vocabulary and the Acharya guide.': (
      'श्लोक, शब्दावली और आचार्य-मार्गदर्शन देखें।',
      'श्लोक, शब्दावली र आचार्य-मार्गदर्शन हेर्नुहोस्।',
    ),
    'Browse verses, dictionary and the Acharya guide.': (
      'श्लोक, शब्दावली और आचार्य-मार्गदर्शन देखें।',
      'श्लोक, शब्दावली र आचार्य-मार्गदर्शन हेर्नुहोस्।',
    ),
    'Search word in Sanskrit or English': (
      'संस्कृत अथवा अंग्रेज़ी में शब्द खोजें',
      'संस्कृत वा अंग्रेजीमा शब्द खोज्नुहोस्',
    ),
    'Sanskrit vocabulary & roots': (
      'संस्कृत शब्दावली एवं धातु-मूल',
      'संस्कृत शब्दावली र धातु-मूल',
    ),
    'Word Details': ('शब्द विवरण', 'शब्द विवरण'),
    'Śabdāvalī Details': ('शब्दावली विवरणम्', 'शब्दावली विवरणम्'),
    'Canonical Scripture Verses': ('प्रमाण श्लोक', 'प्रमाण श्लोक'),
    'Enter Sanctuary · प्रवेशः': ('प्रवेशः', 'प्रवेशः'),
    'Enter Sanctuary': ('प्रवेशः', 'प्रवेशः'),
    'Preparing your sanctuary...': (
      'साधना स्थली तैयार की जा रही है...',
      'साधना स्थल तयार गरिँदैछ...',
    ),
    'Preparing essential scriptures for your first reading...': (
      'पहले पाठ के लिए आवश्यक शास्त्र तैयार किए जा रहे हैं...',
      'पहिलो पठनका लागि आवश्यक शास्त्रहरू तयार गरिँदैछन्...',
    ),
    'Internet connection is required on first launch to download essential scripture content.':
        (
          'पहली बार आवश्यक शास्त्र सामग्री डाउनलोड करने के लिए इंटरनेट आवश्यक है।',
          'पहिलो पटक आवश्यक शास्त्र सामग्री डाउनलोड गर्न इन्टरनेट आवश्यक छ।',
        ),
    'Your sanctuary is ready': (
      'साधना स्थली प्रस्तुत है',
      'साधना स्थल तयार भयो',
    ),
    'Continue Offline': ('ऑफ़लाइन जारी रखें', 'अफलाइन जारी राख्नुहोस्'),
    'Continues automatically': ('स्वतः आगे बढ़ेगा', 'स्वतः अगाडि बढ्छ'),
    'All scriptures': ('समस्त ग्रन्थाः', 'समस्त ग्रन्थाः'),
    'All Scriptures': ('समस्त ग्रन्थाः', 'समस्त ग्रन्थाः'),
    'Major Upanishads': ('मुख्य उपनिषदः', 'मुख्य उपनिषदः'),
    'Available texts': ('उपलब्ध ग्रन्थाः', 'उपलब्ध ग्रन्थाः'),
    'Start Reading': ('पठनं प्रारभताम्', 'पठनं प्रारभताम्'),
    'पठनं प्रारभताम् · Start Reading': ('पठनं प्रारभताम्', 'पठनं प्रारभताम्'),
    'Read in context': ('सन्दर्भ सहित पढ़ें', 'सन्दर्भसहित पढ्नुहोस्'),
    'Table of contents': ('विषय-सूची', 'विषय-सूची'),
    'Bookmark verse': ('श्लोक सङ्गृहीत करें', 'श्लोक सङ्गृहीत गर्नुहोस्'),
    'Save verse': ('श्लोक सङ्गृहीत करें', 'श्लोक सङ्गृहीत गर्नुहोस्'),
    'Remove bookmark': ('सङ्ग्रह से हटाएँ', 'सङ्ग्रहबाट हटाउनुहोस्'),
    'Reader options': ('पठन विकल्प', 'पठन विकल्प'),
    'Filter or search': ('छाँटें या खोजें', 'छान्नुहोस् वा खोज्नुहोस्'),
    'Acharya options': ('आचार्य विकल्प', 'आचार्य विकल्प'),
    'Send inquiry preview': ('प्रश्न भेजें', 'प्रश्न पठाउनुहोस्'),
    'Close FAQs': ('प्रश्नोत्तर बन्द करें', 'प्रश्नोत्तर बन्द गर्नुहोस्'),
    'Close table of contents': (
      'विषय-सूची बन्द करें',
      'विषय-सूची बन्द गर्नुहोस्',
    ),
    'Clear filter': ('छँटाई हटाएँ', 'छनोट हटाउनुहोस्'),
    'Copy contemplation': ('मनन की प्रतिलिपि', 'मनन प्रतिलिपि'),
    'Share contemplation': ('मनन साझा करें', 'मनन साझा गर्नुहोस्'),
    'Close': ('बन्द करें', 'बन्द गर्नुहोस्'),
    'Copy verse': ('श्लोक की प्रतिलिपि', 'श्लोक प्रतिलिपि'),
    'Share verse': ('श्लोक साझा करें', 'श्लोक साझा गर्नुहोस्'),
    'Clear query': ('खोज मिटाएँ', 'खोज मेटाउनुहोस्'),
    'Previous introduction': ('पिछला परिचय', 'अघिल्लो परिचय'),
    'Show API key': ('API कुंजी दिखाएँ', 'API कुञ्जी देखाउनुहोस्'),
    'Hide API key': ('API कुंजी छिपाएँ', 'API कुञ्जी लुकाउनुहोस्'),
    'Go to verse': ('श्लोक पर जाएँ', 'श्लोकमा जानुहोस्'),
    'Shloka size': ('श्लोक आकार', 'श्लोक आकार'),
    'Customize Verse layout': ('श्लोक-विन्यास', 'श्लोक-विन्यास'),
    'Ask Acharya': ('आचार्य से पूछें', 'आचार्यलाई सोध्नुहोस्'),
    'Share': ('साझा करें', 'साझा गर्नुहोस्'),
    'Enter full screen': ('पूर्ण स्क्रीन', 'पूर्ण स्क्रिन'),
    'Exit full screen': ('पूर्ण स्क्रीन से बाहर', 'पूर्ण स्क्रिनबाट बाहिर'),
    'Previous verse': ('पूर्व श्लोक', 'अघिल्लो श्लोक'),
    'Next verse': ('अगला श्लोक', 'अर्को श्लोक'),
    'Current verse': ('वर्तमान श्लोक', 'वर्तमान श्लोक'),
    'Key concepts': ('मुख्य सिद्धान्ताः', 'मुख्य सिद्धान्ताः'),
    'Play chant': ('पाठ सुनें', 'पाठ सुन्नुहोस्'),
    'Stop chant': ('पाठ रोकें', 'पाठ रोक्नुहोस्'),
    'Explore with AI Acharya': ('आचार्य के साथ मनन', 'आचार्यसँग मनन'),
    'Deepen the inquiry': ('मनन गहन करें', 'मनन गहन गर्नुहोस्'),
    'Original Sanskrit Verse': ('मूल संस्कृत श्लोकः', 'मूल संस्कृत श्लोकः'),
    'Roman Transliteration': ('रोमन लिप्यन्तरणम्', 'रोमन लिप्यन्तरणम्'),
    'Roman Transliteration (IAST)': (
      'रोमन लिप्यन्तरणम् (IAST)',
      'रोमन लिप्यन्तरण (IAST)',
    ),
    'Meaning As It Is': ('यथार्थ भावार्थः', 'यथार्थ भावार्थः'),
    'Sanskrit shloka size': ('संस्कृत श्लोक आकार', 'संस्कृत श्लोक आकार'),
    'Only the original Sanskrit verse changes.': (
      'केवल मूल संस्कृत श्लोक का आकार बदलेगा।',
      'मूल संस्कृत श्लोकको आकार मात्र बदलिन्छ।',
    ),
    'Small · लघु': ('लघु', 'लघु'),
    'Medium · मध्यम': ('मध्यम', 'मध्यम'),
    'Large · दीर्घ': ('दीर्घ', 'दीर्घ'),
    'Reset': ('पुनःस्थापित करें', 'पुनःस्थापित गर्नुहोस्'),
    'Done': ('पूर्ण', 'सम्पन्न'),
    'Chanting & recitation': ('मन्त्र-पाठः', 'मन्त्र-पाठः'),
    'Voice & audio settings': (
      'वाणी एवं श्रव्य विन्यास',
      'वाणी र श्रव्य विन्यास',
    ),
    'Copied': ('प्रतिलिपि बनाई गई', 'प्रतिलिपि बनाइयो'),
    'APPEARANCE': ('स्वरूपम्', 'स्वरूपम्'),
    'Color Theme': ('वर्ण-संयोजनम्', 'वर्ण-संयोजनम्'),
    'Sacred Parchment, Temple Night, or your device theme.': (
      'उज्ज्वल, रात्रि अथवा उपकरण का स्वरूप चुनें।',
      'उज्ज्वल, रात्रि वा उपकरणको स्वरूप छान्नुहोस्।',
    ),
    'Light': ('उज्ज्वल', 'उज्ज्वल'),
    'Dark': ('रात्रि', 'रात्रि'),
    'System': ('उपकरण', 'उपकरण'),
    'SCRIPTURE READING': ('शास्त्र-पठनम्', 'शास्त्र-पठनम्'),
    'GRANTHA READING': ('शास्त्र-पठनम्', 'शास्त्र-पठनम्'),
    'Verse Layout': ('श्लोक-विन्यासः', 'श्लोक-विन्यासः'),
    'Reorder sections and configure visibility.': (
      'अंशों का क्रम और दृश्यता निर्धारित करें।',
      'अंशहरूको क्रम र दृश्यता मिलाउनुहोस्।',
    ),
    'IAST Transliteration': ('IAST लिप्यन्तरणम्', 'IAST लिप्यन्तरणम्'),
    'Romanized Sanskrit beneath the original.': (
      'मूल श्लोक के नीचे रोमन संस्कृत।',
      'मूल श्लोकमुनि रोमन संस्कृत।',
    ),
    'Keep Screen Awake': ('स्क्रीन जाग्रत रखें', 'स्क्रिन जागा राख्नुहोस्'),
    'Continue reading without the display timing out.': (
      'बिना अवरोध पठन जारी रखें।',
      'स्क्रिन ननिभाई पठन जारी राख्नुहोस्।',
    ),
    'Sanskrit Verse Font Size': (
      'संस्कृत श्लोक अक्षर-आकार',
      'संस्कृत श्लोक अक्षर-आकार',
    ),
    'Sanskrit Verse Font': (
      'संस्कृत श्लोक लिपि-शैली',
      'संस्कृत श्लोक लिपि-शैली',
    ),
    'Sanskrit font': ('संस्कृत लिपि-शैली', 'संस्कृत लिपि-शैली'),
    'Choose typography for canonical Sanskrit shlokas.': (
      'मूल संस्कृत श्लोकों के लिए पारम्परिक लिपि-शैली चुनें।',
      'मूल संस्कृत श्लोकका लागि पारम्परिक लिपि-शैली छान्नुहोस्।',
    ),
    'Verse Study Language': ('श्लोक-अध्ययन भाषा', 'श्लोक-अध्ययन भाषा'),
    'Verse study language': ('श्लोक-अध्ययन भाषा', 'श्लोक-अध्ययन भाषा'),
    'Choose language for verse meanings and commentary.': (
      'श्लोक के अर्थ एवं भाष्य की भाषा चुनें।',
      'श्लोकको अर्थ र व्याख्याको भाषा छान्नुहोस्।',
    ),
    'Language for verse meaning, commentary, and word breakdown.': (
      'श्लोक के अर्थ, भाष्य एवं पदच्छेद की भाषा।',
      'श्लोकको अर्थ, व्याख्या र पदच्छेदको भाषा।',
    ),
    'CHANTING VOICE & AUDIO': (
      'मन्त्र-पाठ एवं श्रवणम्',
      'मन्त्र-पाठ र श्रवणम्',
    ),
    'Voice Engine': ('वाणी माध्यम', 'वाणी माध्यम'),
    'Choose how verses will be recited.': (
      'श्लोक-पाठ का माध्यम चुनें।',
      'श्लोक-पाठको माध्यम छान्नुहोस्।',
    ),
    'Recitation Voice': ('पाठ-वाणी', 'पाठ-वाणी'),
    'Chanting Pace': ('पाठ-गति', 'पाठ-गति'),
    'VEDANTA AI PRECEPTOR': ('वेदान्त आचार्यः', 'वेदान्त आचार्यः'),
    'VEDĀNTA ĀCĀRYA': ('वेदान्त आचार्यः', 'वेदान्त आचार्यः'),
    'Philosophical Preceptor': ('तत्त्वोपदेशकः', 'तत्त्वोपदेशकः'),
    'DATA & PRIVACY': ('दत्तांश एवं गोपनीयता', 'तथ्याङ्क र गोपनीयता'),
    'Saved Verses': ('सङ्गृहीत श्लोकाः', 'सङ्गृहीत श्लोकाः'),
    'Private & On-Device': ('निजी एवं उपकरण में', 'निजी र उपकरणमै'),
    'ACTIONS': ('क्रियाः', 'क्रियाः'),
    'Restore Appearance & Audio Defaults': (
      'स्वरूप एवं श्रव्य पुनःस्थापित करें',
      'स्वरूप र श्रव्य पुनःस्थापित गर्नुहोस्',
    ),
    'Replay Spiritual Journey': (
      'आध्यात्मिक यात्रा पुनः देखें',
      'आध्यात्मिक यात्रा फेरि हेर्नुहोस्',
    ),
    'ABOUT': ('परिचयः', 'परिचयः'),
    'Cancel': ('निरस्त करें', 'रद्द गर्नुहोस्'),
    'Confirm': ('पुष्टि करें', 'पुष्टि गर्नुहोस्'),
    'Clear': ('मिटाएँ', 'मेटाउनुहोस्'),
    'FAQ': ('प्रश्नोत्तरम्', 'प्रश्नोत्तरम्'),
    'Suggested inquiries': ('सुझाए गए प्रश्न', 'सुझाइएका प्रश्न'),
    'Explore questions & answers': (
      'प्रश्नोत्तर देखें',
      'प्रश्नोत्तर हेर्नुहोस्',
    ),
    'Questions for inquiry': ('मनन के प्रश्न', 'मननका प्रश्न'),
    'Search questions': ('प्रश्न खोजें', 'प्रश्न खोज्नुहोस्'),
    'Your question about this verse': (
      'इस श्लोक पर आपका प्रश्न',
      'यस श्लोकबारे तपाईंको प्रश्न',
    ),
    'Search a term': ('पद खोजें', 'पद खोज्नुहोस्'),
    'Try: atman, maya, moksha': (
      'जैसे: आत्मन्, माया, मोक्ष',
      'जस्तै: आत्मन्, माया, मोक्ष',
    ),
    'Filter saved verses…': (
      'सङ्गृहीत श्लोक छाँटें…',
      'सङ्गृहीत श्लोक छान्नुहोस्…',
    ),
    'Scripture': ('ग्रन्थः', 'ग्रन्थः'),
    'Chapter': ('अध्यायः', 'अध्यायः'),
    'Find a scripture': ('ग्रन्थ खोजें', 'ग्रन्थ खोज्नुहोस्'),
    'Veda': ('वेदः', 'वेदः'),
    'Filter verse: 2.47 or a word': (
      'श्लोक सङ्ख्या अथवा शब्द खोजें',
      'श्लोक सङ्ख्या वा शब्द खोज्नुहोस्',
    ),
    'Filter verse number or word': (
      'श्लोक सङ्ख्या अथवा शब्द खोजें',
      'श्लोक सङ्ख्या वा शब्द खोज्नुहोस्',
    ),
    'Search scriptures': ('ग्रन्थ खोजें', 'ग्रन्थ खोज्नुहोस्'),
    'Verse number': ('श्लोक क्रमाङ्क', 'श्लोक क्रमाङ्क'),
    'Enter verse number (e.g. 1)': (
      'श्लोक क्रमाङ्क दर्ज करें (उदा. 1)',
      'श्लोक सङ्ख्या राख्नुहोस् (उदा. 1)',
    ),
    'Select a scripture filter above first': (
      'पहले ऊपर ग्रन्थ चुनें',
      'पहिले माथि ग्रन्थ छान्नुहोस्',
    ),
    'Select a Scripture Filter': (
      'ग्रन्थ फ़िल्टर चुनें',
      'ग्रन्थ फिल्टर छान्नुहोस्',
    ),
    'Select a scripture filter above first to search by verse number.': (
      'श्लोक क्रमाङ्क से खोजने के लिए पहले ऊपर ग्रन्थ चुनें।',
      'श्लोक सङ्ख्याबाट खोज्न पहिले माथि ग्रन्थ छान्नुहोस्।',
    ),
    'Choose a scripture filter above first to search by verse number.': (
      'श्लोक क्रमाङ्क से खोजने के लिए पहले ऊपर ग्रन्थ चुनें।',
      'श्लोक सङ्ख्याबाट खोज्न पहिले माथि ग्रन्थ छान्नुहोस्।',
    ),
    'Search a word or concept': (
      'शब्द या सिद्धान्त खोजें',
      'शब्द वा सिद्धान्त खोज्नुहोस्',
    ),
    'AI Provider': ('AI प्रदाता', 'AI प्रदायक'),
    'AI Model': ('AI मॉडल', 'AI मोडेल'),
    'Select a model during connection setup': (
      'कनेक्शन के समय मॉडल चुनें',
      'जडान गर्दा मोडेल छान्नुहोस्',
    ),
    'Connection form preview; key stays in memory.': (
      'कनेक्शन-प्रारूप; कुंजी केवल स्मृति में रहेगी।',
      'जडान-नमुना; कुञ्जी स्मृतिमै रहन्छ।',
    ),
    'Discourse language': ('संवाद की भाषा', 'संवादको भाषा'),
    'Set up AI · explore FAQs meanwhile': (
      'AI विन्यास करें · तब तक प्रश्नोत्तर देखें',
      'AI मिलाउनुहोस् · अहिलेलाई प्रश्नोत्तर हेर्नुहोस्',
    ),
    'Your question for Acharya…': (
      'आचार्य से अपना प्रश्न…',
      'आचार्यलाई तपाईंको प्रश्न…',
    ),
    'All Words': ('समस्त शब्दाः', 'समस्त शब्दाः'),
    'No terms found': ('कोई पद नहीं मिला', 'कुनै पद भेटिएन'),
    'Pronunciation': ('उच्चारणम्', 'उच्चारणम्'),
    'Explore Scriptures': ('ग्रन्थ देखें', 'ग्रन्थ हेर्नुहोस्'),
    'All Chapters': ('समस्त अध्यायाः', 'समस्त अध्यायाः'),
    'Keywords': ('मुख्य शब्द', 'मुख्य शब्द'),
    'Verse #': ('श्लोक क्रमाङ्क', 'श्लोक क्रमाङ्क'),
    'Begin an inquiry': ('अन्वेषण आरम्भ करें', 'अन्वेषण आरम्भ गर्नुहोस्'),
    'No Verses Found': ('कोई श्लोक नहीं मिला', 'कुनै श्लोक भेटिएन'),
    'Understand →': ('समझें →', 'बुझ्नुहोस् →'),
    'Related scripture verses': (
      'सम्बद्ध शास्त्र-श्लोकाः',
      'सम्बद्ध शास्त्र-श्लोकाः',
    ),
    'Profile & Cloud Sync': (
      'परिचय एवं क्लाउड समन्वयन',
      'परिचय र क्लाउड समक्रमण',
    ),
    'Clear conversation?': ('संवाद मिटाएँ?', 'संवाद मेटाउने?'),
    'The current conversation will be removed. Saved verses are kept.': (
      'वर्तमान संवाद मिटा दिया जाएगा। सङ्गृहीत श्लोक सुरक्षित रहेंगे।',
      'हालको संवाद मेटाइनेछ। सङ्गृहीत श्लोक सुरक्षित रहनेछन्।',
    ),
    'Clear Chat': ('संवाद मिटाएँ', 'संवाद मेटाउनुहोस्'),
    'AI Model Settings…': ('AI मॉडल विन्यास…', 'AI मोडेल विन्यास…'),
    'Setup': ('व्यवस्था करें', 'व्यवस्था गर्नुहोस्'),
    '108 Upanishads': ('१०८ उपनिषद्', '१०८ उपनिषद्'),
    'All Vedas': ('समस्त वेदाः', 'समस्त वेदाः'),
    'Read': ('पढ़ें', 'पढ्नुहोस्'),
    'Canon': ('शास्त्र-सूची', 'शास्त्र-सूची'),
    'शास्त्र-स्वरूपम् · The stream': ('शास्त्र-स्वरूपम्', 'शास्त्र-स्वरूपम्'),
    'मुक्तिका-क्रमः · The canonical 108': (
      'मुक्तिका-क्रमः · १०८ उपनिषद्',
      'मुक्तिका-क्रमः · १०८ उपनिषद्',
    ),
    'Available texts open for reading. Other entries show their place in the canon.':
        (
          'उपलब्ध ग्रन्थ पठन के लिए खुलते हैं। अन्य प्रविष्टियाँ शास्त्र-सूची में उनका स्थान दिखाती हैं।',
          'उपलब्ध ग्रन्थ पढ्न खुल्छन्। अन्य प्रविष्टिले शास्त्र-सूचीमा तिनको स्थान देखाउँछन्।',
        ),
    'This text is listed in the canon; its full reading content is not included in this collection.':
        (
          'यह ग्रन्थ शास्त्र-सूची में है; इसकी पूर्ण पाठ्य-सामग्री इस संग्रह में सम्मिलित नहीं है।',
          'यो ग्रन्थ शास्त्र-सूचीमा छ; यसको पूर्ण पाठ्य-सामग्री यस सङ्ग्रहमा समावेश छैन।',
        ),
    'Bookshelf grid': ('ग्रन्थ-जालक', 'ग्रन्थ-जालक'),
    'List view': ('सूची दृश्य', 'सूची दृश्य'),
    'Chapters / Adhyāyas': ('अध्याय', 'अध्याय'),
    'Verses / Mantras': ('श्लोक / मन्त्र', 'श्लोक / मन्त्र'),
    'chapter': ('अध्याय', 'अध्याय'),
    'chapters': ('अध्याय', 'अध्याय'),
    'verse': ('श्लोक', 'श्लोक'),
    'verses': ('श्लोक', 'श्लोक'),
    'Overview': ('परिचय', 'परिचय'),
    'Central Theme': ('केन्द्रीय-तात्पर्यम्', 'केन्द्रीय-तात्पर्यम्'),
    'Chapter Outline': ('अध्याय-संरचना', 'अध्याय-संरचना'),
    'Vedanta Stream / Canon': (
      'वेदान्त परम्परा / शास्त्र-सूची',
      'वेदान्त परम्परा / शास्त्र-सूची',
    ),
    'केन्द्रीय-तात्पर्यम् · Central Theme': (
      'केन्द्रीय-तात्पर्यम्',
      'केन्द्रीय-तात्पर्यम्',
    ),
    'विवरणम् · Philosophical Overview': (
      'दार्शनिक विवरणम्',
      'दार्शनिक विवरणम्',
    ),
    'अध्याय-संरचना · Chapter Outline': ('अध्याय-संरचना', 'अध्याय-संरचना'),
    'प्रकरण ग्रन्थाः · Prakaraṇa Granthas': (
      'प्रकरण ग्रन्थाः',
      'प्रकरण ग्रन्थाः',
    ),
    'ĀtmaDīpa': ('आत्मदीप', 'आत्मदीप'),
    'Light Yourself': ('स्वयं को आलोकित करें', 'आफैँलाई आलोकित गर्नुहोस्'),
    'Version 1.0.0 · Light Yourself': (
      'संस्करण 1.0.0 · स्वयं को आलोकित करें',
      'संस्करण 1.0.0 · आफैँलाई आलोकित गर्नुहोस्',
    ),
    'ĀtmaDīpa v1.0.0 · Light Yourself': (
      'आत्मदीप v1.0.0 · स्वयं को आलोकित करें',
      'आत्मदीप v1.0.0 · आफैँलाई आलोकित गर्नुहोस्',
    ),
    'Vedanta · ĀtmaDīpa': ('वेदान्त · आत्मदीप', 'वेदान्त · आत्मदीप'),
    'Vedanta — ĀtmaDīpa': ('वेदान्त — आत्मदीप', 'वेदान्त — आत्मदीप'),
    'Your personal sanctuary for contemplative study.': (
      'मननपूर्ण अध्ययन के लिए आपका निजी शान्त स्थान।',
      'मननपूर्ण अध्ययनका लागि तपाईंको निजी शान्त स्थान।',
    ),
    'Sign In': ('साइन इन करें', 'साइन इन गर्नुहोस्'),
    'Create Account': ('खाता बनाएँ', 'खाता बनाउनुहोस्'),
    'Choose Photo or Sacred Emblem': (
      'चित्र या पवित्र चिह्न चुनें',
      'तस्बिर वा पवित्र चिह्न छान्नुहोस्',
    ),
    'Display Name': ('प्रदर्शित नाम', 'देखाइने नाम'),
    'Spiritual Focus / Title (Optional)': (
      'आध्यात्मिक अभिरुचि / उपाधि (वैकल्पिक)',
      'आध्यात्मिक अभिरुचि / उपाधि (वैकल्पिक)',
    ),
    'Contemplative Aspiration / Intent (Optional)': (
      'मनन की आकांक्षा / सङ्कल्प (वैकल्पिक)',
      'मननको आकाङ्क्षा / सङ्कल्प (वैकल्पिक)',
    ),
    'Email Address': ('ईमेल पता', 'इमेल ठेगाना'),
    'Password': ('पासवर्ड', 'पासवर्ड'),
    'or continue with': ('या इससे आगे बढ़ें', 'वा यसबाट अगाडि बढ्नुहोस्'),
    'Sign in with Google': (
      'Google से साइन इन करें',
      'Google बाट साइन इन गर्नुहोस्',
    ),
    'Continue without login': (
      'बिना साइन इन आगे बढ़ें',
      'साइन इन नगरी अगाडि बढ्नुहोस्',
    ),
    'AtmaDeepa is 100% offline-ready. Signing in enables encrypted cloud backup for your bookmarks and settings across devices. Your spiritual notes remain strictly private.':
        (
          'आत्मदीप पूर्णतः ऑफ़लाइन उपयोग के लिए तैयार है। साइन इन करने पर आपके सङ्ग्रह और विन्यास का सुरक्षित क्लाउड बैकअप उपलब्ध होता है। आपके आध्यात्मिक नोट निजी रहते हैं।',
          'आत्मदीप पूर्ण रूपमा अफलाइन प्रयोगका लागि तयार छ। साइन इन गरेपछि तपाईंका सङ्ग्रह र विन्यासको सुरक्षित क्लाउड ब्याकअप उपलब्ध हुन्छ। तपाईंका आध्यात्मिक टिप्पणी निजी रहन्छन्।',
        ),
    'e.g. Jnana Seeker': ('उदा. ज्ञान साधक', 'उदा. ज्ञान साधक'),
    'e.g. Mumukshu, Advaita Sadhaka': (
      'उदा. मुमुक्षु, अद्वैत साधक',
      'उदा. मुमुक्षु, अद्वैत साधक',
    ),
    'e.g. Meditating on the Upanishads and inner freedom...': (
      'उदा. उपनिषदों और आन्तरिक मुक्ति पर मनन...',
      'उदा. उपनिषद् र आन्तरिक मुक्तिमा मनन...',
    ),
    'Please enter your name.': (
      'कृपया अपना नाम दर्ज करें।',
      'कृपया आफ्नो नाम लेख्नुहोस्।',
    ),
    'Please enter a valid email address.': (
      'कृपया मान्य ईमेल पता दर्ज करें।',
      'कृपया मान्य इमेल ठेगाना लेख्नुहोस्।',
    ),
    'Password must be at least 6 characters.': (
      'पासवर्ड कम से कम ६ अक्षरों का होना चाहिए।',
      'पासवर्ड कम्तीमा ६ अक्षरको हुनुपर्छ।',
    ),
    'Sign Out?': ('साइन आउट करें?', 'साइन आउट गर्ने?'),
    'Your local bookmarks and reading progress will remain on this device. You can sign in anytime to re-sync with your cloud account.':
        (
          'आपके स्थानीय सङ्ग्रह और पठन-प्रगति इस उपकरण पर रहेंगे। क्लाउड खाते से पुनः समन्वयन के लिए कभी भी साइन इन कर सकते हैं।',
          'तपाईंका स्थानीय सङ्ग्रह र पठन-प्रगति यस उपकरणमै रहनेछन्। क्लाउड खातासँग फेरि समक्रमण गर्न जुनसुकै बेला साइन इन गर्न सक्नुहुन्छ।',
        ),
    'Sign Out': ('साइन आउट करें', 'साइन आउट गर्नुहोस्'),
    'Signing out...': ('साइन आउट हो रहा है...', 'साइन आउट हुँदैछ...'),
    'Signing out': ('साइन आउट हो रहा है', 'साइन आउट हुँदैछ'),
    'Spiritual Aspiration (Sankalpa)': (
      'आध्यात्मिक आकांक्षा (सङ्कल्प)',
      'आध्यात्मिक आकाङ्क्षा (सङ्कल्प)',
    ),
    'Edit Profile & Spiritual Details': (
      'परिचय एवं आध्यात्मिक विवरण बदलें',
      'परिचय र आध्यात्मिक विवरण बदल्नुहोस्',
    ),
    'CLOUD SYNCHRONIZATION': ('क्लाउड समन्वयन', 'क्लाउड समक्रमण'),
    'Sign In to Sync Data': (
      'दत्तांश समन्वयन के लिए साइन इन करें',
      'तथ्याङ्क समक्रमण गर्न साइन इन गर्नुहोस्',
    ),
    'PERSONAL STUDY DATA': ('निजी अध्ययन दत्तांश', 'निजी अध्ययन तथ्याङ्क'),
    'Bookmarked for meditation': ('मनन के लिए सङ्गृहीत', 'मननका लागि सङ्गृहीत'),
    'Active Reading Places': ('सक्रिय पठन-स्थान', 'सक्रिय पठन-स्थान'),
    'Scripture chapters in progress': (
      'प्रगतिशील ग्रन्थ-अध्याय',
      'अध्ययनरत ग्रन्थ-अध्याय',
    ),
    'PRIVACY & ISOLATION': ('गोपनीयता एवं पृथक्करण', 'गोपनीयता र पृथकीकरण'),
    'Zero-Knowledge Personal Study': (
      'निजी अध्ययन संरक्षण',
      'निजी अध्ययन संरक्षण',
    ),
    'Your bookmarks, reading progress, and backed-up settings belong to your signed-in account. Other app users cannot read them. Authorized service operators can access cloud records; backups are not end-to-end encrypted.':
        (
          'आपके सङ्ग्रह, पठन-प्रगति और सुरक्षित विन्यास आपके साइन-इन खाते से जुड़े हैं। ऐप के अन्य उपयोगकर्ता उन्हें नहीं पढ़ सकते। अधिकृत सेवा संचालक क्लाउड अभिलेख देख सकते हैं; बैकअप एंड-टू-एंड एन्क्रिप्टेड नहीं हैं।',
          'तपाईंका सङ्ग्रह, पठन-प्रगति र सुरक्षित विन्यास तपाईंको साइन-इन खातासँग सम्बन्धित छन्। एपका अन्य प्रयोगकर्ताले ती पढ्न सक्दैनन्। अधिकृत सेवा सञ्चालकले क्लाउड अभिलेख हेर्न सक्छन्; ब्याकअप एन्ड-टु-एन्ड इन्क्रिप्टेड छैनन्।',
        ),
    'Sign Out of Account': (
      'खाते से साइन आउट करें',
      'खाताबाट साइन आउट गर्नुहोस्',
    ),
    'Account & Session': ('खाता और सत्र', 'खाता र सत्र'),
    'Session & permanent account deletion': (
      'सत्र एवं स्थायी खाता विलोपन',
      'सत्र तथा स्थायी खाता मेटाउने विकल्प',
    ),
    'Staying signed in keeps your daily Sadhana streak, Dipa offerings, personal verse notes, and Sangha circles synced automatically.':
        (
          'साइन इन रहने से आपका दैनिक साधना क्रम, दीप अर्पण, निजी श्लोक-टिप्पणियाँ और सङ्घ मण्डल स्वतः समन्वयित रहते हैं।',
          'साइन इन रहिरहँदा तपाईंको दैनिक साधना क्रम, दीप अर्पण, निजी श्लोक टिप्पणी र सङ्घ मण्डल स्वतः समक्रमण भइरहन्छन्।',
        ),
    'Sign out of this device': (
      'इस उपकरण से साइन आउट करें',
      'यस उपकरणबाट साइन आउट गर्नुहोस्',
    ),
    'Stay in your sanctuary?': (
      'क्या अपने साधना-धाम में बने रहें?',
      'आफ्नो साधना-धाममा रहिरहनुहुन्छ?',
    ),
    'Signing out pauses cloud sync on this device. Your Sadhana streak, Dipa offerings, and personal notes remain safe—staying signed in keeps your daily practice seamless.':
        (
          'साइन आउट करने से इस उपकरण पर क्लाउड समन्वयन रुक जाएगा। आपका साधना क्रम, दीप अर्पण और निजी टिप्पणियाँ सुरक्षित रहेंगी—साइन इन बने रहने से आपका नित्य अभ्यास निर्बाध चलता रहता है।',
          'साइन आउट गर्दा यस उपकरणमा क्लाउड समक्रमण रोकिनेछ। तपाईंको साधना क्रम, दीप अर्पण र निजी टिप्पणीहरू सुरक्षित रहन्छन्—साइन इन रहिरहँदा दैनिक अभ्यास सहज रहन्छ।',
        ),
    'Sign Out Anyway': ('फिर भी साइन आउट करें', 'तैपनि साइन आउट गर्नुहोस्'),
    'Stay Signed In': ('साइन इन बने रहें', 'साइन इन नै रहनुहोस्'),
    'Delete Account Permanently': (
      'खाता स्थायी रूप से मिटाएँ',
      'खाता स्थायी रूपमा मेटाउनुहोस्',
    ),
    'Permanently erase your account, cloud data, and Sangha profile.': (
      'अपना खाता, क्लाउड दत्तांश और सङ्घ परिचय स्थायी रूप से मिटाएँ।',
      'आफ्नो खाता, क्लाउड तथ्याङ्क र सङ्घ परिचय स्थायी रूपमा मेटाउनुहोस्।',
    ),
    'Delete Account Permanently?': (
      'क्या खाता स्थायी रूप से मिटाएँ?',
      'खाता स्थायी रूपमा मेटाउने हो?',
    ),
    'This permanently erases your AtmaDeepa account, synced bookmarks, verse notes, Dipa balance, and Sangha profile. This action cannot be undone.':
        (
          'इससे आपका आत्मदीप खाता, समन्वयित सङ्ग्रह, श्लोक-टिप्पणियाँ, दीप शेष और सङ्घ परिचय स्थायी रूप से मिट जाएँगे। यह क्रिया पूर्ववत् नहीं की जा सकती।',
          'यसले तपाईंको आत्मदीप खाता, समक्रमित सङ्ग्रह, श्लोक टिप्पणी, दीप शेष र सङ्घ परिचय स्थायी रूपमा मेटाउँछ। यो कार्य फिर्ता गर्न सकिँदैन।',
        ),
    'Type DELETE to confirm permanent deletion:': (
      'स्थायी विलोपन की पुष्टि के लिए DELETE लिखें:',
      'स्थायी रूपमा मेटाउने पुष्टि गर्न DELETE लेख्नुहोस्:',
    ),
    'Deleting…': ('मिटाया जा रहा है…', 'मेटाउँदै छ…'),
    'Delete Permanently': ('स्थायी रूप से मिटाएँ', 'स्थायी रूपमा मेटाउनुहोस्'),
    'Your account and synced data have been permanently deleted.': (
      'आपका खाता और समन्वयित दत्तांश स्थायी रूप से मिटा दिए गए हैं।',
      'तपाईंको खाता र समक्रमित तथ्याङ्क स्थायी रूपमा मेटिएका छन्।',
    ),
    'Re-authentication is required before deleting your account.': (
      'खाता मिटाने से पहले पुनः प्रमाणीकरण आवश्यक है।',
      'खाता मेटाउनुअघि पुनः प्रमाणीकरण आवश्यक छ।',
    ),
    'Confirm Password': ('पासवर्ड की पुष्टि करें', 'पासवर्ड पुष्टि गर्नुहोस्'),
    'For your security, enter your account password to complete permanent deletion.':
        (
          'आपकी सुरक्षा के लिए, स्थायी विलोपन पूर्ण करने हेतु अपने खाते का पासवर्ड दर्ज करें।',
          'तपाईंको सुरक्षाका लागि, स्थायी मेटाउने कार्य पूरा गर्न खाताको पासवर्ड लेख्नुहोस्।',
        ),
    'You may update your profile, clear local preferences, sign out, or permanently delete your account and cloud data anytime under Profile → Study Data & Privacy → Account & Session.':
        (
          'आप कभी भी परिचय → अध्ययन दत्तांश एवं गोपनीयता → खाता और सत्र में जाकर अपना परिचय बदल सकते हैं, स्थानीय वरीयताएँ हटा सकते हैं, साइन आउट कर सकते हैं या अपना खाता व क्लाउड दत्तांश स्थायी रूप से मिटा सकते हैं।',
          'तपाईं जुनसुकै बेला परिचय → अध्ययन तथ्याङ्क र गोपनीयता → खाता र सत्र मा गएर आफ्नो परिचय बदल्न, स्थानीय प्राथमिकता हटाउन, साइन आउट गर्न वा खाता र क्लाउड तथ्याङ्क स्थायी रूपमा मेटाउन सक्नुहुन्छ।',
        ),
    'Edit Seeker Profile': (
      'साधक परिचय सम्पादित करें',
      'साधक परिचय सम्पादन गर्नुहोस्',
    ),
    'Change Sacred Emblem / Photo': (
      'पवित्र चिह्न / चित्र बदलें',
      'पवित्र चिह्न / तस्बिर बदल्नुहोस्',
    ),
    'Seeker Name / Moniker': ('साधक नाम / सम्बोधन', 'साधक नाम / सम्बोधन'),
    'e.g. Anand, Priya, Shankara': (
      'उदा. आनन्द, प्रिया, शङ्कर',
      'उदा. आनन्द, प्रिया, शङ्कर',
    ),
    'Please enter a name.': ('कृपया नाम दर्ज करें।', 'कृपया नाम लेख्नुहोस्।'),
    'Spiritual Focus / Tradition Title': (
      'आध्यात्मिक अभिरुचि / परम्परा उपाधि',
      'आध्यात्मिक अभिरुचि / परम्परा उपाधि',
    ),
    'Contemplative Aspiration / Intent (Sankalpa)': (
      'मनन की आकांक्षा / सङ्कल्प',
      'मननको आकाङ्क्षा / सङ्कल्प',
    ),
    'e.g. Contemplating the Upanishadic Mahavakyas and seeking inner freedom (Moksha)...':
        (
          'उदा. उपनिषदों के महावाक्यों और आन्तरिक मुक्ति (मोक्ष) पर मनन...',
          'उदा. उपनिषद्का महावाक्य र आन्तरिक मुक्ति (मोक्ष) मा मनन...',
        ),
    'Save Profile Changes': (
      'परिचय परिवर्तन सहेजें',
      'परिचय परिवर्तन सुरक्षित गर्नुहोस्',
    ),
    'Profile updated successfully.': (
      'परिचय सफलतापूर्वक अद्यतन हुआ।',
      'परिचय सफलतापूर्वक अद्यावधिक भयो।',
    ),
    'Last backed up': ('अन्तिम बैकअप', 'अन्तिम ब्याकअप'),
    'Just now': ('अभी', 'भर्खरै'),
    'Synchronization did not complete.': (
      'समन्वयन पूरा नहीं हुआ।',
      'समक्रमण पूरा भएन।',
    ),
    'Guest mode: stored locally.': (
      'अतिथि रूप: उपकरण पर सुरक्षित।',
      'अतिथि अवस्था: उपकरणमै सुरक्षित।',
    ),
    'Guest mode: data stays on this device.': (
      'अतिथि रूप: दत्तांश इसी उपकरण पर रहता है।',
      'अतिथि अवस्था: तथ्याङ्क यस उपकरणमै रहन्छ।',
    ),
    'Synchronizing…': ('समन्वयन हो रहा है…', 'समक्रमण हुँदै छ…'),
    'Cloud sync failed. Your local data is retained; try again when connected.':
        (
          'क्लाउड समन्वयन विफल हुआ। स्थानीय दत्तांश सुरक्षित है; कनेक्शन मिलने पर फिर प्रयास करें।',
          'क्लाउड समक्रमण असफल भयो। स्थानीय तथ्याङ्क सुरक्षित छ; जडान भएपछि फेरि प्रयास गर्नुहोस्।',
        ),
    'Choose scripture': ('ग्रन्थ चुनें', 'ग्रन्थ छान्नुहोस्'),
    'Word-by-word study is not supplied for this verse.': (
      'इस श्लोक के लिए पदच्छेद उपलब्ध नहीं है।',
      'यस श्लोकका लागि पदच्छेद उपलब्ध छैन।',
    ),
    'Transliteration is not supplied for this verse.': (
      'इस श्लोक का लिप्यन्तरण उपलब्ध नहीं है।',
      'यस श्लोकको लिप्यन्तरण उपलब्ध छैन।',
    ),
    'Anvaya is not supplied for this verse.': (
      'इस श्लोक का अन्वय उपलब्ध नहीं है।',
      'यस श्लोकको अन्वय उपलब्ध छैन।',
    ),
    'ACCOUNT & CLOUD BACKUP': (
      'खाता एवं क्लाउड बैकअप',
      'खाता र क्लाउड ब्याकअप',
    ),
    'Prioritizes Gemini AI reciting when an API key is configured, with automatic offline device speech fallback.':
        (
          'API कुंजी होने पर Gemini AI पाठ को प्राथमिकता मिलती है; अनुपलब्ध होने पर उपकरण की ऑफ़लाइन वाणी स्वतः उपयोग होती है।',
          'API कुञ्जी हुँदा Gemini AI पाठलाई प्राथमिकता दिइन्छ; उपलब्ध नभए उपकरणको अफलाइन वाणी स्वतः प्रयोग हुन्छ।',
        ),
    'Keep saved verses and AI configuration.': (
      'सङ्गृहीत श्लोक और AI विन्यास सुरक्षित रखें।',
      'सङ्गृहीत श्लोक र AI विन्यास सुरक्षित राख्नुहोस्।',
    ),
    'Return to the introduction and intention selection.': (
      'परिचय और सङ्कल्प चयन पर लौटें।',
      'परिचय र सङ्कल्प छनोटमा फर्कनुहोस्।',
    ),
    'Preferences updated': (
      'प्राथमिकताएँ अद्यतन हुईं',
      'प्राथमिकताहरू अद्यावधिक भए',
    ),
    'ĀtmaDīpa Aum and diya logo': (
      'आत्मदीप ॐ एवं दीपक चिह्न',
      'आत्मदीप ॐ र दियो चिह्न',
    ),
    'That is whole; this is whole. From the whole, the whole proceeds. Taking the whole from the whole, the whole alone remains.':
        (
          'वह पूर्ण है; यह पूर्ण है। पूर्ण से पूर्ण प्रकट होता है। पूर्ण से पूर्ण निकालने पर भी पूर्ण ही शेष रहता है।',
          'त्यो पूर्ण छ; यो पूर्ण छ। पूर्णबाट पूर्ण प्रकट हुन्छ। पूर्णबाट पूर्ण निकाल्दा पनि पूर्ण नै बाँकी रहन्छ।',
        ),
    'Copy Word & Meaning': (
      'शब्द एवं अर्थ की प्रतिलिपि',
      'शब्द र अर्थ प्रतिलिपि',
    ),
    'सरलार्थः · Literal Meaning': ('सरलार्थः', 'सरलार्थः'),
    'वेदान्त-तात्पर्यम् · Vedantic Purport': (
      'वेदान्त-तात्पर्यम्',
      'वेदान्त-तात्पर्यम्',
    ),
    'संस्कृत-व्युत्पत्तिः · Root & Morphology': (
      'संस्कृत-व्युत्पत्तिः',
      'संस्कृत-व्युत्पत्तिः',
    ),
    'दृष्टान्तः · Classical Analogy': ('दृष्टान्तः', 'दृष्टान्तः'),
    'दृष्टान्त · Classical Analogy': ('दृष्टान्तः', 'दृष्टान्तः'),
    'प्रमाण-श्लोकाः · Canonical Scripture Verses': (
      'प्रमाण-श्लोकाः',
      'प्रमाण-श्लोकाः',
    ),
    'Bookmark removed': ('सङ्ग्रह से हटाया गया', 'सङ्ग्रहबाट हटाइयो'),
    'Read in Context': ('सन्दर्भ सहित पढ़ें', 'सन्दर्भसहित पढ्नुहोस्'),
    'Search · अन्वेषणम्': ('अन्वेषणम्', 'अन्वेषणम्'),
    'Philosophical Depth': ('दार्शनिक गहराई', 'दार्शनिक गहिराइ'),
    'Practical Living Insight': (
      'व्यावहारिक जीवन-दृष्टि',
      'व्यावहारिक जीवन-दृष्टि',
    ),
    'Vedanta uses classical analogies—rope and snake, clay and pot, waves and ocean—to make profound ideas approachable.':
        (
          'वेदान्त गहन विचारों को सहज बनाने के लिए रस्सी-सर्प, मिट्टी-घट और तरंग-सागर जैसे शास्त्रीय दृष्टान्तों का उपयोग करता है।',
          'वेदान्तले गहन विचार सहज बनाउन डोरी-सर्प, माटो-घडा र छाल-सागरजस्ता शास्त्रीय दृष्टान्त प्रयोग गर्छ।',
        ),
    'Customize verse layout': (
      'श्लोक-विन्यास बदलें',
      'श्लोक-विन्यास बदल्नुहोस्',
    ),
    'Drag sections to reorder. The original verse stays first and always visible.':
        (
          'अंशों का क्रम बदलने के लिए खींचें। मूल श्लोक प्रथम और सदैव दृश्यमान रहेगा।',
          'अंशहरूको क्रम बदल्न तान्नुहोस्। मूल श्लोक पहिलो र सधैँ देखिनेछ।',
        ),
    'Audio controls preview. Playback will be connected in the next phase.': (
      'श्रव्य नियन्त्रण का पूर्वावलोकन। पाठ-श्रवण अगले चरण में जोड़ा जाएगा।',
      'श्रव्य नियन्त्रणको पूर्वावलोकन। पाठ-श्रवण अर्को चरणमा जोडिनेछ।',
    ),
    'ĀtmaDīpa logo': ('आत्मदीप चिह्न', 'आत्मदीप चिह्न'),
    'Choose Profile Picture': ('परिचय चित्र चुनें', 'परिचय तस्बिर छान्नुहोस्'),
    'Select a sacred seeker emblem or choose a personal photo.': (
      'साधक का पवित्र चिह्न या निजी चित्र चुनें।',
      'साधकको पवित्र चिह्न वा निजी तस्बिर छान्नुहोस्।',
    ),
    'SACRED EMBLEMS': ('पवित्र चिह्न', 'पवित्र चिह्न'),
    'DEVICE PHOTO': ('उपकरण का चित्र', 'उपकरणको तस्बिर'),
    'Choose from Gallery': (
      'चित्र-संग्रह से चुनें',
      'तस्बिर-सङ्ग्रहबाट छान्नुहोस्',
    ),
    'Pick an image from your photos': (
      'अपने चित्रों में से चुनें',
      'आफ्ना तस्बिरबाट छान्नुहोस्',
    ),
    'Take Photo with Camera': (
      'कैमरे से चित्र लें',
      'क्यामेराबाट तस्बिर लिनुहोस्',
    ),
    'Capture a new profile picture': (
      'नया परिचय चित्र लें',
      'नयाँ परिचय तस्बिर लिनुहोस्',
    ),
    'Mumukshu': ('मुमुक्षु', 'मुमुक्षु'),
    'Advaita Sadhaka': ('अद्वैत साधक', 'अद्वैत साधक'),
    'Jnana Yoga Seeker': ('ज्ञानयोग साधक', 'ज्ञानयोग साधक'),
    'Upanishad Student': ('उपनिषद् विद्यार्थी', 'उपनिषद् विद्यार्थी'),
    'Vedanta Inquirer': ('वेदान्त जिज्ञासु', 'वेदान्त जिज्ञासु'),
    'Bhakti Sadhaka': ('भक्ति साधक', 'भक्ति साधक'),
    'Mumukshu (Seeker of Truth)': (
      'मुमुक्षु (सत्य का जिज्ञासु)',
      'मुमुक्षु (सत्यको जिज्ञासु)',
    ),
    'Change profile picture': ('परिचय चित्र बदलें', 'परिचय तस्बिर बदल्नुहोस्'),
    'Vedanta Teacher · Spiritual Guide': (
      'वेदान्त शिक्षक · आध्यात्मिक मार्गदर्शक',
      'वेदान्त शिक्षक · आध्यात्मिक मार्गदर्शक',
    ),
    'The threefold canon of Vedanta: Śruti, Smṛti and Nyāya.': (
      'वेदान्त की त्रिविध परम्परा: श्रुति, स्मृति और न्याय।',
      'वेदान्तको त्रिविध परम्परा: श्रुति, स्मृति र न्याय।',
    ),
    'Foundational manuals for understanding the core ideas of Vedanta.': (
      'वेदान्त के मूल सिद्धान्त समझने के आधारभूत ग्रन्थ।',
      'वेदान्तका मूल सिद्धान्त बुझ्ने आधारभूत ग्रन्थ।',
    ),
    'No scriptures found': ('कोई ग्रन्थ नहीं मिला', 'कुनै ग्रन्थ भेटिएन'),
    'Try another title.': ('दूसरा नाम खोजें।', 'अर्को नाम खोज्नुहोस्।'),
    'Scripture overview': ('ग्रन्थ परिचय', 'ग्रन्थ परिचय'),
    'Try another word or category.': (
      'दूसरा शब्द या वर्ग खोजें।',
      'अर्को शब्द वा वर्ग खोज्नुहोस्।',
    ),
    'Word not found': ('शब्द नहीं मिला', 'शब्द भेटिएन'),
    'This term could not be located in the vocabulary.': (
      'यह पद शब्दावली में नहीं मिला।',
      'यो पद शब्दावलीमा भेटिएन।',
    ),
    'शान्तिः · No Bookmarked Verses': (
      'शान्तिः · कोई श्लोक सङ्गृहीत नहीं',
      'शान्तिः · कुनै श्लोक सङ्गृहीत छैन',
    ),
    'Save a passage while reading to return to it for daily contemplation.': (
      'दैनिक मनन के लिए पठन के समय किसी श्लोक को सङ्गृहीत करें।',
      'दैनिक मननका लागि पढ्दा कुनै श्लोक सङ्गृहीत गर्नुहोस्।',
    ),
    'Undo': ('पूर्ववत् करें', 'पूर्ववत् गर्नुहोस्'),
    'No saved matches': ('सङ्ग्रह में मेल नहीं मिला', 'सङ्ग्रहमा मेल भेटिएन'),
    'Try another filter.': (
      'दूसरा फ़िल्टर आज़माएँ।',
      'अर्को फिल्टर प्रयास गर्नुहोस्।',
    ),
    'Search scriptures & verses': (
      'ग्रन्थ एवं श्लोक खोजें',
      'ग्रन्थ र श्लोक खोज्नुहोस्',
    ),
    'Choose a scripture, chapter, keyword or verse number, then tap Search.': (
      'ग्रन्थ, अध्याय, मुख्य शब्द या श्लोक क्रमाङ्क चुनें, फिर अन्वेषण दबाएँ।',
      'ग्रन्थ, अध्याय, मुख्य शब्द वा श्लोक सङ्ख्या छान्नुहोस्, अनि अन्वेषण थिच्नुहोस्।',
    ),
    'Try adjusting your scripture, chapter or search term.': (
      'ग्रन्थ, अध्याय या खोज-पद बदलकर देखें।',
      'ग्रन्थ, अध्याय वा खोज-पद बदल्नुहोस्।',
    ),
    'Tattva': ('तत्त्व', 'तत्त्व'),
    'Pramana': ('प्रमाण', 'प्रमाण'),
    'Sadhana': ('साधना', 'साधना'),
    'Consciousness': ('चैतन्य', 'चैतन्य'),
    'Moksha': ('मोक्ष', 'मोक्ष'),
    'Cosmology': ('सृष्टि-विचार', 'सृष्टि-विचार'),
    'Brahman': ('ब्रह्म', 'ब्रह्म'),
    'Atman': ('आत्मन्', 'आत्मन्'),
    'Maya': ('माया', 'माया'),
    'Tat Tvam Asi': ('तत्त्वमसि', 'तत्त्वमसि'),
    'Karma': ('कर्म', 'कर्म'),
    'Viveka': ('विवेक', 'विवेक'),
    'Device Voice': ('उपकरण वाणी', 'उपकरण वाणी'),
    'Device TTS': ('उपकरण TTS', 'उपकरण TTS'),
    'Offline recitation using an installed device voice.': (
      'उपकरण में उपलब्ध वाणी से ऑफ़लाइन पाठ।',
      'उपकरणमा उपलब्ध वाणीबाट अफलाइन पाठ।',
    ),
    'Gemini AI Voice': ('Gemini AI वाणी', 'Gemini AI वाणी'),
    'AI powered TTS': ('AI आधारित TTS', 'AI आधारित TTS'),
    'Vagdhenu TTS': ('वाग्धेनु TTS', 'वाग्धेनु TTS'),
    'Meter-aware Sanskrit chant synthesis (Vāgdhenu).': (
      'छन्द-युक्त संस्कृत पाठ संश्लेषण (वाग्धेनु)।',
      'छन्द-युक्त संस्कृत पाठ संश्लेषण (वाग्धेनु)।',
    ),
    'Local meter-aware Sanskrit chant server (Vāgdhenu).': (
      'स्थानीय छन्द-युक्त संस्कृत पाठ सर्वर (वाग्धेनु)।',
      'स्थानीय छन्द-युक्त संस्कृत पाठ सर्भर (वाग्धेनु)।',
    ),
    'Vāgdhenu Voice': ('वाग्धेनु स्वर', 'वाग्धेनु स्वर'),
    'Vāgdhenu TTS Network Hosts': (
      'वाग्धेनु TTS नेटवर्क होस्ट',
      'वाग्धेनु TTS नेटवर्क होस्टहरू',
    ),
    'Scan Network': ('नेटवर्क स्क्यान', 'नेटवर्क स्क्यान'),
    'Scanning...': ('स्क्यान जारी...', 'स्क्यान हुँदै...'),
    'Custom Host URL': ('कस्टम होस्ट URL', 'कस्टम होस्ट URL'),
    'Local Vāgdhenu Server URL': (
      'स्थानीय वाग्धेनु सर्वर URL',
      'स्थानीय वाग्धेनु सर्भर URL',
    ),
    'TTS Settings': ('TTS सेटिङ्स', 'TTS सेटिङहरू'),
    'Chant Setting': ('पाठ सेटिंग्स', 'पाठ सेटिङहरू'),
    'Tanpura Background': ('तानपुरा पृष्ठभूमि', 'तानपुरा पृष्ठभूमि'),
    'Play tanpura drone during AI chanting.': (
      'AI पाठ के दौरान तानपुरा ध्वनि चलाएँ।',
      'AI पाठको समयमा तानपुरा ध्वनि बजाउनुहोस्।',
    ),
    'No internet connection. Please connect to the internet or switch TTS in settings.':
        (
          'इंटरनेट कनेक्शन नहीं है। कृपया इंटरनेट से जुड़ें या सेटिंग्स में TTS बदलें।',
          'इन्टरनेट जडान छैन। कृपया इन्टरनेटमा जडान गर्नुहोस् वा सेटिङमा TTS बदल्नुहोस्।',
        ),
    'Vagdhenu TTS is not available. Please make sure the Vagdhenu server is running.':
        (
          'वाग्धेनु TTS उपलब्ध नहीं है। कृपया सुनिश्चित करें कि वाग्धेनु सर्वर चल रहा है।',
          'वाग्धेनु TTS उपलब्ध छैन। कृपया वाग्धेनु सर्भर चलिरहेको छ भनी सुनिश्चित गर्नुहोस्।',
        ),
    'Vagdhenu TTS is not available right now. Please try again in a moment.': (
      'वाग्धेनु TTS अभी उपलब्ध नहीं है। कृपया थोड़ी देर बाद पुनः प्रयास करें।',
      'वाग्धेनु TTS अहिले उपलब्ध छैन। कृपया एकछिनपछि फेरि प्रयास गर्नुहोस्।',
    ),
    'Device TTS is not available on this device. Please install a Sanskrit or Hindi voice in device settings.':
        (
          'इस उपकरण पर Device TTS उपलब्ध नहीं है। कृपया उपकरण सेटिंग्स में संस्कृत या हिंदी वाणी इंस्टॉल करें।',
          'यस उपकरणमा Device TTS उपलब्ध छैन। कृपया उपकरण सेटिङमा संस्कृत वा हिन्दी आवाज स्थापना गर्नुहोस्।',
        ),
    'Test': ('जाँचें', 'जाँच्नुहोस्'),
    'Checking': ('जाँच जारी...', 'जाँचिँदै...'),
    'Generated recitation with a selected voice.': (
      'चुनी हुई वाणी से निर्मित पाठ।',
      'छानिएको वाणीबाट तयार गरिएको पाठ।',
    ),
    'Processing...': ('प्रक्रिया जारी है...', 'प्रक्रिया जारी छ...'),
    'Slow': ('धीमी', 'ढिलो'),
    'Balanced': ('सन्तुलित', 'सन्तुलित'),
    'Quick': ('तीव्र', 'छिटो'),
    'वैदिक · Ancient Classical Inscription Serif': (
      'वैदिक · प्राचीन शास्त्रीय अभिलेख शैली',
      'वैदिक · प्राचीन शास्त्रीय अभिलेख शैली',
    ),
    'राजसी · Regal Temple Calligraphy': (
      'राजसी · मन्दिर सुलेख शैली',
      'राजसी · मन्दिर सुलेख शैली',
    ),
    'शास्त्रीय · Scholarly Vedanta Publishing': (
      'शास्त्रीय · वेदान्त ग्रन्थ प्रकाशन शैली',
      'शास्त्रीय · वेदान्त ग्रन्थ प्रकाशन शैली',
    ),
    'प्राचीन · Hand-carved Woodblock Manuscript': (
      'प्राचीन · काष्ठ-मुद्रित पाण्डुलिपि शैली',
      'प्राचीन · काष्ठ-मुद्रित पाण्डुलिपि शैली',
    ),
    'स्वर · Vedic Accents & Chanting Ligatures': (
      'स्वर · वैदिक उच्चारण एवं पाठ-चिह्न',
      'स्वर · वैदिक उच्चारण र पाठ-चिह्न',
    ),
    'कमल · Classical Reed-pen Nib': (
      'कमल · पारम्परिक लेखनी शैली',
      'कमल · पारम्परिक लेखनी शैली',
    ),
    'पुराण · Monumental Epic Chiselled Serif': (
      'पुराण · महाकाव्य अभिलेख शैली',
      'पुराण · महाकाव्य अभिलेख शैली',
    ),
    'सरल · Modern High-Clarity Sans': (
      'सरल · आधुनिक सुस्पष्ट शैली',
      'सरल · आधुनिक सुस्पष्ट शैली',
    ),
    'Word Order & Translation': ('अन्वय एवं अनुवाद', 'अन्वय र अनुवाद'),
    'Word-by-Word Breakdown': ('पदच्छेद एवं अर्थ', 'पदच्छेद र अर्थ'),
    'Commentary & Vedantic Purport': (
      'भाष्य एवं वेदान्त तात्पर्य',
      'भाष्य र वेदान्त तात्पर्य',
    ),
    'Source text': ('मूल पाठ', 'मूल पाठ'),
    'IAST': ('IAST', 'IAST'),
    'Translation': ('अनुवाद', 'अनुवाद'),
    'Prose order': ('अन्वय क्रम', 'अन्वय क्रम'),
    'Word study': ('पद-अध्ययन', 'पद-अध्ययन'),
    'Explanation': ('व्याख्या', 'व्याख्या'),
    'Reflection': ('मनन', 'मनन'),
    'Bhagavad Gita': ('भगवद्गीता', 'भगवद्गीता'),
    'Brahma Sutras': ('ब्रह्मसूत्राणि', 'ब्रह्मसूत्राणि'),
    'Prakarana Granthas': ('प्रकरणग्रन्थाः', 'प्रकरणग्रन्थाः'),
    'Prakaraṇa Granthas': ('प्रकरणग्रन्थाः', 'प्रकरणग्रन्थाः'),
    'Prasthāna Trayī': ('प्रस्थानत्रयी', 'प्रस्थानत्रयी'),
    'Sacred Heritage': ('सनातन वाङ्मयम्', 'सनातन वाङ्मय'),
    'Upanishads': ('उपनिषदः', 'उपनिषदः'),
    'Bhagavad Gītā': ('भगवद्गीता', 'भगवद्गीता'),
    'Brahmasūtra': ('ब्रह्मसूत्रम्', 'ब्रह्मसूत्रम्'),
    'Śruti Prasthāna': ('श्रुति प्रस्थान', 'श्रुति प्रस्थान'),
    'Smṛti Prasthāna': ('स्मृति प्रस्थान', 'स्मृति प्रस्थान'),
    'Nyāya Prasthāna': ('न्याय प्रस्थान', 'न्याय प्रस्थान'),
    'Foundational manuals': ('आधारभूत ग्रन्थ', 'आधारभूत ग्रन्थ'),
    'Revelations of the Self and pure consciousness.': (
      'आत्मा और शुद्ध चैतन्य का प्रकाशन।',
      'आत्मा र शुद्ध चैतन्यको प्रकाशन।',
    ),
    'Krishna and Arjuna’s dialogue on action, devotion and Self-knowledge.': (
      'कर्म, भक्ति और आत्मज्ञान पर कृष्ण-अर्जुन संवाद।',
      'कर्म, भक्ति र आत्मज्ञानबारे कृष्ण-अर्जुन संवाद।',
    ),
    'Badarayana’s systematic inquiry into the teachings of the Upanishads.': (
      'उपनिषदों की शिक्षा पर बादरायण का क्रमबद्ध विचार।',
      'उपनिषद्का शिक्षाबारे बादरायणको क्रमबद्ध विचार।',
    ),
    'Treatises introducing discrimination, inquiry and the foundations of Vedanta.':
        (
          'विवेक, जिज्ञासा और वेदान्त के आधार का परिचय देने वाले ग्रन्थ।',
          'विवेक, जिज्ञासा र वेदान्तको आधार परिचय गराउने ग्रन्थ।',
        ),
    'ACCOUNT & CLOUD SYNC': (
      'खाता एवं क्लाउड समन्वयन',
      'खाता र क्लाउड समक्रमण',
    ),
    'Signed-in Account': ('साइन-इन खाता', 'साइन-इन गरिएको खाता'),
    'Signed-in Account · Offline': (
      'साइन-इन खाता · ऑफ़लाइन',
      'साइन-इन गरिएको खाता · अफलाइन',
    ),
    'Guest Mode · Offline': ('अतिथि मोड · ऑफ़लाइन', 'अतिथि मोड · अफलाइन'),
    'Not connected to cloud': (
      'क्लाउड से कनेक्ट नहीं है',
      'क्लाउडसँग जडान भएको छैन',
    ),
    'Checking internet connection…': (
      'इंटरनेट कनेक्शन जाँचा जा रहा है…',
      'इन्टरनेट जडान जाँचिँदैछ…',
    ),
    'No internet connection · Saved locally': (
      'इंटरनेट नहीं · उपकरण में सुरक्षित',
      'इन्टरनेट जडान छैन · उपकरणमा सुरक्षित',
    ),
    'Internet connected · Sign in to sync': (
      'इंटरनेट सक्रिय · समन्वयन हेतु साइन इन करें',
      'इन्टरनेट जोडिएको छ · समक्रमण गर्न साइन इन गर्नुहोस्',
    ),
    'Internet connected · Syncing…': (
      'इंटरनेट सक्रिय · समन्वयन हो रहा है…',
      'इन्टरनेट जोडिएको छ · समक्रमण हुँदैछ…',
    ),
    'Internet connected · Cloud sync retry needed': (
      'इंटरनेट सक्रिय · क्लाउड पुनः समन्वयन आवश्यक',
      'इन्टरनेट जोडिएको छ · क्लाउड पुनः समक्रमण आवश्यक',
    ),
    'Internet connected · Cloud synced': (
      'इंटरनेट सक्रिय · क्लाउड समन्वित',
      'इन्टरनेट जोडिएको छ · क्लाउड समक्रमित',
    ),
    'Check connection & sync': (
      'कनेक्शन जाँचें व समन्वयन करें',
      'जडान जाँच्नुहोस् र समक्रमण गर्नुहोस्',
    ),
    'Retry cloud sync': (
      'क्लाउड पुनः समन्वयन करें',
      'क्लाउड पुनः समक्रमण गर्नुहोस्',
    ),
    'No internet connection detected.': (
      'इंटरनेट कनेक्शन उपलब्ध नहीं है।',
      'इन्टरनेट जडान फेला परेन।',
    ),
    'Internet connected & cloud synced.': (
      'इंटरनेट जुड़ा है और क्लाउड समन्वित हो गया।',
      'इन्टरनेट जडान भयो र क्लाउड समक्रमित भयो।',
    ),
    'Internet connected, but cloud sync could not complete.': (
      'इंटरनेट जुड़ा है, पर क्लाउड समन्वयन पूरा नहीं हो सका।',
      'इन्टरनेट जोडिएको छ, तर क्लाउड समक्रमण पूरा हुन सकेन।',
    ),
    'Internet connection is active.': (
      'इंटरनेट कनेक्शन सक्रिय है।',
      'इन्टरनेट जडान सक्रिय छ।',
    ),
    'Guest / Offline Only': ('अतिथि / केवल ऑफ़लाइन', 'अतिथि / अफलाइन मात्र'),
    'Guest Seeker': ('अतिथि साधक', 'अतिथि साधक'),
    'Sign In to Sync Data across devices': (
      'सभी उपकरणों में समन्वयन हेतु साइन इन करें',
      'सबै उपकरणमा समक्रमण गर्न साइन इन गर्नुहोस्',
    ),
    'Cloud backup active': ('क्लाउड बैकअप सक्रिय', 'क्लाउड ब्याकअप सक्रिय'),
    'Cloud Synced': ('क्लाउड समन्वित', 'क्लाउड समक्रमित'),
    'Offline Mode Active': ('ऑफ़लाइन मोड सक्रिय', 'अफलाइन मोड सक्रिय'),
    'Saved Locally': ('स्थानीय रूप से सुरक्षित', 'स्थानीय रूपमा सुरक्षित'),
    'Age / आयुः': ('आयु (Age)', 'उमेर (Age)'),
    'Seeker Spiritual Profile': (
      'साधक आध्यात्मिक परिचय',
      'साधक आध्यात्मिक परिचय',
    ),
    'Google Linked': ('Google संयुक्त', 'Google जोडिएको'),
    'Saved on device (Offline)': (
      'उपकरण में सुरक्षित (ऑफ़लाइन)',
      'उपकरणमा सुरक्षित (अफलाइन)',
    ),
    'Check internet connection': ('इण्टरनेट जाँचें', 'इन्टरनेट जाँच गर्नुहोस्'),
    'Profile picture updated and saved offline.': (
      'प्रोफ़ाइल चित्र अद्यतन एवं ऑफ़लाइन सुरक्षित हुआ।',
      'प्रोफाइल तस्बिर अद्यावधिक र अफलाइन सुरक्षित भयो।',
    ),
    'Offline · Saved on device': (
      'ऑफ़लाइन · उपकरण में सुरक्षित',
      'अफलाइन · उपकरणमा सुरक्षित',
    ),
    'Offline · Local mode': ('ऑफ़लाइन · स्थानीय मोड', 'अफलाइन · स्थानीय मोड'),
    'Syncing...': ('समन्वयन हो रहा है...', 'समक्रमण हुँदैछ...'),
    'Sync with Cloud Now': ('क्लाउड समन्वयन करें', 'क्लाउड समक्रमण गर्नुहोस्'),
    'Offline Scriptures': ('ऑफ़लाइन शास्त्र-ग्रन्थ', 'अफलाइन शास्त्र-ग्रन्थ'),
    'Manage editions & local storage': (
      'संस्करण एवं स्थानीय संग्रहण प्रबन्धन',
      'संस्करण र स्थानीय भण्डारण व्यवस्थापन',
    ),
    'Dipa Hub': ('दीप मन्दिर', 'दीप मन्दिर'),
    'Dipa Hub (दीप मन्दिर)': ('दीप मन्दिर', 'दीप मन्दिर'),
    'Daily practice & offerings': (
      'नित्य साधना एवं दीप अर्पण',
      'नित्य साधना र दीप अर्पण',
    ),
    'Meaning & commentary language': (
      'श्लोक अर्थ एवं भाष्य की भाषा',
      'श्लोक अर्थ र व्याख्याको भाषा',
    ),
    'Reorder and toggle sections': (
      'अंशों का क्रम और दृश्यता बदलें',
      'अंशहरूको क्रम र दृश्यता मिलाउनुहोस्',
    ),
    'Prevent display sleep while reading': (
      'पठन के समय स्क्रीन को बन्द होने से रोकें',
      'पढ्दा स्क्रिन निभ्नबाट रोक्नुहोस्',
    ),
    'Romanized Sanskrit text': (
      'रोमन लिपि में संस्कृत पाठ',
      'रोमन लिपिमा संस्कृत पाठ',
    ),
    'APPEARANCE & LANGUAGE': ('स्वरूप एवं भाषा', 'स्वरूप र भाषा'),
    'Light, Dark, or System mode': (
      'उज्ज्वल, रात्रि या उपकरण मोड',
      'उज्ज्वल, रात्रि वा उपकरण मोड',
    ),
    'Interface display language': ('ऐप के पटल की भाषा', 'एपको इन्टरफेस भाषा'),
    'Speech synthesis engine': (
      'ध्वनि संश्लेषण माध्यम',
      'आवाज संश्लेषण माध्यम',
    ),
    'Offline device speech synthesizer': (
      'उपकरण की ऑफ़लाइन वाणी',
      'उपकरणको अफलाइन आवाज',
    ),
    'Natural neural generative voice': (
      'प्राकृतिक AI संस्कृत वाणी',
      'प्राकृतिक AI संस्कृत आवाज',
    ),
    'Scriptures in progress': (
      'अध्ययनरत शास्त्र-ग्रन्थ',
      'अध्ययनरत शास्त्र-ग्रन्थ',
    ),
    'Private to your account; not shared': (
      'आपके खाते तक सीमित; पूर्णतः निजी',
      'तपाईंको खातामा मात्र सीमित; पूर्णतः निजी',
    ),
    'Keep saved verses and AI configuration': (
      'सङ्गृहीत श्लोक और AI विन्यास सुरक्षित रखें',
      'सङ्गृहीत श्लोक र AI विन्यास सुरक्षित राख्नुहोस्',
    ),
    'Restart introductory inquiry': (
      'प्रारम्भिक परिचय यात्रा पुनः आरम्भ करें',
      'प्रारम्भिक परिचय यात्रा फेरि सुरु गर्नुहोस्',
    ),
    'ABOUT & HERITAGE': ('परिचय, गोपनीयता एवं नीति', 'परिचय, गोपनीयता र नीति'),
    'AtmaDeepa · आत्मदीपः': ('आत्मदीपः · AtmaDeepa', 'आत्मदीपः · AtmaDeepa'),
    'A Contemplative Advaita Companion': (
      'अद्वैत वेदान्त स्वाध्याय एवं मनन सहचर',
      'अद्वैत वेदान्त स्वाध्याय र मनन सहचर',
    ),
    'About AtmaDeepa': ('आत्मदीप परिचय', 'आत्मदीपको बारेमा'),
    'Mission, scripture lineage & version 1.0.0': (
      'उद्देश्य, शास्त्र-परम्परा एवं संस्करण १.०.०',
      'उद्देश्य, शास्त्र-परम्परा र संस्करण १.०.०',
    ),
    'Privacy Policy': ('गोपनीयता नीति', 'गोपनीयता नीति'),
    'Data protection, cloud backup & AI privacy': (
      'दत्तांश सुरक्षा, क्लाउड बैकअप एवं AI गोपनीयता',
      'तथ्याङ्क सुरक्षा, क्लाउड ब्याकअप र AI गोपनीयता',
    ),
    'Terms of Use & Disclaimer': (
      'उपयोग की शर्तें एवं अस्वीकरण',
      'सेवाका सर्तहरू र अस्वीकरण',
    ),
    'Guidelines for contemplative study & AI Acharya': (
      'स्वाध्याय एवं AI आचार्य उपयोग मार्गदर्शिका',
      'स्वाध्याय र AI आचार्य प्रयोग मार्गदर्शिका',
    ),
    'Clear Local Study Data': (
      'स्थानीय अध्ययन दत्तांश मिटाएँ',
      'स्थानीय अध्ययन तथ्याङ्क मेटाउनुहोस्',
    ),
    'Reset local bookmarks & reading progress on this device': (
      'इस उपकरण से स्थानीय सङ्ग्रह और पठन-प्रगति हटाएँ',
      'यस उपकरणबाट स्थानीय सङ्ग्रह र पठन-प्रगति हटाउनुहोस्',
    ),
    'Profile picture updated successfully.': (
      'परिचय चित्र सफलतापूर्वक अद्यतन हुआ।',
      'परिचय तस्बिर सफलतापूर्वक अद्यावधिक भयो।',
    ),
    'Use Google Account Photo': (
      'Google खाते का चित्र उपयोग करें',
      'Google खाताको तस्बिर प्रयोग गर्नुहोस्',
    ),
    'Sync & save your Gmail profile picture offline': (
      'अपना Gmail परिचय चित्र ऑफ़लाइन सहेजें',
      'आफ्नो Gmail परिचय तस्बिर अफलाइन सुरक्षित गर्नुहोस्',
    ),
    'Restore default preferences?': (
      'डिफ़ॉल्ट प्राथमिकताएँ पुनःस्थापित करें?',
      'पूर्वनिर्धारित प्राथमिकताहरू पुनःस्थापित गर्ने?',
    ),
    'Reset theme, verse size, text layers, voice and screen-awake settings?': (
      'स्वरूप, श्लोक आकार, पाठ स्तर, वाणी और स्क्रीन-जाग्रत सेटिंग्स रीसेट करें?',
      'स्वरूप, श्लोक आकार, पाठ स्तर, वाणी र स्क्रिन-जागा सेटिङ्स रिसेट गर्ने?',
    ),
    'Proceed': ('आगे बढ़ें', 'अगाडि बढ्नुहोस्'),
    'Privacy & Data Pledge': (
      'गोपनीयता एवं दत्तांश प्रतिज्ञा',
      'गोपनीयता र तथ्याङ्क प्रतिबद्धता',
    ),
    'Your bookmarks, reading progress, and backed-up settings belong to your signed-in account. Other app users cannot read them.':
        (
          'आपके सङ्ग्रह, पठन-प्रगति और सुरक्षित विन्यास आपके साइन-इन खाते से जुड़े हैं। अन्य उपयोगकर्ता उन्हें नहीं देख सकते।',
          'तपाईंका सङ्ग्रह, पठन-प्रगति र सुरक्षित विन्यास तपाईंको साइन-इन खातासँग मात्र सम्बन्धित छन्। अन्य प्रयोगकर्ताले ती हेर्न सक्दैनन्।',
        ),
    'Dīpti Credits': ('दीप्ति अर्पण (Dīpti)', 'दीप्ति अर्पण (Dīpti)'),
    'Manual API Key': ('निजी API कुंजी', 'निजी API कुञ्जी'),
    'Ātma-Dīpti Balance': ('आत्म-दीप्ति शेष', 'आत्म-दीप्ति मौज्दात'),
    'Sacred lamps of inquiry offered in dialogue with Acharya. Initial welcome gift of 50 Dīpti granted.':
        (
          'आचार्य संवाद में अर्पित प्रज्ञा-दीप। स्वागत उपहार के रूप में ५० दीप्ति प्रदान किए गए हैं।',
          'आचार्य संवादमा अर्पित प्रज्ञा-दीप। स्वागत उपहारका रूपमा ५० दीप्ति प्रदान गरिएको छ।',
        ),
    'Open Dipa Hub (Rewards & Offerings)': (
      'दीप मन्दिर खोलें (साधना एवं अर्पण)',
      'दीप मन्दिर खोल्नुहोस् (साधना र अर्पण)',
    ),
    'Dīpti Allocation & Analysis': (
      'दीप्ति वितरण एवं विवरण',
      'दीप्ति वितरण र विवरण',
    ),
    'Cost per inquiry, chant & reflection': (
      'प्रत्येक प्रश्न, मन्त्र-पाठ एवं मनन हेतु दीप्ति',
      'प्रत्येक प्रश्न, मन्त्र-पाठ र मननका लागि दीप्ति',
    ),
    'Scriptures\nग्रन्था:': ('ग्रन्थाः', 'ग्रन्थाः'),
    'Scriptures': ('ग्रन्थाः', 'ग्रन्थाः'),
    'Search sacred texts': ('पवित्र ग्रन्थ खोजें', 'पवित्र ग्रन्थ खोज्नुहोस्'),
    'Continue Reading': ('पठन जारी रखें', 'पठन जारी राख्नुहोस्'),
    'Continue reading →': ('पठन जारी रखें →', 'पठन जारी राख्नुहोस् →'),
    'Pick up your contemplative study': (
      'अपना स्वाध्याय एवं मनन आगे बढ़ाएँ',
      'आफ्नो स्वाध्याय र मनन अघि बढाउनुहोस्',
    ),
    'My Books': ('मेरे ग्रन्थ', 'मेरा ग्रन्थहरू'),
    'Your personal canonical collection': (
      'आपका निजी शास्त्र संग्रह',
      'तपाईंको निजी शास्त्र संग्रह',
    ),
    'Bookmarks & Notes': ('सङ्ग्रह एवं टिप्पणियाँ', 'सङ्ग्रह र टिप्पणीहरू'),
    'Ask these texts': ('इन ग्रन्थों से पूछें', 'यी ग्रन्थहरूबाट सोध्नुहोस्'),
    'Śruti, Smṛti and Nyāya — The supreme threefold canon': (
      'श्रुति, स्मृति और न्याय — वेदान्त के तीन सर्वोच्च आधार स्तम्भ',
      'श्रुति, स्मृति र न्याय — वेदान्तका तीन सर्वोच्च आधार स्तम्भ',
    ),
    'Foundational manuals & treatises introducing Advaita Vedanta': (
      'अद्वैत वेदान्त के मूल सिद्धान्त समझाने वाले आधारभूत प्रकरण ग्रन्थ',
      'अद्वैत वेदान्तका मूल सिद्धान्त बुझाउने आधारभूत प्रकरण ग्रन्थहरू',
    ),
    'The revelations of Supreme Non-Dual Knowledge (Śruti)': (
      'परम अद्वैत ब्रह्मज्ञान की श्रुति वाणी',
      'परम अद्वैत ब्रह्मज्ञानको श्रुति वाणी',
    ),
    'By theme': ('विषय अनुसार', 'विषय अनुसार'),
    'By Veda': ('वेद अनुसार', 'वेद अनुसार'),
    'Switch to Drawer View': (
      'सूची दृश्य में देखें',
      'सूची दृश्यमा हेर्नुहोस्',
    ),
    'Switch to Matrix View': (
      'ग्रिड दृश्य में देखें',
      'ग्रिड दृश्यमा हेर्नुहोस्',
    ),
    'Try another sacred title or Sanskrit term.': (
      'कोई अन्य ग्रन्थ नाम या संस्कृत शब्द खोजें।',
      'अर्को ग्रन्थको नाम वा संस्कृत शब्द खोज्नुहोस्।',
    ),
    'Major Upanishads · Śruti Prasthāna': (
      'प्रमुख उपनिषद् · श्रुति प्रस्थान',
      'प्रमुख उपनिषद् · श्रुति प्रस्थान',
    ),
    'Bhagavad Gītā · Smṛti Prasthāna': (
      'श्रीमद्भगवद्गीता · स्मृति प्रस्थान',
      'श्रीमद्भगवद्गीता · स्मृति प्रस्थान',
    ),
    '18 Chapters · 700 Slokas of Supreme Dialogue': (
      '१८ अध्याय · ७०० श्लोकों का दिव्य संवाद',
      '१८ अध्याय · ७०० श्लोकको दिव्य संवाद',
    ),
    'Brahma Sūtrāṇi · Nyāya Prasthāna': (
      'ब्रह्मसूत्राणि · न्याय प्रस्थान',
      'ब्रह्मसूत्राणि · न्याय प्रस्थान',
    ),
    '4 Adhyāyas · Systematic philosophical inquiry into Brahman': (
      '४ अध्याय · ब्रह्म का क्रमबद्ध दार्शनिक विचार',
      '४ अध्याय · ब्रह्मको क्रमबद्ध दार्शनिक विचार',
    ),
    'The principal Upanishads': ('प्रमुख उपनिषद्', 'प्रमुख उपनिषद्हरू'),
    'Ishavasya, Kena, Katha, Prashna, Mundaka +5 more': (
      'ईशावास्य, केन, कठ, प्रश्न, मुण्डक +५ अन्य',
      'ईशावास्य, केन, कठ, प्रश्न, मुण्डक +५ अन्य',
    ),
    'On the Self': ('आत्म-तत्त्व विषयक', 'आत्म-तत्त्व सम्बन्धी'),
    'Adhyatma, Akshi, Atma, Atmabodha, Ekakshara +9 more': (
      'अध्यात्म, अक्षि, आत्मा, आत्मबोध, एकाक्षर +९ अन्य',
      'अध्यात्म, अक्षि, आत्मा, आत्मबोध, एकाक्षर +९ अन्य',
    ),
    'On yoga and meditation': ('योग एवं ध्यान विषयक', 'योग र ध्यान सम्बन्धी'),
    'Advayataraka, Amritabindu, Dhyanabindu +6 more': (
      'अद्वयतारक, अमृतबिन्दु, ध्यानबिन्दु +६ अन्य',
      'अद्वयतारक, अमृतबिन्दु, ध्यानबिन्दु +६ अन्य',
    ),
    'On renunciation': ('संन्यास विषयक', 'संन्यास सम्बन्धी'),
    'Aruneya, Avadhuta, Jabali, Paramahamsa +6 more': (
      'आरुणेय, अवधूत, जाबालि, परमहंस +६ अन्य',
      'आरुणेय, अवधूत, जाबालि, परमहंस +६ अन्य',
    ),
    'On Shiva': ('शिव तत्त्व विषयक', 'शिव तत्त्व सम्बन्धी'),
    'Akshamalika, Atharvashiras, Kaivalya, Kalagni Rudra': (
      'अक्षमालिका, अथर्वशिरस्, कैवल्य, कालाग्निरुद्र',
      'अक्षमालिका, अथर्वशिरस्, कैवल्य, कालाग्निरुद्र',
    ),
    'On Vishnu': ('विष्णु तत्त्व विषयक', 'विष्णु तत्त्व सम्बन्धी'),
    'Kalisantharana, Narayana': ('कलिसन्तरण, नारायण', 'कलिसन्तरण, नारायण'),
    'On the Goddess': ('शक्ति तत्त्व विषयक', 'शक्ति तत्त्व सम्बन्धी'),
    'Bahvricha, Devi, Sita, Tripura': (
      'बह्वृच, देवी, सीता, त्रिपुरा',
      'बह्वृच, देवी, सीता, त्रिपुरा',
    ),
    'Rig Veda': ('ऋग्वेद', 'ऋग्वेद'),
    'Aitareya, Kaushitaki, Nadabindu, etc.': (
      'ऐतरेय, कौषीतकि, नादबिन्दु आदि',
      'ऐतरेय, कौषीतकि, नादबिन्दु आदि',
    ),
    'Shukla Yajurveda': ('शुक्ल यजुर्वेद', 'शुक्ल यजुर्वेद'),
    'Brihadaranyaka, Isha, Subala, etc.': (
      'बृहदारण्यक, ईश, सुबाल आदि',
      'बृहदारण्यक, ईश, सुबाल आदि',
    ),
    'Krishna Yajurveda': ('कृष्ण यजुर्वेद', 'कृष्ण यजुर्वेद'),
    'Katha, Taittiriya, Shvetashvatara, etc.': (
      'कठ, तैत्तिरीय, श्वेताश्वतर आदि',
      'कठ, तैत्तिरीय, श्वेताश्वतर आदि',
    ),
    'Sama Veda': ('सामवेद', 'सामवेद'),
    'Chandogya, Kena, etc.': ('छान्दोग्य, केन आदि', 'छान्दोग्य, केन आदि'),
    'Atharva Veda': ('अथर्ववेद', 'अथर्ववेद'),
    'Mundaka, Mandukya, Prashna, etc.': (
      'मुण्डक, माण्डूक्य, प्रश्न आदि',
      'मुण्डक, माण्डूक्य, प्रश्न आदि',
    ),
    'Profile & Settings': ('परिचय एवं सेटिंग्स', 'परिचय र सेटिङ्स'),
    'Read & Contemplate': ('पढ़ें और मनन करें', 'पढ्नुहोस् र मनन गर्नुहोस्'),
    'Inquire with Acharya': ('आचार्य से पूछें', 'आचार्यसँग सोध्नुहोस्'),
    'Listen to recitation': ('श्लोक पाठ सुनें', 'श्लोक पाठ सुन्नुहोस्'),
    'Stop recitation': ('पाठ रोकें', 'पाठ रोक्नुहोस्'),
    'Grounding wisdom for what is present in your mind': (
      'आपके मन की वर्तमान स्थिति के लिए वेदान्त का शांत मार्गदर्शन',
      'तपाईंको मनको वर्तमान अवस्थाका लागि वेदान्तको शान्त मार्गदर्शन',
    ),
    'Restless': ('अशांत मन', 'अशान्त मन'),
    'Heavy or Grieving': ('दुःख या भारीपन', 'दुःख वा भारीपन'),
    'In Doubt': ('संशय या उलझन', 'संशय वा द्विविधा'),
    'Seeking Peace': ('शांति की खोज', 'शान्तिको खोजी'),
    'Clear & Grateful': ('प्रसन्न एवं कृतज्ञ', 'प्रसन्न र कृतज्ञ'),
    'VEDANTIC REFLECTION': ('वेदान्त चिन्तन', 'वेदान्त चिन्तन'),
    'Grounding Scripture': ('आधार श्लोक', 'आधार श्लोक'),
    'Whenever the unsteady mind wanders, gently guide it back to the serene Witness.':
        (
          'जब भी यह चंचल मन बाहर भटके, इसे धीरे से शांत साक्षी आत्मा में वापस ले आएँ।',
          'जब-जब यो चञ्चल मन बाहिर भड्किन्छ, यसलाई बिस्तारै शान्त साक्षी आत्मामा फर्काउनुहोस्।',
        ),
    'You are not the turbulence of passing thoughts; you are the unmoving shore upon which they break.':
        (
          'आप आते-जाते विचारों की हलचल नहीं हैं; आप वह अचल तट हैं जिस पर वे लहरें आकर शांत हो जाती हैं।',
          'तपाईं आउने-जाने विचारहरूको हलचल होइन; तपाईं त्यो अचल किनार हुनुहुन्छ जसमा ती छालहरू शान्त हुन्छन्।',
        ),
    'The wise grieve neither for the living nor the dead. The Atman is ever unslain and free.':
        (
          'ज्ञानी जन न जीवित के लिए शोक करते हैं न मृत के लिए। आत्मा सदैव अमर और मुक्त है।',
          'ज्ञानीहरू न जीवितका लागि शोक गर्छन् न मृतका लागि। आत्मा सधैं अमर र मुक्त छ।',
        ),
    'Grief belongs to mortal forms and shifting conditions. The innermost conscious flame remains untouched.':
        (
          'शोक केवल नश्वर रूपों और बदलती परिस्थितियों का धर्म है। भीतर की चैतन्य ज्योति सदैव अछूती रहती है।',
          'शोक केवल नश्वर रूप र बदलिँदो परिस्थितिको धर्म हो। भित्रको चैतन्य ज्योति सधैं अस्पर्शित रहन्छ।',
        ),
    'Knowledge dispels doubt as daylight dissolves the phantom snake seen on the rope.':
        (
          'जैसे प्रकाश आते ही रस्सी में दिखने वाला झूठा साँप मिट जाता है, वैसे ही आत्मज्ञान संशय को मिटा देता है।',
          'जसरी उज्यालो आउनासाथ डोरीमा देखिएको भ्रमको सर्प हराउँछ, त्यसरी नै आत्मज्ञानले संशय मेटाइदिन्छ।',
        ),
    'Do not identify with the doubting thought. Inquire: "Who is aware of this doubt?"':
        (
          'संशय करने वाले विचार से तादात्म्य न करें। पूछें: "इस संशय को जानने वाला साक्षी कौन है?"',
          'संशय गर्ने विचारसँग आफूलाई नजोड्नुहोस्। सोध्नुहोस्: "यो संशयलाई जान्ने साक्षी को हो?"',
        ),
    'Peace is not a distant object to achieve; it is your essential, unconditioned nature.':
        (
          'शांति कोई बाहर से पाने की वस्तु नहीं है; यह आपका अपना सहज, शुद्ध स्वरूप है।',
          'शान्ति बाहिरबाट प्राप्त गर्ने वस्तु होइन; यो तपाईंको आफ्नै सहज र शुद्ध स्वरूप हो।',
        ),
    'Rest in the silent stillness behind your senses. The world dissolves into peace (शान्तं शिवमद्वैतम्).':
        (
          'इन्द्रियों के पीछे स्थित मौन शांति में विश्राम करें। वहाँ सारा प्रपंच शिव और अद्वैत शांति में विलीन हो जाता है।',
          'इन्द्रियहरू पछाडि रहेको मौन शान्तिमा विश्राम गर्नुहोस्। त्यहाँ सारा प्रपञ्च शिव र अद्वैत शान्तिमा विलीन हुन्छ।',
        ),
    'All that moves in this cosmic dance is permeated by the One. Rejoice in freedom.':
        (
          'इस जगत् में जो कुछ भी गतिमान है, वह सब एक ही परमात्मा से व्याप्त है। इस मुक्ति में आनंदित रहें।',
          'यस जगत्मा जति पनि गतिशील छन्, ती सबै एकै परमात्माद्वारा व्याप्त छन्। यस मुक्तिमा आनन्दित रहनुहोस्।',
        ),
    'When the heart is pure and still, every perception reveals the radiant presence of the Self.':
        (
          'जब अंतःकरण शुद्ध और शांत होता है, तब प्रत्येक अनुभव में आत्मा का ही प्रकाश झलकता है।',
          'जब अन्तःकरण शुद्ध र शान्त हुन्छ, तब प्रत्येक अनुभवमा आत्माकै प्रकाश झल्किन्छ।',
        ),
    'Authentic foundational scriptures of Vedanta': (
      'वेदान्त के प्रामाणिक एवं मूल आधार ग्रन्थ',
      'वेदान्तका प्रामाणिक र मूल आधार ग्रन्थहरू',
    ),
    'View all': ('सभी देखें', 'सबै हेर्नुहोस्'),
    'Classical metaphors that unveil the non-dual Self': (
      'अद्वैत आत्मा को सरल भाषा में समझाने वाले पारम्परिक दृष्टान्त',
      'अद्वैत आत्मालाई सरल भाषामा बुझाउने पारम्परिक दृष्टान्तहरू',
    ),
    'CLASSICAL METAPHOR': ('शास्त्रीय दृष्टान्त', 'शास्त्रीय दृष्टान्त'),
    'The Rope and the Snake': (
      'रस्सी और साँप का दृष्टान्त',
      'डोरी र सर्पको दृष्टान्त',
    ),
    'रज्जु-सर्प न्याय · Superimposition (अध्यास)': (
      'रज्जु-सर्प न्याय · अध्यास (भ्रम का आरोपण)',
      'रज्जु-सर्प न्याय · अध्यास (भ्रमको आरोपण)',
    ),
    'In twilight, a harmless coil of rope is mistaken for a venomous snake, triggering genuine fear and trembling. The moment a lamp is held, the snake vanishes without needing to be fought or killed. In the same way, the world of limitation is an illusion superimposed upon pure Awareness, dissolved forever by the light of Self-knowledge.':
        (
          'धुँधले प्रकाश में रस्सी के टुकड़े को भूलवश साँप समझ लिया जाता है, जिससे मन में सचमुच भय पैदा हो जाता है। पर जैसे ही दीपक का प्रकाश लाया जाता है, वह साँप बिना मारे ही गायब हो जाता है। ठीक इसी प्रकार, शुद्ध चैतन्य पर अज्ञान से कल्पित यह सीमित संसार आत्मज्ञान के प्रकाश से सदा के लिए विलीन हो जाता है।',
          'मधुरो उज्यालोमा डोरीको टुक्रालाई भूलवश सर्प ठानिन्छ, जसले मनमा साँच्चै डर पैदा गर्छ। तर दियोको उज्यालो ल्याउनासाथ त्यो सर्प नमारीकनै हराउँछ। ठीक यसै गरी, शुद्ध चैतन्यमा अज्ञानले कल्पित यो सीमित संसार आत्मज्ञानको प्रकाशले सधैंका लागि विलीन हुन्छ।',
        ),
    'Clay and the Pots': (
      'मिट्टी और घड़े का दृष्टान्त',
      'माटो र घडाको दृष्टान्त',
    ),
    'मृद्-घट न्याय · Non-Difference (अनन्यत्व)': (
      'मृद्-घट न्याय · कारण से अभिन्नता (अनन्यत्व)',
      'मृद्-घट न्याय · कारणसँग अभिन्नता (अनन्यत्व)',
    ),
    'Pots, jars, and bowls exist in myriad shapes, but their substance is nothing other than clay. When broken, no clay is lost; when created, no new substance is added. Similarly, all forms and names in this universe arise, subsist, and resolve in the one non-dual Brahman.':
        (
          'घड़े, कलश और पात्र अनेक आकारों के होते हैं, किंतु उनका वास्तविक तत्त्व मिट्टी के अतिरिक्त कुछ भी नहीं है। घड़ा टूटने पर मिट्टी नष्ट नहीं होती और बनने पर कोई नया तत्त्व नहीं जुड़ता। इसी प्रकार, इस जगत् के समस्त नाम और रूप एक अद्वितीय ब्रह्म में ही उत्पन्न होते हैं, रहते हैं और लीन हो जाते हैं।',
          'घडा, कलश र भाँडाहरू अनेक आकारका हुन्छन्, तर तिनको वास्तविक तत्त्व माटोबाहेक अरू केही होइन। घडा फुट्दा माटो नष्ट हुँदैन र बन्दा कुनै नयाँ तत्त्व थपिँदैन। यसै गरी, यस जगत्का सम्पूर्ण नाम र रूप एक अद्वितीय ब्रह्ममै उत्पन्न हुन्छन्, रहन्छन् र लीन हुन्छन्।',
        ),
    'Space in the Jar': (
      'घड़े के आकाश का दृष्टान्त',
      'घडाभित्रको आकाशको दृष्टान्त',
    ),
    'घटाकाश न्याय · The Ever-Free Atman (उपाधि)': (
      'घटाकाश न्याय · उपाधि से रहित नित्य-मुक्त आत्मा',
      'घटाकाश न्याय · उपाधिरहित नित्य-मुक्त आत्मा',
    ),
    'Space appears partitioned and confined inside an earthen pot. Yet space was never trapped; when the pot shatters, universal space is unaltered. The Self inside the body is ever unconditioned, timeless, and boundless.':
        (
          'मिट्टी के घड़े के भीतर आकाश बँटा हुआ और सीमित प्रतीत होता है। किंतु आकाश कभी कैद नहीं हुआ; घड़ा फूटने पर महाकाश ज्यों का त्यों रहता है। इसी प्रकार शरीर के भीतर स्थित आत्मा सदैव असीम, काल से परे और पूर्ण मुक्त है।',
          'माटोको घडाभित्र आकाश बाँडिएको र सीमित जस्तो देखिन्छ। तर आकाश कहिल्यै थुनिएको थिएन; घडा फुट्दा महाकाश जस्ताको तस्तै रहन्छ। यसै गरी शरीरभित्र रहेको आत्मा सधैं असीम, कालभन्दा पर र पूर्ण मुक्त छ।',
        ),
    'Explore all concepts & analogies': (
      'सभी सिद्धान्त और दृष्टान्त देखें',
      'सबै सिद्धान्त र दृष्टान्तहरू हेर्नुहोस्',
    ),
    'Guided silence and contemplation on the non-dual Truth': (
      'अद्वैत सत्य पर शांत मौन एवं आत्म-मनन',
      'अद्वैत सत्यमा शान्त मौन र आत्म-मनन',
    ),
    '3-Minute Silent Self-Inquiry': (
      '३ मिनट का मौन आत्म-विचार',
      '३ मिनेटको मौन आत्म-विचार',
    ),
    'Begin Contemplation': ('मनन आरम्भ करें', 'मनन सुरु गर्नुहोस्'),
    'Dipa Offerings': ('दीप अर्पण', 'दीप अर्पण'),
    'Get for Free': ('निःशुल्क प्राप्त करें', 'निःशुल्क प्राप्त गर्नुहोस्'),
    'Buy Dipas': ('दीप प्राप्त करें', 'दीप प्राप्त गर्नुहोस्'),
    'Offer & Proceed': ('अर्पण कर आगे बढ़ें', 'अर्पण गरी अघि बढ्नुहोस्'),
    'Always offer automatically': (
      'सदैव स्वतः अर्पण करें',
      'सधैं स्वतः अर्पण गर्नुहोस्',
    ),
    'Do not prompt next time': ('अगली बार न पूछें', 'अर्को पटक नसोध्नुहोस्'),
    'Automatically Offer Dipas': (
      'स्वतः दीप अर्पण करें',
      'स्वतः दीप अर्पण गर्नुहोस्',
    ),
    'Proceed without offering prompt': (
      'बिना पूछे सीधे आगे बढ़ें',
      'नसोधेर सिधै अघि बढ्नुहोस्',
    ),
    'Prompt for confirmation before offering': (
      'अर्पण से पहले पुष्टि मांगें',
      'अर्पण अघि पुष्टि माग्नुहोस्',
    ),
    'Rewards': ('पुरस्कार', 'पुरस्कार'),
    'Shop & Offer': ('दीप संग्रह एवं अर्पण', 'दीप संग्रह र अर्पण'),
    'Sign in to keep your notes, offerings and community activity in your account.':
        (
          'अपने नोट्स, दीप अर्पण और समुदाय की गतिविधि अपने खाते में रखने के लिए साइन इन करें।',
          'आफ्ना नोट, दीप अर्पण र समुदायका गतिविधि आफ्नो खातामा सुरक्षित राख्न साइन इन गर्नुहोस्।',
        ),
    'Recent Transactions': ('हाल के लेन-देन', 'हालैका कारोबार'),
    'Dipa Transactions': ('दीप लेन-देन', 'दीप कारोबार'),
    'No transactions yet.': (
      'अभी कोई लेन-देन नहीं हुआ है।',
      'अहिलेसम्म कुनै कारोबार भएको छैन।',
    ),
    'Saved on this device. Cloud sync pending.': (
      'इस डिवाइस पर सहेजा गया। क्लाउड समन्वयन लंबित है।',
      'यस उपकरणमा सुरक्षित गरिएको छ। क्लाउड समक्रमण बाँकी छ।',
    ),
    'Sign In Required': ('साइन इन आवश्यक है', 'साइन इन आवश्यक छ'),
    'Sign In / Register': ('साइन इन / पंजीकरण', 'साइन इन / दर्ता गर्नुहोस्'),
    'To offer or receive Dipas, please sign in. Your offerings and spiritual streak are securely preserved in your cloud account.':
        (
          'दीप अर्पित करने या प्राप्त करने के लिए कृपया साइन इन करें। आपके अर्पण और साधना क्रम आपके क्लाउड खाते में सुरक्षित रहते हैं।',
          'दीप अर्पण गर्न वा प्राप्त गर्न कृपया साइन इन गर्नुहोस्। तपाईंका अर्पण र साधना क्रम क्लाउड खातामा सुरक्षित रहन्छन्।',
        ),
    'To offer or receive Dipas (दीप), please sign in. Your offerings and spiritual streak are securely preserved in your cloud account.':
        (
          'दीप अर्पित करने या प्राप्त करने के लिए कृपया साइन इन करें। आपके अर्पण और साधना क्रम आपके क्लाउड खाते में सुरक्षित रहते हैं।',
          'दीप अर्पण गर्न वा प्राप्त गर्न कृपया साइन इन गर्नुहोस्। तपाईंका अर्पण र साधना क्रम क्लाउड खातामा सुरक्षित रहन्छन्।',
        ),
    'Total Dipa Offerings:': ('कुल दीप अर्पण:', 'कुल दीप अर्पण:'),
    'Offering Price:': ('अर्पण राशि:', 'अर्पण राशि:'),
    'Confirm Offering': ('अर्पण की पुष्टि करें', 'अर्पण पुष्टि गर्नुहोस्'),
    'Keep learning.': (
      'निरन्तर स्वाध्याय करें।',
      'निरन्तर स्वाध्याय गर्नुहोस्।',
    ),
    'Keep growing.': ('आत्मिक उन्नति करें।', 'आत्मिक उन्नति गर्नुहोस्।'),
    'Use Dipas to unlock divine experiences.': (
      'गहन भाष्य, निदिध्यासन और आचार्य संवाद के लिए दीप का उपयोग करें।',
      'गहन भाष्य, निदिध्यासन र आचार्य संवादका लागि दीप प्रयोग गर्नुहोस्।',
    ),
    'AtmaDeepa Gold': ('आत्मदीप स्वर्ण (Gold)', 'आत्मदीप स्वर्ण (Gold)'),
    'Coming soon': ('शीघ्र आ रहा है', 'चाँडै आउँदैछ'),
    'Popular': ('लोकप्रिय', 'लोकप्रिय'),
    'Listen in your language + 100 Dipas weekly': (
      'अपनी भाषा में श्रवण + प्रति सप्ताह १०० दीप',
      'आफ्नो भाषामा श्रवण + प्रति हप्ता १०० दीप',
    ),
    'Sign In to Activate Dipa Offerings': (
      'दीप अर्पण सक्रिय करने के लिए साइन इन करें',
      'दीप अर्पण सक्रिय गर्न साइन इन गर्नुहोस्',
    ),
    'Daily streaks and balances sync to cloud account': (
      'दैनिक साधना क्रम और दीप शेष क्लाउड खाते में सुरक्षित रहते हैं',
      'दैनिक साधना क्रम र दीप मौज्दात क्लाउड खातामा सुरक्षित रहन्छन्',
    ),
    'Daily Check-in': ('दैनिक उपस्थिति', 'दैनिक उपस्थिति'),
    '7 Dipas daily': ('प्रतिदिन ७ दीप', 'दैनिक ७ दीप'),
    'Sign in to claim daily 7 Dipas': (
      'दैनिक ७ दीप प्राप्त करने हेतु साइन इन करें',
      'दैनिक ७ दीप प्राप्त गर्न साइन इन गर्नुहोस्',
    ),
    'Connect to internet to claim daily gift': (
      'दैनिक उपहार प्राप्त करने हेतु इंटरनेट से जुड़ें',
      'दैनिक उपहार प्राप्त गर्न इन्टरनेटमा जोडिनुहोस्',
    ),
    'Claim 7 Dipas Daily Gift': (
      'दैनिक ७ दीप उपहार प्राप्त करें',
      'दैनिक ७ दीप उपहार लिनुहोस्',
    ),
    'Claimed today (+7 Dipas)! Come back tomorrow.': (
      'आज का अर्पण प्राप्त हो चुका है (+७ दीप)! कल पुनः पधारें।',
      'आजको अर्पण प्राप्त भइसक्यो (+७ दीप)! भोलि फेरि आउनुहोस्।',
    ),
    'Claimed! Come back tomorrow.': (
      'आज का अर्पण प्राप्त हो चुका है! कल पुनः पधारें।',
      'आजको अर्पण प्राप्त भइसक्यो! भोलि फेरि आउनुहोस्।',
    ),
    'Dipas Available': ('दीप उपलब्ध', 'दीप मौज्दात'),
    'Sacred balance for inquiry & contemplation': (
      'मनन एवं वेदान्त जिज्ञासा हेतु उपलब्ध दीप',
      'मनन र वेदान्त जिज्ञासाका लागि उपलब्ध दीप',
    ),
    'Unlock Scriptural Wisdom': (
      'शास्त्र-ज्ञान का अनावरण',
      'शास्त्र-ज्ञानको अनावरण',
    ),
    'Access deep Advaita purports, Sanskrit breakdown, and eternal wisdom.': (
      'गहन अद्वैत भाष्य, संस्कृत पदच्छेद एवं शाश्वत तत्त्वज्ञान प्राप्त करें।',
      'गहन अद्वैत भाष्य, संस्कृत पदच्छेद र शाश्वत तत्त्वज्ञान प्राप्त गर्नुहोस्।',
    ),
    'Personalized Nididhyāsana': (
      'व्यक्तिगत निदिध्यासन',
      'व्यक्तिगत निदिध्यासन',
    ),
    'Step-by-step guided contemplation to internalize non-dual truth in direct awareness.': (
      'प्रत्यक्ष अनुभूतिमा अद्वैत सत्य स्थापित गर्न चरणबद्ध मनन मार्गदर्शन।',
      'प्रत्यक्ष अनुभूतिमा अद्वैत सत्य स्थापित गर्न चरणबद्ध मनन मार्गदर्शन।',
    ),
    'Inquire with Ātmā Acharya': (
      'आत्मा-आचार्य से संवाद',
      'आत्मा-आचार्यसँग संवाद',
    ),
    'Direct satsanga dialogue resolving doubts on Maya, Karma, Avidya, and the Self.':
        (
          'माया, कर्म, अविद्या र आत्म-स्वरूपसम्बन्धी संशय निवारण गर्ने प्रत्यक्ष सत्सङ्ग।',
          'माया, कर्म, अविद्या र आत्म-स्वरूपसम्बन्धी संशय निवारण गर्ने प्रत्यक्ष सत्सङ्ग।',
        ),
    'Pradīpa Offering': ('प्रदीप अर्पण', 'प्रदीप अर्पण'),
    'Sādhana Light': ('साधना दीप', 'साधना दीप'),
    'Mahā Jñāna Jyoti': ('महा ज्ञान ज्योति', 'महा ज्ञान ज्योति'),
    'Akhaṇḍa Dīpa Patron': ('अखण्ड दीप संरक्षक', 'अखण्ड दीप संरक्षक'),
    'Today': ('आज', 'आज'),
    'Yesterday': ('कल', 'हिजो'),
    'Sankalpa Challenge': ('संकल्प साधना', 'संकल्प साधना'),
    'Invite Friends': (
      'मित्रों को आमंत्रित करें',
      'साथीहरूलाई आमन्त्रण गर्नुहोस्',
    ),
    'Share with friends and earn rewards': (
      'मित्रों के साथ साझा करें और दीप प्राप्त करें',
      'साथीहरूसँग साझा गर्नुहोस् र दीप प्राप्त गर्नुहोस्',
    ),
    'New here? Use a friend’s code': (
      'नए साधक हैं? मित्र का आमंत्रण कोड उपयोग करें',
      'नयाँ साधक हुनुहुन्छ? साथीको आमन्त्रण कोड प्रयोग गर्नुहोस्',
    ),
    'Brand-new accounts can claim 50 Dipas with a friend’s invite': (
      'नए खाते मित्र के आमंत्रण कोड से ५० दीप प्राप्त कर सकते हैं',
      'नयाँ खाताले साथीको आमन्त्रण कोडबाट ५० दीप प्राप्त गर्न सक्छन्',
    ),
    'Enter referral code…': (
      'आमंत्रण कोड दर्ज करें…',
      'आमन्त्रण कोड लेख्नुहोस्…',
    ),
    'Apply': ('लागू करें', 'लागू गर्नुहोस्'),
    'Recent Activity': ('हाल की गतिविधि', 'हालको गतिविधि'),
    'Sacred Dipa Offerings': ('पवित्र दीप अर्पण', 'पवित्र दीप अर्पण'),
    'Sacred Dipa Offerings (दीप अर्पण)': (
      'पवित्र दीप अर्पण',
      'पवित्र दीप अर्पण',
    ),
    'Acquire Dipas for deeper commentary, Nididhyāsana & Acharya inquiry.': (
      'गहन भाष्य, निदिध्यासन और आचार्य संवाद के लिए दीप प्राप्त करें।',
      'गहन भाष्य, निदिध्यासन र आचार्य संवादका लागि दीप प्राप्त गर्नुहोस्।',
    ),
    'POPULAR': ('लोकप्रिय', 'लोकप्रिय'),
    '7-Day Gita Reflection': ('७-दिवसीय गीता मनन', '७-दिने गीता मनन'),
    'Nididhyāsana Meditation': ('निदिध्यासन ध्यान', 'निदिध्यासन ध्यान'),
    'Pañca Kośa Self-Inquiry': ('पंचकोश आत्म-विचार', 'पञ्चकोश आत्म-विचार'),
    'Śānti Mantras Chanting': ('शांति मन्त्र पाठ', 'शान्ति मन्त्र पाठ'),
    'Ideal for occasional questions & shloka contemplation': (
      'श्लोक मनन और प्रश्नों के लिए उपयुक्त',
      'श्लोक मनन र प्रश्नहरूका लागि उपयुक्त',
    ),
    'Daily contemplation, Nididhyāsana & Acharya inquiries': (
      'दैनिक मनन, निदिध्यासन और आचार्य संवाद हेतु',
      'दैनिक मनन, निदिध्यासन र आचार्य संवादका लागि',
    ),
    'Deep immersion across Upanishads, Gita, and Advaita texts': (
      'उपनिषद्, गीता और अद्वैत ग्रन्थों के गहन अध्ययन हेतु',
      'उपनिषद्, गीता र अद्वैत ग्रन्थको गहन अध्ययनका लागि',
    ),
    'Unrestricted contemplation & supporting Vedic app development': (
      'निरन्तर स्वाध्याय और वैदिक ऐप विकास में सहयोग हेतु',
      'निरन्तर स्वाध्याय र वैदिक एप विकासमा सहयोगका लागि',
    ),
    'Acharya Dialogue': ('आचार्य संवाद', 'आचार्य संवाद'),
    'Inner-State Guidance': (
      'अन्तःस्थिति मार्गदर्शन',
      'अन्तःस्थिति मार्गदर्शन',
    ),
    'Vedantic Commentary': ('वेदान्त भाष्य', 'वेदान्त भाष्य'),
    'Concept Dissection': ('तत्त्व विवेचन', 'तत्त्व विवेचन'),
    'Contemplation Guide': ('मनन मार्गदर्शन', 'मनन मार्गदर्शन'),
    'Divine AI Chanting': ('दिव्य मन्त्र पाठ', 'दिव्य मन्त्र पाठ'),
    'Word Breakdown': ('पदच्छेद एवं शब्दार्थ', 'पदच्छेद र शब्दार्थ'),
    'Guided Nididhyasana': ('निर्देशित निदिध्यासन', 'निर्देशित निदिध्यासन'),
    'Quiz AI Explanation': ('प्रश्नोत्तरी विवेचन', 'प्रश्नोत्तरी विवेचन'),
    'Dipa Offering Needed': ('दीप अर्पण आवश्यक है', 'दीप अर्पण आवश्यक छ'),
    'Open Dipa Offerings': ('दीप मन्दिर खोलें', 'दीप मन्दिर खोल्नुहोस्'),
    'Please sign in to your account to ignite your Dipa offerings and unfold contemplative AI commentary and guided Nididhyāsana.':
        (
          'दीप अर्पण सक्रिय करने और AI भाष्य तथा निदिध्यासन खोलने के लिए कृपया अपने खाते में साइन इन करें।',
          'दीप अर्पण सक्रिय गर्न र AI भाष्य तथा निदिध्यासन खोल्न कृपया आफ्नो खातामा साइन इन गर्नुहोस्।',
        ),
    'AI Settings': ('AI सेटिंग्स', 'AI सेटिङ्स'),
    'Acharya': ('आचार्यः', 'आचार्यः'),
    'Available Dipa Balance': ('उपलब्ध दीप शेष', 'उपलब्ध दीप मौज्दात'),
    'Copied to clipboard': (
      'क्लिपबोर्ड पर कॉपी किया गया',
      'क्लिपबोर्डमा कपी गरियो',
    ),
    'Copy text': ('पाठ कॉपी करें', 'पाठ कपी गर्नुहोस्'),
    'Dipa Offering': ('दीप अर्पण', 'दीप अर्पण'),
    'Dipa (दीप) Offering': ('दीप अर्पण', 'दीप अर्पण'),
    'Dipa (दीप) Offerings': ('दीप अर्पण', 'दीप अर्पण'),
    'Dipas': ('दीप', 'दीप'),
    'Listen': ('सुनें', 'सुन्नुहोस्'),
    'Rewards & Store': ('पुरस्कार एवं दीप मन्दिर', 'पुरस्कार र दीप मन्दिर'),
    'Sacred exchange for contemplation & Vedic inquiry': (
      'मनन और वेदान्त जिज्ञासा के लिए पवित्र दीप अर्पण',
      'मनन र वेदान्त जिज्ञासाका लागि पवित्र दीप अर्पण',
    ),
    'Spiritual exchange for compute and discernment': (
      'वेदान्त विचार और मार्गदर्शन हेतु दीप विनिमय',
      'वेदान्त विचार र मार्गदर्शनका लागि दीप विनिमय',
    ),
    'To converse with Ātmā Acharya and receive the 48 Dipas blessing, please sign in. Your offerings and inquiries are securely preserved.':
        (
          'आत्म-आचार्य से संवाद करने और ४८ दीप आशीर्वाद प्राप्त करने के लिए कृपया साइन इन करें। आपके प्रश्न सुरक्षित रहेंगे।',
          'आत्म-आचार्यसँग संवाद गर्न र ४८ दीप आशीर्वाद प्राप्त गर्न कृपया साइन इन गर्नुहोस्। तपाईंका प्रश्नहरू सुरक्षित रहनेछन्।',
        ),
    'To converse with Ātmā Acharya and receive the 48 Dipas (दीप) blessing, please sign in. Your offerings and inquiries are securely preserved.':
        (
          'आत्म-आचार्य से संवाद करने और ४८ दीप आशीर्वाद प्राप्त करने के लिए कृपया साइन इन करें। आपके प्रश्न सुरक्षित रहेंगे।',
          'आत्म-आचार्यसँग संवाद गर्न र ४८ दीप आशीर्वाद प्राप्त गर्न कृपया साइन इन गर्नुहोस्। तपाईंका प्रश्नहरू सुरक्षित रहनेछन्।',
        ),
    '3, 5 or 10 Dipas (Short, Medium, Long)': (
      '३, ५ वा १० दीप (संक्षिप्त, मध्यम, विस्तृत)',
      '३, ५ वा १० दीप (संक्षिप्त, मध्यम, विस्तृत)',
    ),
    '3–10 Dipas': ('३–१० दीप', '३–१० दीप'),
    'Short (3 🪔)': ('संक्षिप्त (३ 🪔)', 'संक्षिप्त (३ 🪔)'),
    'Medium (5 🪔)': ('मध्यम (५ 🪔)', 'मध्यम (५ 🪔)'),
    'Long (10 🪔)': ('विस्तृत (१० 🪔)', 'विस्तृत (१० 🪔)'),
    'Voice inquiry / Sanskrit query': (
      'ध्वनि प्रश्न / संस्कृत जिज्ञासा',
      'आवाज प्रश्न / संस्कृत जिज्ञासा',
    ),
    '2 Dipas per inquiry': ('प्रति प्रश्न २ दीप', 'प्रति प्रश्न २ दीप'),
    '2 Dipas per meditation guide': (
      'प्रति ध्यान मार्गदर्शन २ दीप',
      'प्रति ध्यान मार्गदर्शन २ दीप',
    ),
    '2 Dipas per verse purport': (
      'प्रति श्लोक भावार्थ २ दीप',
      'प्रति श्लोक भावार्थ २ दीप',
    ),
    '3 Dipas per shloka recitation': (
      'प्रति श्लोक पाठ ३ दीप',
      'प्रति श्लोक पाठ ३ दीप',
    ),
    'Manage fonts in Settings': (
      'सेटिंग्स में लिपि-शैली बदलें',
      'सेटिङ्समा लिपि-शैली बदल्नुहोस्',
    ),
    'Manage size in Settings': (
      'सेटिंग्स में अक्षर-आकार बदलें',
      'सेटिङ्समा अक्षर-आकार बदल्नुहोस्',
    ),
    'More language settings in Settings': (
      'सेटिंग्स में अन्य भाषा विकल्प देखें',
      'सेटिङ्समा अन्य भाषा विकल्प हेर्नुहोस्',
    ),
    'Are you sure you want to remove your note on this verse?': (
      'क्या आप इस श्लोक पर लिखी अपनी टिप्पणी हटाना चाहते हैं?',
      'के तपाईं यस श्लोकमा लेखिएको आफ्नो टिप्पणी हटाउन चाहनुहुन्छ?',
    ),
    'Delete': ('हटाएँ', 'हटाउनुहोस्'),
    'Private reflection stored on your device': (
      'आपके उपकरण में सुरक्षित निजी विचार',
      'तपाईंको उपकरणमा सुरक्षित निजी विचार',
    ),
    'स्वाध्याय विचारः · Personal Reflection': (
      'स्वाध्याय विचारः · निजी मनन',
      'स्वाध्याय विचारः · निजी मनन',
    ),
    'Last synced': ('अंतिम समन्वयन', 'अन्तिम समक्रमण'),
    'Gender / लिङ्गम्': ('लिङ्ग', 'लिङ्ग'),
    'Occupation / वृत्तिः': ('व्यवसाय / कार्य', 'पेशा / व्यवसाय'),
    'Occupation / वृत्तिः (Optional)': (
      'व्यवसाय / कार्य (वैकल्पिक)',
      'पेशा / व्यवसाय (वैकल्पिक)',
    ),
    ' पुरुष (Male)': ('पुरुष', 'पुरुष'),
    'पुरुष (Male)': ('पुरुष', 'पुरुष'),
    'स्त्री (Female)': ('स्त्री', 'महिला'),
    'सर्व (Universal)': ('सर्व (सामान्य)', 'सर्व (सामान्य)'),
    'Add to Favourites': ('पसंदीदा में जोड़ें', 'मनपर्नेमा थप्नुहोस्'),
    'In Favourites': ('पसंदीदा में सुरक्षित', 'मनपर्नेमा सुरक्षित'),
    'Added to your favourites': ('पसंदीदा में जोड़ा गया', 'मनपर्नेमा थपियो'),
    'Removed from your favourites': (
      'पसंदीदा से हटाया गया',
      'मनपर्नेबाट हटाइयो',
    ),
    'DEVELOPER OPTIONS & AI': ('डेवलपर विकल्प एवं AI', 'डेभलपर विकल्प र AI'),
    'ACTIONS & RESET': ('क्रियाएँ एवं रीसेट', 'कार्य र रिसेट'),
    'Sanskrit Reciter': (
      'संस्कृत वाचक (आचार्य स्वर)',
      'संस्कृत वाचक (आचार्य स्वर)',
    ),
    'Generated recitation with a Sanskrit Acharya reciter.': (
      'संस्कृत आचार्य स्वर के साथ जनित पाठ।',
      'संस्कृत आचार्य स्वरका साथ जनित पाठ।',
    ),
    'Natural neural Sanskrit Acharya reciter': (
      'सहज संस्कृत आचार्य स्वर',
      'सहज संस्कृत आचार्य स्वर',
    ),
    'Serene & Contemplative Vedic Reciter': (
      'शान्त एवं मननशील वैदिक स्वर',
      'शान्त र मननशील वैदिक स्वर',
    ),
    'Deep & Resonant Sage Chanting': (
      'गम्भीर एवं गूँजता ऋषि पाठ',
      'गम्भीर र गुञ्जायमान ऋषि पाठ',
    ),
    'Bright & Articulate Chhandas Voice': (
      'स्पष्ट एवं छन्दोबद्ध स्वर',
      'स्पष्ट र छन्दोबद्ध स्वर',
    ),
    'Gentle & Meditative Upanishadic Tone': (
      'सौम्य एवं ध्यानपूर्ण औपनिषदिक स्वर',
      'सौम्य र ध्यानपूर्ण औपनिषदिक स्वर',
    ),
    'Quick (Default)': ('द्रुत (डिफ़ॉल्ट)', 'द्रुत (डिफल्ट)'),
    'Reset Profile Settings to Default': (
      'प्रोफ़ाइल सेटिंग्स डिफ़ॉल्ट पर रीसेट करें',
      'प्रोफाइल सेटिङ्स डिफल्टमा रिसेट गर्नुहोस्',
    ),
    'Reset Profile Settings to Default?': (
      'प्रोफ़ाइल सेटिंग्स डिफ़ॉल्ट पर रीसेट करें?',
      'प्रोफाइल सेटिङ्स डिफल्टमा रिसेट गर्ने?',
    ),
    'Reset seeker title, spiritual intent, custom avatar, age, and occupation.':
        (
          'साधक उपाधि, आध्यात्मिक सङ्कल्प, अवतार, आयु और व्यवसाय डिफ़ॉल्ट पर लौटाएँ।',
          'साधक उपाधि, आध्यात्मिक सङ्कल्प, अवतार, उमेर र पेशा डिफल्टमा फर्काउनुहोस्।',
        ),
    'Reset seeker title, spiritual intent, avatar, age & occupation': (
      'साधक उपाधि, आध्यात्मिक सङ्कल्प, अवतार, आयु एवं व्यवसाय रीसेट करें',
      'साधक उपाधि, आध्यात्मिक सङ्कल्प, अवतार, उमेर र पेशा रिसेट गर्नुहोस्',
    ),
    'This resets your custom seeker title, spiritual intent, avatar, age, and occupation to default values. Your saved verses and notes are kept.':
        (
          'यह आपकी साधक उपाधि, आध्यात्मिक सङ्कल्प, अवतार, आयु और व्यवसाय को डिफ़ॉल्ट पर रीसेट करता है। आपके सुरक्षित श्लोक और नोट सुरक्षित रहेंगे।',
          'यसले तपाईंको साधक उपाधि, आध्यात्मिक सङ्कल्प, अवतार, उमेर र पेशालाई डिफल्टमा रिसेट गर्छ। तपाईंका सुरक्षित श्लोक र टिप्पणीहरू सुरक्षित रहनेछन्।',
        ),
    'Reset theme, Sanskrit font, verse size, layout, reciter voice, and pace.': (
      'थीम, संस्कृत लिपि, श्लोक आकार, विन्यास, वाचक स्वर और गति रीसेट करें।',
      'थिम, संस्कृत लिपि, श्लोक आकार, विन्यास, वाचक स्वर र गति रिसेट गर्नुहोस्।',
    ),
    'Reset theme, Sanskrit font, verse size, layout & reciter voice': (
      'थीम, संस्कृत लिपि, श्लोक आकार, विन्यास एवं वाचक स्वर रीसेट करें',
      'थिम, संस्कृत लिपि, श्लोक आकार, विन्यास र वाचक स्वर रिसेट गर्नुहोस्',
    ),
    'Clear Reading Progress & Notes': (
      'पठन-प्रगति एवं नोट साफ़ करें',
      'पठन-प्रगति र टिप्पणीहरू हटाउनुहोस्',
    ),
    'Clear Reading Progress & Notes?': (
      'पठन-प्रगति एवं नोट साफ़ करें?',
      'पठन-प्रगति र टिप्पणीहरू हटाउने?',
    ),
    'Remove active scripture positions and personal verse notes on this device?':
        (
          'इस उपकरण पर सक्रिय पठन-स्थान और निजी श्लोक नोट हटाएँ?',
          'यस उपकरणमा रहेका सक्रिय पठन-स्थान र निजी श्लोक टिप्पणीहरू हटाउने?',
        ),
    'Developer Sandbox & Diagnostics': (
      'डेवलपर सैंडबॉक्स एवं निदान',
      'डेभलपर स्यान्डबक्स र निदान',
    ),
    'Developer tools for testing daily rituals, startup stages, AI cache, and runtime state.':
        (
          'दैनिक साधना, प्रारम्भिक चरण, AI कैश और रनटाइम स्थिति के परीक्षण हेतु डेवलपर उपकरण।',
          'दैनिक साधना, प्रारम्भिक चरण, AI क्यास र रनटाइम अवस्था परीक्षणका लागि डेभलपर उपकरण।',
        ),
    'Reset Today\'s Practice & Quiz': (
      'आज की साधना एवं प्रश्नोत्तरी रीसेट करें',
      'आजको साधना र प्रश्नोत्तरी रिसेट गर्नुहोस्',
    ),
    'Clear AI & Chat Cache': (
      'AI एवं संवाद कैश साफ़ करें',
      'AI र संवाद क्यास हटाउनुहोस्',
    ),
    'Test Onboarding': ('परिचय परीक्षण', 'परिचय परीक्षण'),
    'Test Welcome Screen': ('स्वागत पटल परीक्षण', 'स्वागत पटल परीक्षण'),
    'Test Auth Gate': ('प्रवेश द्वार परीक्षण', 'प्रवेश द्वार परीक्षण'),
    '-10 Dīpti': ('-१० दीप्ति', '-१० दीप्ति'),
    '-50 Dīpti': ('-५० दीप्ति', '-५० दीप्ति'),
    '+10 Dīpti': ('+१० दीप्ति', '+१० दीप्ति'),
    '+100 Dīpti': ('+१०० दीप्ति', '+१०० दीप्ति'),
    'Set to 0': ('० पर सेट करें', '० मा सेट गर्नुहोस्'),
    'Classical Serif': ('शास्त्रीय सेरिफ़', 'शास्त्रीय सेरिफ'),
    'Calligraphic': ('सुलेख शैली', 'सुलेख शैली'),
    'Modern Sans': ('आधुनिक सरल', 'आधुनिक सरल'),
    'Choose classic, calligraphic, or modern Devanagari typography for canonical Sanskrit shlokas.':
        (
          'संस्कृत श्लोकों के लिए शास्त्रीय, सुलेख या आधुनिक देवनागरी लिपि चुनें।',
          'संस्कृत श्लोकका लागि शास्त्रीय, सुलेख वा आधुनिक देवनागरी लिपि छान्नुहोस्।',
        ),
    'INNER STATE & GUIDANCE': (
      'आन्तरिक मनःस्थिति एवं मार्गदर्शन',
      'आन्तरिक मनस्थिति तथा मार्गदर्शन',
    ),
    'Inner State & Guidance': (
      'आन्तरिक मनःस्थिति एवं मार्गदर्शन',
      'आन्तरिक मनस्थिति तथा मार्गदर्शन',
    ),
    'Orbiting': ('गतिशील', 'गतिशील'),
    'Focused': ('स्थिर', 'स्थिर'),
    'Tap to Expand': ('विस्तार करें', 'विस्तार गर्नुहोस्'),
    'Open Sanctuary View': (
      'मार्गदर्शन विस्तार करें',
      'मार्गदर्शन विस्तार गर्नुहोस्',
    ),
    'Vedantic Mirror': ('दृष्टान्त · प्रज्ञा', 'दृष्टान्त · प्रज्ञा'),
    '3-Step Practice': ('त्रिपदी अभ्यास', 'त्रिपदी अभ्यास'),
    'Sacred Shloka': ('शास्त्र-श्लोक', 'शास्त्र-श्लोक'),
    'Seek Inner Guidance from Acharya': (
      'आत्म-आचार्य से आंतरिक मार्गदर्शन लें',
      'आत्म-आचार्यसँग आन्तरिक मार्गदर्शन लिनुहोस्',
    ),
    'Inner Affirmation': ('आन्तरिक सङ्कल्प', 'आन्तरिक सङ्कल्प'),
    'Classical Analogy': ('वेदान्त दृष्टान्त', 'वेदान्त दृष्टान्त'),
    'Offline mode detected. Bundled scriptures are ready to read without internet.':
        (
          'ऑफ़लाइन मोड सक्रिय है। संगृहीत शास्त्र बिना इंटरनेट पढ़ने के लिए तैयार हैं।',
          'अफलाइन मोड सक्रिय छ। सङ्ग्रहीत शास्त्रहरू इन्टरनेट बिना नै पढ्न तयार छन्।',
        ),
    'Offline mode active. All bundled and cached scriptures are ready to read.':
        (
          'ऑफ़लाइन मोड सक्रिय है। सभी संगृहीत एवं कैश्ड शास्त्र पढ़ने के लिए तैयार हैं।',
          'अफलाइन मोड सक्रिय छ। सबै सङ्ग्रहीत र क्यास गरिएका शास्त्र पढ्न तयार छन्।',
        ),
    'Offline & Guest Mode: Connect to the internet and sign in to join Sangha. Scripture reading works offline.':
        (
          'ऑफ़लाइन एवं अतिथि मोड: सङ्घ से जुड़ने के लिए इंटरनेट से जुड़ें और साइन इन करें। शास्त्र पठन ऑफ़लाइन चलता है।',
          'अफलाइन र अतिथि मोड: सङ्घमा जोडिन इन्टरनेट जडान गरी साइन इन गर्नुहोस्। शास्त्र पठन अफलाइनमा चल्छ।',
        ),
    'Sangha requires an internet connection. You can continue reading scriptures offline.':
        (
          'सङ्घ के लिए इंटरनेट आवश्यक है। आप ऑफ़लाइन शास्त्र पठन जारी रख सकते हैं।',
          'सङ्घका लागि इन्टरनेट आवश्यक छ। तपाईं अफलाइनमा शास्त्र पठन जारी राख्न सक्नुहुन्छ।',
        ),
    'NOTIFICATIONS & REMINDERS': ('सूचनाएँ एवं स्मरण', 'सूचना तथा स्मरण'),
    'Mindful Reminders': ('सचेत स्मरण-सूचनाएँ', 'सचेत स्मरण-सूचना'),
    'Only genuine contemplative cues — never spam.': (
      'केवल सार्थक आध्यात्मिक संकेत — कभी अनावश्यक संदेश नहीं।',
      'केवल सार्थक आध्यात्मिक संकेत — कहिल्यै अनावश्यक सन्देश होइन।',
    ),
    'Reminder Rhythm': ('स्मरण की गति', 'स्मरणको लय'),
    'Sparse, unhurried reminders 3–4 days a week at varied moments.': (
      'सप्ताह में ३–४ दिन सहज और अनियमित समय पर शान्त स्मरण।',
      'हप्तामा ३–४ दिन सहज र फरक समयमा शान्त स्मरण।',
    ),
    'Rare quiet touches 1–2 days a week with long silent pauses.': (
      'सप्ताह में १–२ दिन विरल और अत्यन्त शान्त स्मरण।',
      'हप्तामा १–२ दिन विरल र अत्यन्त शान्त स्मरण।',
    ),
    'At most one gentle reminder a day when something genuine awaits.': (
      'जब कोई वास्तविक साधना शेष हो, तब दिन में अधिकतम एक शान्त स्मरण।',
      'जब कुनै वास्तविक साधना बाँकी हुन्छ, तब दिनमा बढीमा एक शान्त स्मरण।',
    ),
    'Minimal': ('न्यूनतम', 'न्यूनतम'),
    'Calm': ('शान्त', 'शान्त'),
    'Daily': ('दैनिक', 'दैनिक'),
    'Preferred Time': ('अनुकूल समय', 'अनुकूल समय'),
    'Varied Rhythm': ('सहज विविध', 'सहज विविध'),
    'Morning Dawn': ('प्रातःकाल', 'प्रातःकाल'),
    'Midday Pause': ('मध्याह्न विराम', 'मध्याह्न विश्राम'),
    'Evening Dusk': ('सायंकाल', 'सायंकाल'),
    'Quiet Hours': ('मौन अवधि', 'मौन अवधि'),
    'Reminders will never arrive during your rest hours.': (
      'आपके विश्राम के समय कोई स्मरण-सूचना नहीं आएगी।',
      'तपाईंको विश्रामको समयमा कुनै पनि सूचना आउने छैन।',
    ),
    'Starts': ('प्रारम्भ', 'सुरु'),
    'Ends': ('समाप्ति', 'अन्त्य'),
    'Save': ('सहेजें', 'बचत गर्नुहोस्'),
    'Daily Shloka Lamp': ('दैनिक श्लोक दीप', 'दैनिक श्लोक दीप'),
    'Today’s verse & brief contemplation': (
      'आज का श्लोक और संक्षिप्त मनन',
      'आजको श्लोक र संक्षिप्त मनन',
    ),
    'Unfinished Scripture Thread': (
      'अपूर्ण शास्त्र पठन-सूत्र',
      'अधुरो शास्त्र पठन-क्रम',
    ),
    'Gentle nudge to resume a paused verse': (
      'रुके हुए श्लोक को आगे पढ़ने का विनम्र संकेत',
      'रोकिएको श्लोक अघि पढ्ने विनम्र संकेत',
    ),
    'Sādhana, Streak & Saṅkalpa': (
      'साधना, निरन्तरता एवं सङ्कल्प',
      'साधना, निरन्तरता र सङ्कल्प',
    ),
    'Active flame protection & evening practice': (
      'दैनिक ज्योति रक्षा और सन्ध्या साधना',
      'दैनिक ज्योति रक्षा र सन्ध्या साधना',
    ),
    'Daily Quiz & Vedānta Insights': (
      'दैनिक प्रश्नोत्तरी एवं वेदान्त बोध',
      'दैनिक प्रश्नोत्तरी र वेदान्त बोध',
    ),
    'Occasional analogies & 3-question quiz': (
      'कदाचित् दृष्टान्त और ३-प्रश्नीय विवेक-परीक्षण',
      'कहिलेकाहीँ दृष्टान्त र ३-प्रश्नीय विवेक-परीक्षण',
    ),
    'Next gentle cue': ('अगला शान्त संकेत', 'अर्को शान्त संकेत'),
    'Resting quietly — no pending cue right now.': (
      'अभी शान्त विश्राम — कोई लंबित संकेत नहीं।',
      'अहिले शान्त विश्राम — कुनै संकेत बाँकी छैन।',
    ),
    'Preview': ('पूर्वावलोकन', 'पूर्वावलोकन'),
    'System notifications are turned off for ĀtmaDīpa.': (
      'आत्मदीप के लिए सिस्टम सूचनाएँ बंद हैं।',
      'आत्मदीपका लागि सिस्टम सूचनाहरू बन्द छन्।',
    ),
    'Allow': ('अनुमति दें', 'अनुमति दिनुहोस्'),
    'Enable notifications in system settings to receive reminders.': (
      'स्मरण पाने के लिए सिस्टम सेटिंग्स में सूचनाएँ चालू करें।',
      'स्मरण पाउन सिस्टम सेटिङमा सूचनाहरू सक्रिय गर्नुहोस्।',
    ),
    'A gentle reminder was sent to your notification panel.': (
      'आपके सूचना पटल पर एक शान्त स्मरण भेजा गया।',
      'तपाईंको सूचना प्यानलमा एक शान्त स्मरण पठाइयो।',
    ),
    'Notification permission is off in system settings.': (
      'सिस्टम सेटिंग्स में सूचना अनुमति बंद है।',
      'सिस्टम सेटिङमा सूचना अनुमति बन्द छ।',
    ),
    'Tomorrow': ('कल', 'भोलि'),
    'Monday': ('सोमवार', 'सोमबार'),
    'Tuesday': ('मंगलवार', 'मङ्गलबार'),
    'Wednesday': ('बुधवार', 'बुधबार'),
    'Thursday': ('गुरुवार', 'बिहीबार'),
    'Friday': ('शुक्रवार', 'शुक्रबार'),
    'Saturday': ('शनिवार', 'शनिबार'),
    'Sunday': ('रविवार', 'आइतबार'),
    'Reminders': ('स्मरण', 'सम्झनाहरू'),
    'A little encouragement, on your terms.': (
      'आपकी शर्तों पर, एक सौम्य प्रेरणा।',
      'तपाईंको आफ्नै गतिमा, एक शान्त प्रेरणा।',
    ),
    'Sacred contemplation, on your terms.': (
      'आपकी शर्तों पर, नित्य आत्म-चिन्तन।',
      'तपाईंको आफ्नै गतिमा, नित्य आत्म-चिन्तन।',
    ),
    'On your device': ('आपके उपकरण पर', 'तपाईंको उपकरणमा'),
    'Enabled — reminders can arrive while ĀtmaDīpa is closed.': (
      'सक्रिय — आत्मदीप बन्द रहने पर भी स्मरण प्राप्त हो सकते हैं।',
      'सक्रिय — आत्मदीप बन्द रहँदा पनि सम्झनाहरू आउन सक्छन्।',
    ),
    'Enable device notifications': (
      'उपकरण सूचनाएं सक्रिय करें',
      'उपकरण सूचनाहरू सक्रिय गर्नुहोस्',
    ),
    'Device notifications active': (
      'उपकरण सूचनाएं सक्रिय हैं',
      'उपकरण सूचनाहरू सक्रिय छन्',
    ),
    'Send test notification': (
      'परीक्षण सूचना भेजें',
      'परीक्षण सूचना पठाउनुहोस्',
    ),
    'Device notifications': ('उपकरण सूचनाएं', 'उपकरण सूचनाहरू'),
    'Dawn contemplation': ('प्रातःकालीन मनन', 'बिहानी मनन'),
    'Around 6:30 AM daily': (
      'प्रतिदिन प्रातः लगभग ६:३० बजे',
      'दैनिक बिहान करिब ६:३० बजे',
    ),
    'Midday Vedānta pause': (
      'मध्याह्न वेदान्त विराम',
      'मध्याह्न वेदान्त विराम',
    ),
    'Around 12:30 PM and 2:00 PM daily': (
      'प्रतिदिन दोपहर लगभग १२:३० एवं २:०० बजे',
      'दैनिक दिउँसो करिब १२:३० र २:०० बजे',
    ),
    'Evening Sādhana': ('सन्ध्या साधना', 'सन्ध्या साधना'),
    'Around 6:30 PM and 8:00 PM daily': (
      'प्रतिदिन सायंकाल लगभग ६:३० एवं ८:०० बजे',
      'दैनिक साँझ करिब ६:३० र ८:०० बजे',
    ),
    'Weekly review': ('साप्ताहिक समीक्षा', 'साप्ताहिक समीक्षा'),
    'Sundays around 6:00 PM': (
      'रविवार सायंकाल लगभग ६:०० बजे',
      'आइतबार साँझ करिब ६:०० बजे',
    ),
    'Sundays around 6 PM': (
      'रविवार सायंकाल लगभग ६:०० बजे',
      'आइतबार साँझ करिब ६:०० बजे',
    ),
    'Smart nudges': ('स्मार्ट सौम्य संकेत', 'स्मार्ट सौम्य संकेत'),
    'Two varied, gentle check-ins each day between 9 AM and 7 PM': (
      'प्रतिदिन प्रातः ९ से सायं ७ के मध्य दो स्वाभाविक स्मरण',
      'दैनिक बिहान ९ देखि साँझ ७ बीच दुई स्वाभाविक स्मरण',
    ),
    'Milestone celebrations': ('उपलब्धि उत्सव', 'माइलस्टोन उत्सव'),
    'A quiet cue when you earn a milestone or streak is at risk': (
      'उपलब्धि प्राप्त होने या दीप की रक्षा हेतु शान्त संकेत',
      'माइलस्टोन प्राप्त हुँदा वा दीपको सुरक्षाका लागि शान्त संकेत',
    ),
    'A compliment when you earn a new milestone': (
      'जब आप नई उपलब्धि प्राप्त करते हैं तब एक सम्मान',
      'जब तपाईं नयाँ माइलस्टोन प्राप्त गर्नुहुन्छ तब एक सम्मान',
    ),
    'quiet_hours_label': ('शान्त पहर', 'शान्त समय'),
    '9 PM–8 AM; sacred silence, reminders wait until morning': (
      'रात्रि ९ से प्रातः ८; शान्त काल, स्मरण प्रातःकाल तक प्रतीक्षा करेंगे',
      'राति ९ देखि बिहान ८; शान्त समय, सम्झनाहरू बिहानसम्म पर्खनेछन्',
    ),
    '9 PM–8 AM; celebrations wait until morning': (
      'रात्रि ९ से प्रातः ८; उत्सव प्रातःकाल तक प्रतीक्षा करेंगे',
      'राति ९ देखि बिहान ८; उत्सव बिहानसम्म पर्खनेछन्',
    ),
    'Reminders & Notifications': ('स्मरण एवं सूचनाएं', 'सम्झना तथा सूचनाहरू'),
    'Notifications': ('सूचनाएं', 'सूचनाहरू'),
    'Notification settings': ('सूचना सेटिंग्स', 'सूचना सेटिङहरू'),
    'No recent notifications': (
      'कोई हालिया सूचना नहीं',
      'हालका कुनै सूचना छैनन्',
    ),
    'Grantha Vaani': ('ग्रन्थ-वाणी', 'ग्रन्थ-वाणी'),
    'Book Reading': ('पुस्तक पाठ', 'पुस्तक पाठ'),
    'Listen to Shlokas': ('श्लोक सुनें', 'श्लोक सुन्नुहोस्'),
    'Shloka': ('श्लोक', 'श्लोक'),
    'Verse Reading': ('श्लोक पाठ', 'श्लोक पाठ'),
    'Quick Read': ('सरल पाठ', 'सरल पाठ'),
    'Previous chapter': ('पिछला अध्याय', 'अघिल्लो अध्याय'),
    'Next chapter': ('अगला अध्याय', 'अर्को अध्याय'),
    'Continue to Chapter': ('अगले अध्याय पर जाएँ', 'अर्को अध्यायमा जानुहोस्'),
    'Listen to Grantha Vaani': ('ग्रन्थ-वाणी सुनें', 'ग्रन्थ-वाणी सुन्नुहोस्'),
    'Start Listening': ('श्रवण आरम्भ करें', 'श्रवण आरम्भ गर्नुहोस्'),
    'Listening · Pause': ('श्रवण सक्रिय · विराम', 'श्रवण सक्रिय · विराम'),
    'Listening Timer': ('श्रवण समय-सीमा', 'श्रवण समय-सीमा'),
    'Number of Shlokas': ('श्लोक संख्या', 'श्लोक संख्या'),
    'Voice, Pace & Tanpura': ('स्वर, गति एवं तानपूरा', 'स्वर, गति र तानपुरा'),
    'Pause Between Shlokas': (
      'श्लोकों के मध्य विराम',
      'श्लोकहरू बीचको विश्राम',
    ),
    'Meaning & Language': ('अर्थ एवं भाषा', 'अर्थ र भाषा'),
    'Until Scripture Ends': ('ग्रन्थ समाप्ति तक', 'ग्रन्थ समाप्त नभएसम्म'),
    'All Shlokas': ('सभी श्लोक', 'सबै श्लोक'),
    'Timer': ('समय', 'समय'),
    'Shlokas': ('श्लोक', 'श्लोक'),
    'Preparing...': ('प्रस्तुत हो रहा है...', 'तयार हुँदैछ...'),
    'Chanting': ('पाठ सक्रिय', 'पाठ सक्रिय'),
    'Grantha Vaani settings': ('ग्रन्थ-वाणी सेटिंग्स', 'ग्रन्थ-वाणी सेटिङ्स'),
    'Show Meaning As It Is': (
      'यथार्थ भावार्थ दिखाएँ',
      'यथार्थ भावार्थ देखाउनुहोस्',
    ),
    'Off (Continuous)': ('बन्द (निरन्तर)', 'बन्द (निरन्तर)'),
    'Custom duration': ('स्वनिर्धारित अवधि', 'आफूले चाहेको समय'),
    'Custom shloka count': (
      'स्वनिर्धारित श्लोक संख्या',
      'आफूले चाहेको श्लोक संख्या',
    ),
    'Stop chanting gracefully when the timer finishes.': (
      'समय समाप्त होने पर शान्त भाव से पाठ रुक जाएगा।',
      'समय समाप्त भएपछि शान्त रूपमा पाठ रोकिनेछ।',
    ),
    'Chant a set number of shlokas starting from the active verse.': (
      'सक्रिय श्लोक से आरम्भ कर निर्धारित संख्या में श्लोक सुनें।',
      'सक्रिय श्लोकबाट सुरु गरी तोकिएको संख्यामा श्लोक सुन्नुहोस्।',
    ),
    'Silent breathing space while Tanpura continues before the next verse.': (
      'अगले श्लोक से पहले तानपूरा के साथ शान्त विश्राम।',
      'अर्को श्लोकअघि तानपुराका साथ शान्त विश्राम।',
    ),
    'Listening timer completed': (
      'श्रवण समय-सीमा पूर्ण हुई',
      'श्रवण समय-सीमा पूरा भयो',
    ),
    'Streaks & milestones': (
      'निरन्तरता और उपलब्धियाँ',
      'निरन्तरता र उपलब्धिहरू',
    ),
    "Today's Sankalpa": ('आज का संकल्प', 'आजको सङ्कल्प'),
    "Today's Triad": ('आज का संकल्प त्रय', 'आजको सङ्कल्प त्रय'),
    'Completed Today': ('आज पूर्ण हुआ', 'आज पूरा भयो'),
    'Renews in': ('नया संकल्प:', 'नयाँ सङ्कल्प:'),
    'Complete all 3 for +{n} bonus': (
      'तीनों पूर्ण करने पर +{n} बोनस',
      'तीनवटै पूरा गर्दा +{n} बोनस',
    ),
    'Begin': ('आरम्भ करें', 'सुरु गर्नुहोस्'),
    'Easy': ('सरल', 'सरल'),
    'Medium': ('मध्यम', 'मध्यम'),
    'Hard': ('गहन', 'गहिरो'),
    'Reading': ('स्वाध्याय', 'स्वाध्याय'),
    'Inner State': ('मनःस्थिति', 'मनस्थिति'),
    'Quiz': ('प्रश्नोत्तरी', 'प्रश्नोत्तरी'),
    'Holistic': ('समग्र साधना', 'समग्र साधना'),
    'Passages': ('अंश', 'अंश'),
    'Chant': ('मन्त्र', 'मन्त्र'),
    'Chants': ('मन्त्र', 'मन्त्र'),
    'Contemplation': ('मनन', 'मनन'),
    'Contemplations': ('मनन', 'मनन'),
    'Inquiry': ('जिज्ञासा', 'जिज्ञासा'),
    'Studies': ('अध्ययन', 'अध्ययन'),
    'Reflections': ('मनन', 'मनन'),
    'Sadhanas': ('साधना', 'साधना'),
    'Practices': ('अभ्यास', 'अभ्यास'),
    'Post': ('विचार', 'पोस्ट'),
    'Reply': ('उत्तर', 'उत्तर'),
    'Replies': ('उत्तर', 'उत्तर'),
    'Go to chapter': ('अध्याय पर जाएँ', 'अध्यायमा जानुहोस्'),
    'Reading Text Size': ('पाठ का आकार', 'पढ्ने अक्षरको आकार'),
    'Adjusts book text and embedded shlokas.': (
      'पुस्तक के पाठ और श्लोकों का आकार बदलता है।',
      'पुस्तकको पाठ र श्लोकको आकार समायोजन गर्दछ।',
    ),
    'Filter chapters': ('अध्याय खोजें', 'अध्याय खोज्नुहोस्'),
    'Share Chapter': ('अध्याय साझा करें', 'अध्याय साझा गर्नुहोस्'),
    'Bring this chapter into daily life': (
      'इस अध्याय को दैनिक जीवन में उतारें',
      'यस अध्यायलाई दैनिक जीवनमा लागू गर्नुहोस्',
    ),
    'Moral & Takeaway': ('नीति और सार', 'नैतिक शिक्षा र सार'),
    'Phalaśruti': ('फलश्रुति', 'फलश्रुति'),
    'Record your personal reflections, insights, or contemplation on this chapter.':
        (
          'इस अध्याय पर अपने व्यक्तिगत विचार, अनुभव या मनन लिखें।',
          'यस अध्यायमा आफ्ना व्यक्तिगत चिन्तन, अनुभव वा मनन लेख्नुहोस्।',
        ),
    'Write your personal reflection, insight, or inquiry on this chapter…': (
      'इस अध्याय पर अपना व्यक्तिगत विचार या जिज्ञासा लिखें…',
      'यस अध्यायमा आफ्नो व्यक्तिगत चिन्तन वा जिज्ञासा लेख्नुहोस्…',
    ),
    'Are you sure you want to remove your note on this chapter?': (
      'क्या आप वाकई इस अध्याय पर अपनी टिप्पणी हटाना चाहते हैं?',
      'के तपाईं साँच्चै यस अध्यायको नोट हटाउन चाहनुहुन्छ?',
    ),
    'Tap to open': ('खोलने के लिए टैप करें', 'खोल्न ट्याप गर्नुहोस्'),
    'Pause chant': ('पाठ विराम करें', 'पाठ रोक्नुहोस्'),
    'Resume chant': ('पाठ जारी रखें', 'पाठ जारी राख्नुहोस्'),
    'Go to source': ('मूल पृष्ठ पर जाएँ', 'मूल पृष्ठमा जानुहोस्'),
    'Paused': ('विराम', 'रोकिएको'),
    'Collapse': ('समेटें', 'सानो पार्नुहोस्'),
    // Profile & Settings
    'Your spiritual sadhana, Dipa offerings, and progress are saved in your account. You can sign in anytime.':
        (
          'आपकी आध्यात्मिक साधना, दीप अर्पण और प्रगति आपके खाते में सहेजे जाते हैं। आप कभी भी साइन इन कर सकते हैं।',
          'तपाईंको आध्यात्मिक साधना, दीप अर्पण र प्रगति तपाईंको खातामा सुरक्षित हुन्छ। तपाईं जतिबेला पनि साइन इन गर्न सक्नुहुन्छ।',
        ),
    'Version 1.0.0 · Vedānta Study Sanctuary': (
      'संस्करण 1.0.0 · वेदान्त अध्ययन आश्रम',
      'संस्करण १.०.० · वेदान्त अध्ययन आश्रम',
    ),
    'Mission & Heritage': ('उद्देश्य और परंपरा', 'उद्देश्य र परम्परा'),
    'Scriptural canon & offline design': (
      'शास्त्र संग्रह और ऑफ़लाइन डिज़ाइन',
      'शास्त्र संग्रह र अफलाइन डिजाइन',
    ),
    'Data protection & AI privacy': (
      'डेटा सुरक्षा और AI गोपनीयता',
      'डेटा सुरक्षा र AI गोपनीयता',
    ),
    'Contemplative study & AI guidelines': (
      'मनन अध्ययन और AI दिशानिर्देश',
      'मनन अध्ययन र AI दिशानिर्देश',
    ),
    'saved': ('सहेजे गए', 'सुरक्षित'),
    'notes': ('टिप्पणियाँ', 'नोटहरू'),
    'Cloud account': ('क्लाउड खाता', 'क्लाउड खाता'),
    'Managed': ('प्रबंधित', 'व्यवस्थित'),
    'Custom Key': ('कस्टम कुंजी', 'कस्टम कुञ्जी'),
    'Change Photo or Emblem': (
      'फ़ोटो या प्रतीक बदलें',
      'फोटो वा प्रतीक परिवर्तन गर्नुहोस्',
    ),
    'Male': ('पुरुष', 'पुरुष'),
    'Female': ('महिला', 'महिला'),
    'Other': ('अन्य', 'अन्य'),
    'Reset to Default': ('डिफ़ॉल्ट पर रीसेट करें', 'डिफल्टमा रिसेट गर्नुहोस्'),
    'About ĀtmaDīpa': ('आत्मदीपः के बारे में', 'आत्मदीपः को बारेमा'),
    'आत्मदीपः · Version 1.0.0 (Production)': (
      'आत्मदीपः · संस्करण 1.0.0 (प्रोडक्शन)',
      'आत्मदीपः · संस्करण १.०.० (प्रोडक्सन)',
    ),
    'Effective Date: October 2026 · Zero-Ad & Private by Design': (
      'प्रभावी तिथि: अक्टूबर 2026 · विज्ञापन-रहित एवं गोपनीय',
      'लागू मिति: अक्टोबर २०२६ · विज्ञापन-रहित र गोपनीय',
    ),
    'Guidelines for Contemplative Study & Deployment': (
      'मनन अध्ययन एवं उपयोग हेतु दिशानिर्देश',
      'मनन अध्ययन र प्रयोगका लागि दिशानिर्देश',
    ),
    'Meaning, commentary, and word-by-word breakdown.': (
      'अर्थ, भाष्य और शब्द-दर-शब्द विश्लेषण।',
      'अर्थ, भाष्य र शब्द-शब्दको विश्लेषण।',
    ),
    'Reorder and toggle verse sections': (
      'श्लोक अनुभागों का क्रम बदलें और चालू/बंद करें',
      'श्लोक खण्डहरूको क्रम मिलाउनुहोस् र खोल्नुहोस्/बन्द गर्नुहोस्',
    ),
    'Bookmarks, notes, and profile data are private to your account and never shared.':
        (
          'बुकमार्क, टिप्पणियाँ और प्रोफ़ाइल डेटा आपके खाते तक ही सीमित हैं और कभी साझा नहीं किए जाते।',
          'बुकमार्क, नोटहरू र प्रोफाइल डेटा तपाईंको खातामा मात्र सीमित छन् र कहिल्यै साझा गरिँदैनन्।',
        ),
    'Reset Profile Details': (
      'प्रोफ़ाइल विवरण रीसेट करें',
      'प्रोफाइल विवरण रिसेट गर्नुहोस्',
    ),
    'Reset seeker title, intent, avatar, age, and occupation.': (
      'साधक उपाधि, उद्देश्य, अवतार, आयु और व्यवसाय रीसेट करें।',
      'साधक उपाधि, उद्देश्य, अवतार, उमेर र पेशा रिसेट गर्नुहोस्।',
    ),
    'Remove active reading positions and personal verse notes.': (
      'सक्रिय पठन स्थान और व्यक्तिगत श्लोक टिप्पणियाँ हटाएँ।',
      'सक्रिय पठन स्थान र व्यक्तिगत श्लोक नोटहरू हटाउनुहोस्।',
    ),
    'Interface display language on this device.': (
      'इस डिवाइस पर इंटरफ़ेस की भाषा।',
      'यस डिभाइसमा इन्टरफेसको भाषा।',
    ),
    'Date & Calendar System': (
      'तिथि और पंचांग प्रणाली',
      'मिति र पात्रो प्रणाली',
    ),
    'Bikram Sambat (Nepali) or Gregorian (English) dates.': (
      'विक्रम संवत् (नेपाली) या ग्रेगोरियन (अंग्रेजी) तिथियाँ।',
      'विक्रम संवत् (नेपाली) वा ग्रेगोरियन (अंग्रेजी) मिति।',
    ),
    'नेपाली (वि.सं.)': ('नेपाली (वि.सं.)', 'नेपाली (वि.सं.)'),
    'English (A.D.)': ('अंग्रेजी (ई.)', 'अंग्रेजी (ई.सं.)'),
    'Prevent display sleep while reading on this device.': (
      'इस डिवाइस पर पढ़ते समय स्क्रीन को बंद होने से रोकें।',
      'यस डिभाइसमा पढ्दा स्क्रिन निभ्न नदिनुहोस्।',
    ),
    'Reset theme, font, verse layout, and chanting defaults.': (
      'थीम, फ़ॉन्ट, श्लोक लेआउट और पाठ डिफ़ॉल्ट रीसेट करें।',
      'थिम, फन्ट, श्लोक लेआउट र पाठ डिफल्ट रिसेट गर्नुहोस्।',
    ),
    'Revisit the welcome introduction on this device.': (
      'इस डिवाइस पर स्वागत परिचय फिर से देखें।',
      'यस डिभाइसमा स्वागत परिचय पुनः हेर्नुहोस्।',
    ),
    'Profile Picture & Emblem': (
      'प्रोफ़ाइल चित्र और प्रतीक',
      'प्रोफाइल फोटो र प्रतीक',
    ),
    'Sacred Emblems': ('पवित्र प्रतीक', 'पवित्र प्रतीकहरू'),
    // Other screens & widgets
    'Dismiss': ('बंद करें', 'बन्द गर्नुहोस्'),
    'Filter chapters or words': (
      'अध्याय या शब्द फ़िल्टर करें',
      'अध्याय वा शब्द फिल्टर गर्नुहोस्',
    ),
    'Bookmark': ('बुकमार्क', 'बुकमार्क'),
    'Section': ('अनुभाग', 'खण्ड'),
    'Please sign in to offer or receive Dipas.': (
      'दीप अर्पण करने या प्राप्त करने के लिए कृपया साइन इन करें।',
      'दीप अर्पण गर्न वा प्राप्त गर्न कृपया साइन इन गर्नुहोस्।',
    ),
    'Have an invite code?': (
      'क्या आपके पास आमंत्रण कोड है?',
      'के तपाईंसँग निमन्त्रणा कोड छ?',
    ),
    'Bonus Activities': ('बोनस गतिविधियाँ', 'बोनस गतिविधिहरू'),
    'Chapters': ('अध्याय', 'अध्यायहरू'),
    'Vedantic Explanation (Optional)': (
      'वेदान्तिक व्याख्या (वैकल्पिक)',
      'वेदान्तिक व्याख्या (वैकल्पिक)',
    ),
    'Reflect on the inner symbol of this story through Self-awareness and ask Acharya for a Vedantic insight.':
        (
          'आत्म-बोध के माध्यम से इस कथा के आंतरिक प्रतीक पर चिंतन करें और वेदान्तिक दृष्टि के लिए आचार्य से पूछें।',
          'आत्म-बोध मार्फत यस कथाको आन्तरिक प्रतीकमा चिन्तन गर्नुहोस् र वेदान्तिक दृष्टिका लागि आचार्यसँग सोध्नुहोस्।',
        ),
    'Ch.': ('अ.', 'अ.'),
    'Prev Ch.': ('पिछला अ.', 'अघिल्लो अ.'),
    'Next Ch.': ('अगला अ.', 'अर्को अ.'),
    'Finishing…': ('समाप्त हो रहा है…', 'समाप्त हुँदैछ…'),
    'Waits for the current verse to finish when the timer ends.': (
      'टाइमर समाप्त होने पर वर्तमान श्लोक के पूरा होने की प्रतीक्षा करता है।',
      'टाइमर सकिँदा हालको श्लोक पूरा नहुन्जेल पर्खन्छ।',
    ),
    'Display translation alongside Mūla Sanskritam in each box.': (
      'प्रत्येक बॉक्स में मूल संस्कृत के साथ अनुवाद दिखाएँ।',
      'प्रत्येक बाकसमा मूल संस्कृतसँगै अनुवाद देखाउनुहोस्।',
    ),
    "Today's Shloka": ('आज का श्लोक', 'आजको श्लोक'),
    'Random Shloka from Sacred Pool': (
      'पवित्र संग्रह से यादृच्छिक श्लोक',
      'पवित्र संग्रहबाट अनियमित श्लोक',
    ),
    'Another Random Shloka': ('एक अन्य श्लोक', 'अर्को अनियमित श्लोक'),
    '3-Step Guide': ('3-चरणीय मार्गदर्शन', '३-चरणीय मार्गदर्शन'),
    'Tap the star on any scripture to add it to your favourites.': (
      'किसी भी शास्त्र को पसंदीदा में जोड़ने के लिए तारे पर टैप करें।',
      'कुनै पनि शास्त्रलाई मनपर्नेमा थप्न तारामा ट्याप गर्नुहोस्।',
    ),
    'Reset filters': ('फ़िल्टर रीसेट करें', 'फिल्टर रिसेट गर्नुहोस्'),
    'steps': ('चरण', 'चरणहरू'),
    'sections': ('अनुभाग', 'खण्डहरू'),
    'Book reading': ('पुस्तक पठन', 'पुस्तक पठन'),
    'e.g. Student, Professional, Educator': (
      'उदा. विद्यार्थी, पेशेवर, शिक्षक',
      'जस्तै: विद्यार्थी, पेशेवर, शिक्षक',
    ),
    'Opening the sacred library...': (
      'पवित्र ग्रंथालय खुल रहा है...',
      'पवित्र ग्रन्थालय खुल्दैछ...',
    ),
    'Offline mode detected. Cached scriptures are ready to read without internet.':
        (
          'ऑफ़लाइन मोड सक्रिय। सहेजे गए शास्त्र बिना इंटरनेट के पढ़ने के लिए तैयार हैं।',
          'अफलाइन मोड सक्रिय। सुरक्षित शास्त्रहरू इन्टरनेट बिना नै पढ्न तयार छन्।',
        ),
    'Internet connection is required on first launch to download the sacred scripture library to your device.':
        (
          'पहली बार प्रारंभ करने पर पवित्र शास्त्र संग्रह डाउनलोड करने के लिए इंटरनेट आवश्यक है।',
          'पहिलो पटक सुरु गर्दा पवित्र शास्त्र संग्रह डाउनलोड गर्न इन्टरनेट आवश्यक छ।',
        ),
    'Edit': ('संपादित करें', 'सम्पादन गर्नुहोस्'),
    'Remove': ('हटाएँ', 'हटाउनुहोस्'),
    'Discover another term': ('कोई अन्य शब्द खोजें', 'अर्को शब्द खोज्नुहोस्'),
    'Try: atman, maya, moksha, आत्मन्...': (
      'प्रयास करें: atman, maya, moksha, आत्मन्...',
      'प्रयास गर्नुहोस्: atman, maya, moksha, आत्मन्...',
    ),
    'Word of Contemplation': ('मनन का शब्द', 'मननको शब्द'),
    'Next term': ('अगला शब्द', 'अर्को शब्द'),
    'Report AI response': (
      'AI उत्तर की रिपोर्ट करें',
      'AI उत्तरको रिपोर्ट गर्नुहोस्',
    ),
    'Help us keep Acharya-AI safe, accurate, and grounded in scripture.': (
      'आचार्य-AI को सुरक्षित, सटीक और शास्त्र-सम्मत बनाए रखने में हमारी सहायता करें।',
      'आचार्य-AI लाई सुरक्षित, सटीक र शास्त्र-सम्मत राख्न हामीलाई मद्दत गर्नुहोस्।',
    ),
    'Immediate Support Available': (
      'तत्काल सहायता उपलब्ध है',
      'तत्काल सहायता उपलब्ध छ',
    ),
    'Copy link': ('लिंक कॉपी करें', 'लिङ्क कपी गर्नुहोस्'),
    'Find a Helpline': ('हेल्पलाइन खोजें', 'हेल्पलाइन खोज्नुहोस्'),
    'AI-generated spiritual reflection · Not medical or mental health advice': (
      'AI-जनित आध्यात्मिक चिन्तन · चिकित्सा या मानसिक स्वास्थ्य सलाह नहीं',
      'AI-जनित आध्यात्मिक चिन्तन · चिकित्सा वा मानसिक स्वास्थ्य सल्लाह होइन',
    ),
    'Report response': ('उत्तर की रिपोर्ट करें', 'उत्तरको रिपोर्ट गर्नुहोस्'),
    'Top Up +50 Dīpti': ('+50 दीप्ति जोड़ें', '+५० दीप्ति थप्नुहोस्'),
    'Reset to 50': ('50 पर रीसेट करें', '५० मा रिसेट गर्नुहोस्'),
    'Save Managed Key': (
      'प्रबंधित कुंजी सहेजें',
      'व्यवस्थित कुञ्जी सुरक्षित गर्नुहोस्',
    ),
    'Milestones & Streaks: In future updates, seekers can earn Dīpti through Nitya Sadhana streaks and verse completions.':
        (
          'मील के पत्थर और स्ट्रीक: आगामी अपडेट में साधक नित्य साधना और श्लोक पूर्ण करके दीप्ति अर्जित कर सकेंगे।',
          'कोसेढुङ्गा र निरन्तरता: आगामी अपडेटमा साधकहरूले नित्य साधना र श्लोक पूरा गरेर दीप्ति आर्जन गर्न सक्नेछन्।',
        ),
    'AI Models': ('AI मॉडल', 'AI मोडेलहरू'),
    'Test connection sends a small request to verify your API key and model access.':
        (
          'कनेक्शन परीक्षण आपकी API कुंजी और मॉडल पहुँच की पुष्टि के लिए एक छोटा अनुरोध भेजता है।',
          'जडान परीक्षणले तपाईंको API कुञ्जी र मोडेल पहुँच प्रमाणित गर्न सानो अनुरोध पठाउँछ।',
        ),
    'Initial catalog checked 19 October 2026. Free tiers have limits; pricing and availability are set by each provider.':
        (
          'प्रारंभिक सूची 19 अक्टूबर 2026 को जाँची गई। निःशुल्क स्तरों की सीमाएँ हैं; मूल्य और उपलब्धता प्रत्येक प्रदाता द्वारा तय की जाती हैं।',
          'प्रारम्भिक सूची १९ अक्टोबर २०२६ मा जाँचिएको। निःशुल्क स्तरका सीमाहरू छन्; मूल्य र उपलब्धता प्रत्येक प्रदाताले निर्धारण गर्छन्।',
        ),
    'Chanting... · Stop': (
      'पाठ हो रहा है... · रोकें',
      'पाठ हुँदैछ... · रोक्नुहोस्',
    ),
    'Claim': ('प्राप्त करें', 'दाबी गर्नुहोस्'),
    "Today's Practice": ('आज का अभ्यास', 'आजको अभ्यास'),
    'Clear all notifications': ('सभी सूचनाएँ हटाएँ', 'सबै सूचनाहरू हटाउनुहोस्'),
    'Sign in': ('साइन इन करें', 'साइन इन गर्नुहोस्'),
    'Personal Reflection': ('व्यक्तिगत मनन', 'व्यक्तिगत चिन्तन'),
    'Private reflection synced to your cloud account': (
      'निजी मनन आपके क्लाउड खाते में सिंक किया गया',
      'निजी चिन्तन तपाईंको क्लाउड खातामा सिंक गरिएको छ',
    ),
    'Could not save note to cloud. Please check your connection.': (
      'क्लाउड में टिप्पणी सहेजी नहीं जा सकी। कृपया अपना इंटरनेट जांचें।',
      'क्लाउडमा नोट सुरक्षित गर्न सकिएन। कृपया इन्टरनेट जडान जाँच गर्नुहोस्।',
    ),
  };
}
