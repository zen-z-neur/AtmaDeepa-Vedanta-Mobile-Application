# Supported Firestore schema · version 1

This is a document schema with application-enforced relations, not a relational SQL database. `content_schema.js` is the executable field/type/required-field contract. Existing Flutter field names and stable content IDs are preserved.

```mermaid
flowchart LR
  Editor[Editor / publisher] -->|verified session and role| Portal[Admin API]
  Portal -->|validated transaction + audit| Drafts[Private draft collections]
  Drafts --> Review[Corpus validation and translation review]
  Review --> Build[Hidden immutable release build]
  Build -->|atomic activation| Latest[Published latest manifest]
  Latest -->|counts + hashes| Reader[Flutter release downloader]
  Reader --> Cache[Verified offline catalog]
  Seeker[Authenticated seeker] -->|Firebase UID + owner rules| Backup[Private user backup]
  Backup -->|three-way bookmark merge| Device[Account-scoped local preferences]
```

Scripture → chapter → verse relations are validated by the trusted API and again by publication; Firestore does not enforce foreign keys by itself. Public content and private backup have separate access paths, while IAM operators remain trusted.

## Editable content

All seven collections use `/{collection}/{id}`. IDs contain Unicode letters/combining marks/digits, `_` and `-`, beginning with a letter or digit, with a maximum of 160 characters. IDs cannot contain `/`, quotes or script syntax. The stored `id` is always taken from the document path when reading. New records start with revision 1; old records without a revision read as revision 0.

| Collection | Required fields besides id | Important optional fields | Relations / uniqueness |
|---|---|---|---|
| scriptures | titleSanskrit, titleEnglish, category | vedaOrigin, summary, centralTheme, badgeSymbol, authorOrRishi, totalVerses, totalChapters, sortOrder, coverAssetPath | category: UPANISHADS / BHAGAVAD_GITA / BRAHMA_SUTRAS / PRAKARANA_GRANTHAS |
| chapters | scriptureId, chapterNumber, titleSanskrit, titleEnglish | summary, verseCount | Active scripture must exist; unique scriptureId + chapterNumber |
| verses | scriptureId, chapterNumber, verseNumber, sanskritVerse | scriptureTitle, chapterTitle, reference, transliteration, anvaya, wordBreakdown, asItIsMeaning, vedanticExplanation, keyConcepts, isMahavakya, mahavakyaText, contemplationQuestion, audioAssetUrl, sortOrder | Exactly one active parent chapter; unique scriptureId + chapterNumber + verseNumber |
| dictionary | sanskritWord, transliteration | grammaticalCategory, rootAndBreakdown, literalMeaning, vedanticMeaning, classicalAnalogy, category, keyVerses | keyVerses is a string-ID list; unresolved citations appear in audit |
| concepts | titleEnglish, coreDefinition | titleSanskrit, subtitle, analogy, deepExplanation, practicalInsight, relatedVerseIds | relatedVerseIds is a string-ID list |
| faqs | questionEnglish, quickAnswerEnglish | category, questionNepali, questionHindi, quickAnswerNepali, quickAnswerHindi, primaryVerseId, scriptureReference, keyTags | primaryVerseId is audited as a link; multilingual authored FAQ fields retain the app contract |
| canon | number, nameEnglish, nameSanskrit, veda | isMajorOrAvailable, availableScriptureId, briefTheme | Import assigns id = number as a string if missing; availableScriptureId is audited |

Server metadata: `revision` integer, `schemaVersion: 1`, `isDeleted` boolean, `createdAt`, `updatedAt` server timestamps, `updatedBy` Firebase UID. Browser callers cannot set timestamps, revision, actor or schema version.

`wordBreakdown` is a list of `{sanskritWord, transliteration, grammaticalRole, directMeaning}` string maps. `translations` is a language map keyed by `en`, `ne`, `hi`; each may contain `meaning`, `commentary`, `contemplation`, `anvaya`, `words`, `source`, `reviewStatus`. `words` follows the word-row schema. A legacy locale-level `wordBreakdown` key is normalized to `words`. A locale edit resets `reviewStatus` to `draft`; the dedicated review API sets it to `reviewed`. Publication omits locale maps without reviewed status. The Sanskrit original and IAST remain separate, shared fields.

Chapter and verse addresses cannot be moved through an ordinary edit. A move requires a reviewed migration with reference mapping, not an implicit rename. Soft deletion of a scripture/chapter is rejected while active children exist. To restore a record, get its tombstone by ID and save its complete content with `isDeleted: false` and its current revision.

## Release and audit documents

```text
_system/content
  revision, lockToken, lockUntil

audit_logs/{eventId}
  action, collection?, recordId?, actor, revision?, version?, at
  versions/before     # original draft snapshot, when present
  versions/after      # saved draft content and revision

content_releases/{major.minor.patch}
  version, status: building | published | failed, schemaVersion: 1
  counts: {collection: integer}, hashes: {collection: SHA-256 hex}
  releaseNotes, published_at, publishedBy, warningCount
  {collection}/{id}   # immutable public content snapshot

content_releases/latest
  # copy of the selected published manifest; activation/rollback is atomic
```

Each collection hash is SHA-256 over its public rows sorted by ID, each encoded with recursively sorted JSON object keys and followed by one newline. Audit actor/timestamps, draft revision and deleted records are excluded. Counts describe actual available release documents, not traditional verse totals. Node and Dart test the same Unicode serialization contract.

Readers may get published manifests and get/list their seven snapshot collections. They cannot list all release manifests, read drafts, read audit logs, or write public content. A building/failed release's subcollections are denied. The Admin SDK bypasses these rules; only the trusted API/maintenance runtime receives its IAM identity.

