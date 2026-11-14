# Data, database and backend

## Actual stores and ownership

**Observed:** Room SQLite `vedanta_darshanam.db` at schema version 25 stores *copies of bundled reference content*, not bookmarks or chat (`data/db/VedantaDatabase.kt:24-77`). Kotlin object lists form the immediate reader source and seeding source (`data/repository/VedantaDataRepository.kt:1049-1150`, `data/db/ScriptureDatabaseManager.kt:109-211`). `vedanta_preferences` SharedPreferences stores user state (`data/preferences/UserPreferencesManager.kt:12-192`); `scripture_database_verification` stores seed status (`ScriptureDatabaseManager.kt:49-106`); widget preferences store cycling state (`widget/VedantaWidgetDataHelper.kt:180-252`). Generated Gemini speech WAVs live in `filesDir/chanting_audio` (`ui/audio/GeminiSpeechManager.kt:41-47`). AI chat is StateFlow memory only (`ui/viewmodel/VedantaViewModel.kt:164-190`). No account database or synchronization service is implemented. Remote AI/TTS services are optional network backends, not an app-owned content backend.

```mermaid
flowchart TD
  K[Hardcoded Kotlin corpus] --> M[In-memory repository index]
  K --> S[Seed manager]
  S --> DB[(Room SQLite v25)]
  DB --> Q[Search / dictionary / fallback reads]
  M --> UI[Reader and widgets]
  P[(SharedPreferences)] <--> VM[ViewModel]
  VM --> UI
  VM --> API[Third-party AI APIs]
  API --> WAV[Private WAV cache]
```

## Data dictionary: Room reference tables

All fields below are from `data/db/entities/*.kt`; `id` fields are text primary keys. No `ForeignKey` declarations were found, so relationships are logical only. SQL column names are the Kotlin property names. Entity conversion serializes lists as JSON text and catches malformed JSON by returning empty lists (`VerseEntity.kt:40-109`, `DictionaryEntryEntity.kt:29-60`).

| Table | Fields (Kotlin types) | Keys / indexes / relationships |
|---|---|---|
| `scriptures` | `id:String`, `titleSanskrit:String`, `titleEnglish:String`, `category:String`, `vedaOrigin:String`, `summary:String`, `centralTheme:String`, `totalVerses:Int`, `totalChapters:Int`, `badgeSymbol:String`, `authorOrRishi:String` | PK `id`; index `category`. Category enum name stored as string. |
| `chapters` | `id:String`, `scriptureId:String`, `chapterNumber:Int`, `titleSanskrit:String`, `titleEnglish:String`, `summary:String`, `verseCount:Int` | PK `id`; indexes `scriptureId`, (`scriptureId`,`chapterNumber`). Logical parent `scriptures.id`. |
| `verses` | `id:String`, `scriptureId:String`, `scriptureTitle:String`, `chapterNumber:Int`, `verseNumber:Int`, `chapterTitle:String`, `reference:String`, `sanskritVerse:String`, `transliteration:String`, `anvaya:String`, `wordBreakdownJson:String`, `asItIsMeaning:String`, `vedanticExplanation:String`, `keyConceptsJson:String`, `isMahavakya:Boolean`, `ismahavakyam:Boolean`, `mahavakyaText:String?`, `contemplationQuestion:String` | PK `id`; indexes `scriptureId`, (`scriptureId`,`chapterNumber`,`verseNumber`), `verseNumber`. Logical parent chapter/scripture. Two mahavakya flags are normalized with OR in converter. |
| `dictionary_entries` | `id:String`, `sanskritWord:String`, `transliteration:String`, `rootAndBreakdown:String`, `grammaticalCategory:String`, `literalMeaning:String`, `vedanticMeaning:String`, `classicalAnalogy:String`, `category:String`, `keyVersesJson:String` | PK `id`; indexes `category`, `sanskritWord`; `keyVersesJson` has logical verse-ID links. |

`ScriptureDao`, `ChapterDao`, `VerseDao`, `DictionaryDao` use SELECT and `@Insert(REPLACE)`, not update/delete. Verse search uses five `LIKE '%query%'` fields with `LIMIT 150`; dictionary search uses seven fields and no limit. `findByVerseNumber` filters optional chapter/scripture. There is no FTS virtual table, relation constraint, explicit transaction around all seed tables, or exportable Room schema (`data/db/dao/*.kt`, `VedantaDatabase.kt:24-77`). Seed manager compares counts, inserts in batches of 250 and only clears tables on one placeholder condition. It marks `isVerifiedClean=true` after seeding without a row-by-row proof (`ScriptureDatabaseManager.kt:145-211`).

## Preferences and files

`vedanta_preferences`: onboarding/welcome booleans; font multiplier; verse component order and visible IDs; transliteration/anvaya; bookmark ID set; last global verse/scripture and `key_last_verse_<scriptureId>`; theme; speech engine/voice/speed and keep-screen-on; AI provider/model/language and one key per provider plus legacy Gemini key (`UserPreferencesManager.kt:18-190`). Defaults include four sample bookmark IDs. API keys are plain SharedPreferences strings. There is no retention policy or export/delete-all action; settings clear bookmarks and reset some personalization (`VedantaViewModel.kt:904-930`). Audio cache is private but unbounded by count/age (`GeminiSpeechManager.kt:41,247-252`). Android backup is enabled while rules are essentially templates (`AndroidManifest.xml:11-14`, `res/xml/backup_rules.xml`, `data_extraction_rules.xml`).

## Network contracts

`VedantaAiEngine.kt:566-855` constructs JSON over HTTPS with OkHttp: Gemini `generateContent`; OpenAI-compatible chat completions for Groq, OpenRouter, DeepSeek and OpenAI; Anthropic Messages. It sends user input/history and optional verse context; errors are mapped to response messages or offline material. `GeminiSpeechManager.kt:88-187` posts text/voice/speed metadata to the Google interactions endpoint, receives base64 audio, writes WAV, plays via `MediaPlayer`. Endpoint/model availability, pricing and contract compatibility were **not** validated in a live call; provider names in `AiProvider.kt` are configuration choices, not guarantees. No login/session/auth backend or sync/conflict algorithm exists.

## Migration policy

**Recommended:** Treat reference content as immutable versioned seed data with stable IDs and provenance; store bookmarks, progress and preferences as separate user-owned records. On an in-place Android upgrade, read old SharedPreferences before altering the application ID; copy bookmarks/progress/layout/theme/TTS choices and consented API keys into the new stores. Treat Room as reconstructible only after checking its contents/IDs. Use a transaction and migration marker; validate counts, foreign references and representative text hashes, then make migration idempotent. Keep a backup of user data until acceptance; do not depend on destructive migration. For a schema and conflict policy see [Flutter architecture](08_FLUTTER_TARGET_ARCHITECTURE.md); for release handling see [migration plan](09_KOTLIN_TO_FLUTTER_MIGRATION.md).
