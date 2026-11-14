# Approved direction: new Atmadipa app in two stages

**19 October 2026 update:** the user explicitly requested a detailed admin/database audit and backend improvements. That request authorizes the Stage 2 work now recorded in [the backend audit](../backend/DATABASE_AUDIT.md) and [current runbook](../backend/README.md). The historical Stage 1 deferral below no longer blocks this backend work.

Recorded 18 October 2026 from the user's decisions. This document **supersedes earlier Android-first/in-place-upgrade recommendations** in documents 08–14 wherever they conflict.

**Latest UI correction:** the user rejected the first navigation redesign. Restore the original Kotlin app's workflow and page coverage, with elegant Flutter components, consistent system fonts and actual logos. Read [UI flow parity and review](16_UI_FLOW_PARITY_AND_REVIEW.md). This supersedes the earlier permission to depart substantially from the original workflow.

## Decisions now fixed

1. Build a **new** Flutter application. Do not replace, upgrade or alter the original Kotlin application. The new project is [`atmadeepa/`](../atmadeepa/), with its own Android and iOS bundle ID (`com.atmadeepa.atmadeepa` for this prototype).
2. Target **Android and iOS together** as the product scope. Android can be run on the connected device now; iOS compilation and device verification need macOS/Xcode.
3. Existing scripture text, fonts and artwork may be used selectively. The first UI build uses only five local sample passages and copies the Martel and Rozha One fonts. A full content provenance/edition/license audit remains a release gate.
4. The product will eventually have a server-side administration website/platform to add and edit scriptures and publish content updates that appear in the mobile app. **Database technology, publishing workflow and sync policy are Stage 2 decisions**, to be discussed after UI review.
5. Remote AI and generated speech decisions are deferred. The initial design can show these experiences honestly as previews. Local device TTS, remote AI and real audio are not active in Stage 1.
6. The UI follows the original application flow. Improve spacing, clarity and component quality without removing the original reader controls or settings.

## Stage 1 — UI and UX only

Deliver Splash → Onboarding → Welcome/intention selection → Home/Reader. Restore Home, Reader, Dictionary and AI Acharya tabs; Darshanam, category, scripture description, search, saved verses, concept pages and comprehensive settings. Use local fixture content and local UI preferences for interactive review. Clearly label mock AI/audio behavior. Review light/dark appearance, text rendering, navigation, accessibility and responsive behavior. Do not start a backend or lock a production database choice in this stage.

Current implementation entry point: [new Flutter README](../atmadeepa/README.md). Screens read content through `ContentCatalog`; `LocalCatalog` supplies the UI fixture and `AppController` manages routes and local UI preferences. Stage 2 can replace the content adapter after data and publishing design is approved.

## Stage 2 — content platform and application services

After the UI is approved, discuss the editorial and operational requirements before choosing a database. The design must cover an admin website for creating/editing scriptures, structured chapter/verse data, review and publish permissions, versioned releases, mobile download/cache/offline reading, content rollback and audit history. Then decide how AI, TTS, accounts, bookmarks/sync and server operations fit the product. The previous [engineering blueprint](11_FLUTTER_ENGINEERING_BLUEPRINT.md) is useful background, but its proposed local database and migration assumptions are not approved Stage 2 decisions.

## Review points

- Does the restored Home → Vedanta Darshanam → Category → Scripture description → Reader flow match the source?
- Is the reading surface calm and legible for Devanagari, IAST and translations?
- Is Acharya discoverable in the right places without distracting from scripture?
- Do the light/dark palettes feel divine and modern on real Android and iOS screens?
- Which Stage 1 screens or interactions should change before backend work begins?

No unresolved architecture question blocks Stage 1 UI work. Backend, data and operations questions belong to the Stage 2 discussion.
