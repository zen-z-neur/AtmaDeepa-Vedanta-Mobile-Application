import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/ui_components.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ScriptureCategory normalization', () {
    test('normalizes category variations from database', () {
      expect(
        ScriptureCategory.fromCode('UPANISHADS'),
        ScriptureCategory.upanishads,
      );
      expect(
        ScriptureCategory.fromCode('upanishads'),
        ScriptureCategory.upanishads,
      );
      expect(
        ScriptureCategory.fromCode('UPANISHAD'),
        ScriptureCategory.upanishads,
      );
      expect(ScriptureCategory.fromCode('SRUTI'), ScriptureCategory.upanishads);
      expect(ScriptureCategory.fromCode('GITA'), ScriptureCategory.gita);
      expect(
        ScriptureCategory.fromCode('BHAGAVAD_GITA'),
        ScriptureCategory.gita,
      );
      expect(
        ScriptureCategory.fromCode('BRAHMA_SUTRAS'),
        ScriptureCategory.sutras,
      );
      expect(ScriptureCategory.fromCode('NYAYA'), ScriptureCategory.sutras);
      expect(
        ScriptureCategory.fromCode('PRAKARANA_GRANTHAS'),
        ScriptureCategory.prakarana,
      );
      expect(
        ScriptureCategory.fromCode('PRAKARANA'),
        ScriptureCategory.prakarana,
      );
      expect(
        ScriptureCategory.fromCode('PURANAS_VRATA'),
        ScriptureCategory.puranas,
      );
      expect(
        ScriptureCategory.fromCode(
          'CUSTOM_HERITAGE_CAT',
          realmHint: ScriptureRealm.sacredHeritage,
        ).isCoreVedanta,
        isFalse,
      );
      final swasthani = Scripture({
        'id': 'swasthani_brata_katha',
        'titleEnglish': 'Swasthani Brata Katha',
        'category': 'PURANAS_VRATA',
        'realm': 'SACRED_HERITAGE',
      });
      expect(swasthani.isCoreVedanta, isFalse);
      expect(swasthani.categoryGroupCode, 'PURANAS_VRATA');
    });
  });

  group('Catalog database scripture merging and listing', () {
    test('merges new Upanishad scripture like kapil and lists under Upanishads category', () {
      final catalog = LocalCatalog.fromJson({
        'scriptures': [
          {
            'id': 'isha',
            'title': 'Isha Upanishad',
            'sanskritTitle': 'ईशावास्योपनिषत्',
            'category': 'UPANISHADS',
            'totalChapters': 1,
            'totalVerses': 18,
          },
        ],
        'verses': [],
        'chapters': [],
      });

      expect(
        catalog.scriptures
            .where((s) => s.category == ScriptureCategory.upanishads)
            .length,
        1,
      );

      // Add newly created scripture from database
      final newScripture = Scripture({
        'id': 'kapil',
        'title': 'Kapil Upanishads',
        'sanskritTitle': 'कपिलोपनिषत्',
        'category': 'UPANISHADS',
        'description': 'A rare sacred text of Sankhya-Vedanta contemplation.',
        'totalChapters': 1,
        'totalVerses': 1,
      });

      catalog.mergeScriptures([newScripture]);

      final upanishads = catalog.scriptures
          .where((s) => s.category == ScriptureCategory.upanishads)
          .toList();
      expect(upanishads.length, 2);
      expect(upanishads.any((s) => s.id == 'kapil'), isTrue);

      final kapil = upanishads.firstWhere((s) => s.id == 'kapil');
      expect(kapil.title, 'Kapil Upanishads');
      expect(kapil.totalVerses, 1);
      expect(
        kapil.hasCoverAsset,
        isFalse,
      ); // No bundled asset exists for new scripture
    });

    test(
      'Scripture.fromJson handles missing or null numeric fields safely',
      () {
        final s = Scripture({
          'id': 'custom_text',
          'title': 'Custom Text',
          'category': 'UPANISHAD',
        });
        expect(s.totalChapters, 1);
        expect(s.totalVerses, 0);
        expect(s.hasCoverAsset, isFalse);
      },
    );
  });

  group('Passage multi-language translation extraction', () {
    test('retrieves distinct translations for Nepali, Hindi, and English', () {
      final passage = Passage({
        'id': 'kapil_1_1',
        'scriptureId': 'kapil',
        'chapterNumber': 1,
        'verseNumber': 1,
        'sanskritVerse': 'ॐ कपिलमुनये नमः। तत्त्वज्ञानं प्रवक्ष्यामि॥',
        'transliteration':
            'oṁ kapilamunaye namaḥ | tattvajñānaṁ pravakṣyāmi ||',
        'asItIsMeaning': 'Default English meaning',
        'vedanticExplanation': 'Default English commentary',
        'contemplationQuestion': 'Default English contemplation',
        'translations': {
          'ne': {
            'meaning': 'नेपाली अर्थ: ॐ कपिल मुनिलाई नमस्कार छ। अब म तत्त्वज्ञानको व्याख्या गर्नेछु।',
            'commentary':
                'नेपाली भाष्य: कपिल मुनि सांख्य दर्शनका प्रतिष्ठाता हुनुहुन्छ।',
            'contemplation': 'नेपाली निदिध्यासन: आफ्नो भित्री साक्षी स्वरूपमा स्थित हुनुहोस्।',
            'anvaya': 'नेपाली अन्वय: ॐ कपिलमुनये नमः',
            'words': [
              {
                'sanskrit': 'कपिलमुनये',
                'transliteration': 'kapilamunaye',
                'meaning': 'कपिल मुनिका लागि',
                'grammar': 'चतुर्थी एकवचन',
              },
            ],
          },
          'hi': {
            'meaning': 'हिन्दी अर्थ: ॐ कपिल मुनि को नमस्कार है। मैं तत्त्वज्ञान का वर्णन करूँगा।',
            'commentary':
                'हिन्दी भाष्य: सांख्य और वेदान्त का समन्वय यहाँ प्रकट होता है।',
            'contemplation': 'हिन्दी निदिध्यासन: साक्षी चैतन्य का ध्यान करें।',
            'anvaya': 'हिन्दी अन्वय: ॐ कपिलमुनये नमः',
            'words': [
              {
                'sanskrit': 'कपिलमुनये',
                'transliteration': 'kapilamunaye',
                'meaning': 'कपिल मुनि के लिए',
                'grammar': 'चतुर्थी विभक्ति',
              },
            ],
          },
          'en': {
            'meaning': 'English meaning: Salutations to Sage Kapila. I shall expound the knowledge of reality.',
            'commentary':
                'English commentary: Kapila is revered as the knower of truth.',
            'contemplation':
                'English contemplation: Abide in the witness consciousness.',
            'anvaya': 'English syntax: Salutations to Kapila',
          },
        },
      });

      // Test Nepali
      expect(passage.meaningFor('ne'), contains('नेपाली अर्थ'));
      expect(passage.commentaryFor('ne'), contains('नेपाली भाष्य'));
      expect(passage.contemplationFor('ne'), contains('नेपाली निदिध्यासन'));
      expect(passage.anvayaFor('ne'), contains('नेपाली अन्वय'));
      expect(passage.wordMeaningFor(0, 'ne'), 'कपिल मुनिका लागि');
      expect(passage.wordGrammarFor(0, 'ne'), 'चतुर्थी एकवचन');

      // Test Hindi
      expect(passage.meaningFor('hi'), contains('हिन्दी अर्थ'));
      expect(passage.commentaryFor('hi'), contains('हिन्दी भाष्य'));
      expect(passage.contemplationFor('hi'), contains('हिन्दी निदिध्यासन'));
      expect(passage.anvayaFor('hi'), contains('हिन्दी अन्वय'));
      expect(passage.wordMeaningFor(0, 'hi'), 'कपिल मुनि के लिए');
      expect(passage.wordGrammarFor(0, 'hi'), 'चतुर्थी विभक्ति');

      // Test English
      expect(passage.meaningFor('en'), contains('English meaning'));
      expect(passage.commentaryFor('en'), contains('English commentary'));
      expect(passage.contemplationFor('en'), contains('English contemplation'));
      expect(passage.anvayaFor('en'), contains('English syntax'));

      // Test Fallback when language is missing
      expect(passage.meaningFor('fr'), 'Default English meaning');
    });

    test(
      'updatePassage replaces existing verse with enriched translations',
      () {
        final initialRaw = {
          'id': 'gita_1_1',
          'scriptureId': 'gita',
          'chapterNumber': 1,
          'verseNumber': 1,
          'sanskritVerse': 'धर्मक्षेत्रे कुरुक्षेत्रे...',
          'asItIsMeaning': 'Old meaning',
        };

        final initialPassage = Passage(initialRaw);

        final catalog = LocalCatalog.fromJson({
          'scriptures': [],
          'verses': [initialRaw],
          'chapters': [],
        });

        final enrichedPassage = initialPassage.copyWith(
          translations: {
            'ne': {'meaning': 'नयाँ नेपाली अर्थ'},
          },
        );

        catalog.updatePassage(enrichedPassage);

        final retrieved = catalog.findPassage('gita_1_1');
        expect(retrieved, isNotNull);
        expect(retrieved!.meaningFor('ne'), 'नयाँ नेपाली अर्थ');
      },
    );
  });

  group('BookThumbnail placeholder rendering for new scriptures', () {
    testWidgets(
      'renders terracotta Vedic placeholder when cover asset is missing',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: BookThumbnail(
                assetPath: 'assets/covers/kapil.png', // Doesn't exist on disk
                width: 100,
                height: 140,
                fallbackSymbol: 'ॐ',
                fallbackTitle: 'Kapil Upanishads',
              ),
            ),
          ),
        );

        expect(find.byType(BookThumbnail), findsOneWidget);
        // Fallback symbol and title should be rendered inside the placeholder
        expect(find.text('ॐ'), findsOneWidget);
        expect(find.text('Kapil Upanishads'), findsOneWidget);
      },
    );
  });

  group('Passage strict translation extraction without English fallback', () {
    final passage = Passage({
      'id': 'test_verse_1',
      'scriptureId': 'isha',
      'chapterNumber': 1,
      'verseNumber': 1,
      'sanskritVerse': 'ईशा वास्यमिदं सर्वम्...',
      'asItIsMeaning': 'English meaning',
      'vedanticExplanation': 'English commentary',
      'contemplationQuestion': 'English contemplation',
      'anvaya': 'English anvaya',
      'translations': {
        'hi': {
          'meaning': 'हिन्दी सरलार्थ',
          // Note: no commentary, contemplation, anvaya, or words for 'hi'
        },
      },
    });

    test('returns exact language text when present', () {
      expect(passage.meaningStrict('hi'), 'हिन्दी सरलार्थ');
      expect(passage.meaningStrict('en'), 'English meaning');
    });

    test('returns empty string when translation is absent rather than English fallback', () {
      expect(passage.commentaryStrict('hi'), '');
      expect(passage.contemplationStrict('hi'), '');
      expect(passage.anvayaStrict('hi'), '');
      expect(passage.hasWordsForLanguage('hi'), isFalse);

      // Entirely missing language
      expect(passage.meaningStrict('ne'), '');
      expect(passage.commentaryStrict('ne'), '');
      expect(passage.contemplationStrict('ne'), '');
      expect(passage.anvayaStrict('ne'), '');
      expect(passage.hasWordsForLanguage('ne'), isFalse);
    });

    test('returns English strictly for en', () {
      expect(passage.meaningStrict('en'), 'English meaning');
      expect(passage.commentaryStrict('en'), 'English commentary');
      expect(passage.contemplationStrict('en'), 'English contemplation');
      expect(passage.anvayaStrict('en'), 'English anvaya');
    });
  });

  group('Scripture and Chapter titleFor language localization', () {
    final scripture = Scripture({
      'id': 'gita',
      'title': 'Bhagavad Gita',
      'sanskritTitle': 'श्रीमद्भगवद्गीता',
      'category': 'GITA',
    });

    final chapter = ChapterInfo(
      2,
      'Sankhya Yoga',
      'सांख्ययोगः',
      'Summary of chapter',
      [],
    );

    test('titleFor returns English title for English and Sanskrit title for Hindi/Nepali', () {
      expect(scripture.titleFor(AppLanguage.english), 'Bhagavad Gītā');
      expect(scripture.titleFor(AppLanguage.hindi), 'श्रीमद्भगवद्गीता');
      expect(scripture.titleFor(AppLanguage.nepali), 'श्रीमद्भगवद्गीता');

      expect(chapter.titleFor(AppLanguage.english), 'Sankhya Yoga');
      expect(chapter.titleFor(AppLanguage.hindi), 'सांख्ययोगः');
      expect(chapter.titleFor(AppLanguage.nepali), 'सांख्ययोगः');
    });
  });
}