## Private user backup

```text
users/{FirebaseAuth.uid}/userData/sync
  schemaVersion: 1
  userId: same Firebase UID
  bookmarks: [stable verse ID, ...]
  positions: {scripture ID: verse ID, ...}
  settings: {recognized preference key: JSON value, ...}
  revision: monotonically incremented integer
  updatedAt: server timestamp
```

Rules require a non-anonymous Firebase principal matching the path and userId, validate allowed keys/basic types/bounds, reject revision skips/stale writes and client-generated update timestamps, and deny cross-owner reads/writes/listing. Private keys, passwords, email and AI API secrets are excluded from the payload. The SDK transaction performs read/merge/write online; no cache-only response counts as backup success.

On-device UI preferences keep `dataOwner` and `privateAccounts` partitions; the current partition's saved/positions are persisted alongside compatibility fields. The sync baseline key is user-specific and stores only last-confirmed bookmarks/positions/settings. Legacy fabricated identities are not migrated into real cloud owners. Local storage uses the operating system's app sandbox, not application-level encryption. Privileged cloud operators remain trusted; backup is not end-to-end encrypted. Reflections/journaling have no active persistence/sync flow in the reader yet; the retired SQL tables do not constitute that feature.

## AtmaDeep Vedanta Sangha

Community fields are separate from private account/reading backup. See
`../Documentation/24_ATMADEEP_SANGHA.md` for the product and deployment contract.

| Path | Contents / access |
|---|---|
| `sanghaMembers/{uid}` | Owner-only nickname, agreement version, joined circles, saved discussion IDs, blocked UIDs and transactional write receipts |
| `sanghaProfiles/{uid}` | Signed-in read of nickname, displayName and a bounded public avatar thumbnail/HTTPS URL; only the owner writes; no email, occupation, age or private spiritual fields |
| `sanghaPosts/{id}` | Signed-in read; joined members publish a question/reflection with an optional verse ID and weekly prompt key; immutable author/circle/source address; 20-row cursor pages |
| `sanghaPosts/{id}/replies/{replyId}` | Signed-in read; joined members reply to open, retained discussions; newest 30 queried, displayed in chronological order |
| `sanghaPosts/{id}/gratitude/{uid}` | Private per-member acknowledgement, without public scores |
| `sanghaReports/{id}` | A member reports an existing contribution/author; only trusted moderators read and resolve the oldest 50 open reports |
| `sanghaActivity/{recipient}/items/{replyId}` | Owner-only recent reply inbox; creation must accompany a genuine new reply to that recipient's discussion in the same transaction |

Posting, replying and reporting atomically update a member's server-time receipt
and the corresponding document ID. Rules validate the receipt against the exact
write, preventing a single cooldown receipt from authorizing many posts in one
batch. Cooldowns are 30 seconds / 5 seconds / 10 seconds respectively.

Public profile/nickname setup is atomic. A public avatar never contains a device
filesystem path; uploaded photos become 128-pixel PNG thumbnails, bounded to
180,000 encoded characters. Full-size account photos remain in the existing
profile flow. Public identity updates follow subsequent account name/photo edits.

Only a trusted `sanghaModerator: true` or `role: admin` custom claim grants
moderation. Ordinary members cannot appoint themselves, pin/close another
member's discussion, inspect reports, or read another member's private lists.
Moderators can pin/unpin, close/reopen, remove contributions and resolve reports.
Removed text/source links are erased, leaving a tombstone for reply context.
The three newest pinned discussions are queried separately from the timeline so
older pins remain discoverable without corrupting the pagination cursor.

The currently deployed scoped config is `firebase.sangha-live.json`. It preserves
the pre-existing non-community live rules and their 18 November 2026 expiry,
while explicitly excluding all five Sangha roots from that compatibility access.
`firebase.json` remains the stricter release-only contract tested separately.
Migrating the legacy reader and the remaining live test-mode access is a
separate backend change; do not replace the live config wholesale by accident.

## API contract

| Endpoint | Contract |
|---|---|
| POST /api/session | Firebase idToken with recent sign-in and trusted role, or configured loopback operator token; HttpOnly SameSite session |
| GET/DELETE /api/session | Current trusted role / end current browser session |
| GET /api/stats | Collection totals and active release; totals include draft tombstones |
| GET /api/{collection} | 1–500 records scanned, document-ID `after` cursor; `X-Next-Cursor`; optional scriptureId/chapterNumber/search/category; tombstones filtered after cursor |
| GET /api/{collection}/{id} | Full record including revision/tombstone, 404 if absent |
| POST /api/{collection} | id, expectedRevision, allowed content fields; 0 revision means new or untouched legacy row; 409 on stale revision |
| DELETE /api/{collection}/{id} | JSON expectedRevision; creates recoverable tombstone and audit event |
| GET /api/audit | Schema, parent/address, citation and completeness report |
| POST /api/reviews/{collection}/{id} | locale, expectedRevision; publisher/admin approves an existing saved translation |
| POST /api/releases/publish | Unique version, releaseNotes, acknowledgeWarnings; publisher/admin only |
| POST /api/releases/rollback | Existing published version; publisher/admin only |
| POST /api/script/run | 410: deliberately unavailable |

For writes, Origin must exactly match configured ADMIN_ORIGIN and `X-Requested-With: AtmaDeepaAdmin` is required. Both are supplied by the portal wrapper. Browser list requests follow cursors so no 100/200-row silent truncation remains. Corpus-wide admin search still downloads bounded pages; it is not a large-corpus full-text search engine.
