# Android architecture as implemented

## Build and dependency shape

**Observed:** one `:app` module; debug and release build types, no product flavors (`settings.gradle.kts`, `app/build.gradle.kts`). AGP 9.1.1, Kotlin 2.2.10, Compose BOM 2024.09.00, Room 2.7.0 are pinned in `gradle/libs.versions.toml`. Compose Material 3, lifecycle/coroutines, Room/KSP, OkHttp, Retrofit/Moshi, Firebase AI/App Check are declared; Retrofit, Firebase and Moshi do not have identified application call sites and need dependency-pruning verification. Navigation Compose, DataStore, Auth and Firestore are commented out. Release minification is disabled (`app/build.gradle.kts:44-78`).

## Components

```mermaid
flowchart LR
  A[MainActivity / Compose screens] --> V[VedantaViewModel / StateFlow]
  V --> R[In-memory VedantaDataRepository]
  V --> D[Room DAOs / VedantaDatabase]
  V --> P[SharedPreferences]
  V --> I[VedantaAiEngine / OkHttp]
  V --> T[Android TTS / GeminiSpeechManager]
  W[Six AppWidgetProviders] --> R
  W --> A
  APP[VedantaApplication] --> R
  APP --> D
  R --> C[Hardcoded Kotlin corpus]
  D --> C
```

The diagram shows a hybrid in-memory/Room read model, not a strict repository boundary. `VedantaApplication.kt:30-44` prewarms the in-memory index then seeds Room in an IO coroutine. `VedantaViewModel.kt:115-205` directly constructs preferences, speech managers, AI engine and database, so there is no DI container. `MainActivity.kt:185-667` switches screens with a `when` over `AppDestination`; navigation is a manually appended list (`VedantaViewModel.kt:256-289`), not Navigation Compose. Screen state is a single large `MutableStateFlow<VedantaUiState>`; local Compose `remember` state is also used for controls. This gives fast synchronous reader selection but couples unrelated feature state and app navigation.

## Critical sequences

```mermaid
sequenceDiagram
  participant User
  participant Activity
  participant VM
  participant Repo
  participant Prefs
  participant Room
  User->>Activity: open scripture
  Activity->>VM: openBookReader(scripture)
  VM->>Prefs: read per-scripture last ID
  VM->>Repo: find chapter/verse in index
  VM-->>Activity: StateFlow selected verse and route
  VM->>Prefs: save current IDs on IO dispatcher
  opt ID missing in index
    VM->>Room: lookup verse/chapter
    Room-->>VM: optional fallback result
  end
```

Search (`VedantaViewModel.kt:522-615`) cancels previous `Job`, waits 250 ms, queries Room, then falls back to the in-memory corpus on empty/error; results update StateFlow. AI (`VedantaViewModel.kt:958-1137`) dispatches to `VedantaAiEngine`, which calls provider endpoints with OkHttp or returns local material for selected paths. `GeminiSpeechManager.kt:50-187` checks a local WAV cache, calls remote TTS and plays through `MediaPlayer`; `SanskritSpeechManager.kt` wraps Android `TextToSpeech`.

## Lifecycle and error handling

`AndroidViewModel` owns speech managers and closes them in `onCleared` (`VedantaViewModel.kt:201-205`). App seeding scope lives for process lifetime; failure prints stack trace (`VedantaApplication.kt:36-44`). UI collects StateFlow with lifecycle awareness (`MainActivity.kt:95-109`). Some Room exceptions silently select fallback (`VedantaViewModel.kt:145-153`); AI errors become a generic chat message (`:1116-1137`). `MainActivity` handles widget intents in `onCreate` and `onNewIntent`; a pending action waits for splash completion. No scheduled worker, foreground service, broadcast notification receiver or Android deep-link URL route was found.

## Architectural friction

* Data is duplicated in hardcoded Kotlin lists, Room and JSON assets; runtime source of truth is ambiguous without checking call paths. `VedantaDataRepository.kt:1049-1150`, `ScriptureDatabaseManager.kt:109-211`.
* Room version 25 uses destructive migration and `exportSchema=false`; its copy can be rebuilt, but relying on it for user data in Flutter would be unsafe. `VedantaDatabase.kt:24-77`.
* The ViewModel joins navigation, search, database fallback, preferences, speech and AI. `VedantaViewModel.kt` spans 1,231 lines.
* Network availability check only tests `NET_CAPABILITY_INTERNET`, which does not establish a working provider connection (`VedantaViewModel.kt:127-143`).

See [code map](03_CODE_AND_IMPLEMENTATION_MAP.md), [data model](04_DATA_DATABASE_AND_BACKEND.md) and [target architecture](08_FLUTTER_TARGET_ARCHITECTURE.md).
