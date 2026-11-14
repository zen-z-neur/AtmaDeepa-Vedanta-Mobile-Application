# AtmaDeepa database audit and remediation

Audit date: 19 October 2026 (Asia/Kathmandu). Scope: repository implementation, bundled corpus, admin portal, Flutter identity/private synchronization, release delivery, and isolated Firestore emulator behavior. No production credentials were printed, no production content was changed, and live cloud rules/IAM were not assumed to match the repository.

## Assessment

The initial repository was a collection of incompatible prototypes, not a production-ready backend. The executable portal uses Firebase Admin/Firestore; the backend README described PostgreSQL/Supabase; the reader used bundled JSON; the Drift database was a separate, unused content store. Documentation claims about secure accounts, delta synchronization, and publishing were materially ahead of implementation.

The supported implementation now uses Firestore for draft content and immutable public releases, Firebase Authentication for identity, the existing Flutter `ContentCatalog` JSON contract for content, a verified local snapshot for offline reading, and an owner-scoped Firestore document for private backup. Keeping the actual working content contract avoids a risky rewrite of the reader and avoids introducing a second authoritative cloud database.

## Findings and causes

The table describes the implementation observed before this audit. “Local fix” means source changes and local verification; it does not mean deployed production protection.

| Severity | Finding / culprit | Impact | Remediation / remaining boundary |
|---|---|---|---|
| Critical | `admin_portal/server.js`: every API was unauthenticated; server listened on all interfaces | Anyone reaching the service could read/write privileged content through the Admin SDK | Local fix: verified, revoked-aware Firebase session cookies; editor/publisher/admin claims; loopback default; explicit same-origin checks; optional loopback-only operator session |
| Critical | `/api/script/run`: `new AsyncFunction` executed browser-supplied code with `db`, Admin SDK and Node globals | Remote server code execution, credential theft and arbitrary database mutation | Local fix: HTTP execution removed (410); maintenance CLI requires an explicit project and reviewed local script |
| Critical | `auth_service.dart`: plaintext passwords, fabricated IDs, login auto-created unknown accounts; Google login trusted supplied email/default identity | Authentication was a local simulation; it did not establish a Firebase principal | Local fix: Firebase email/password and real Google OAuth credentials; SDK-managed sessions; purge legacy account/session preferences; explicit test-only fakes |
| Critical | SQL prototype “Admins full access” policies granted every `authenticated` user write access | Any ordinary Supabase account could author/publish/delete content if that prototype was deployed | Prototype policies restricted to server-managed `app_metadata.role`; containment migration supplied for existing SQL installations |
| Critical | SQL `get_content_delta`: `SECURITY DEFINER`, unfiltered queries, mutable search path, public callable function | Potential disclosure of unpublished/deleted records despite RLS | Endpoint retired/revoked; invoker rights and pinned paths in containment migration. SQL is not the active application backend |
| High | No checked-in Firestore rules/index configuration | No reproducible proof of owner isolation or draft confidentiality | Local fix: default-deny rules, release-only public reads, owner-only private writes and emulator allow/deny tests; deploy and verify against target project |
| High | Service-account private-key files existed inside two source folders; no root ignore rules | Accidental commit/package/share exposure and broad machine credentials | Ignore rules added; runtime uses ADC/workload identity or an explicit external credential path. Files were not printed/deleted. Move keys outside checkout; investigate prior sharing/history and rotate if exposed |
| High | `cloud_sync_service.dart`: caught cloud read/write errors, stored a local copy, then reported “cloud synced” | False backup assurance and silent data-loss risk on device replacement | Local fix: online transaction must succeed; failures retain local data and show an error; no successful timestamp from a local fallback |
| High | Both sync services used union-only bookmark merging and different document paths | Removed bookmarks reappeared; two incompatible cloud states | Local fix: one canonical path; persisted per-user acknowledged baseline; three-way set changes; obsolete service no longer writes a second record |
| High | One local saved/position state was reused across account changes; fabricated user IDs were used as cloud document owners | A later account could upload the previous seeker's data | Local fix: Firebase UID ownership, guest/per-account local partitions, queued sync account checks and cancellation generation |
| High | Admin CRUD used hard deletes without child checks, revisions, transaction boundaries or audit | Orphans, unrecoverable edits, and last-save-wins data loss | Local fix: parent and address checks, immutable addresses, expected revisions, recoverable tombstones, transactionally recorded before/after versions; deletion of active parents is rejected |
| High | Publishing independently overwrote `latest` then history and copied no content | Partial release state, overwritten history, and no actual mobile update | Local fix: staged immutable snapshots, checksums/counts, publication lease, atomic activation, unique versions and rollback pointer |
| High | Mobile `loadApplication` always used `LocalCatalog.load` | Portal publication could never update the reader | Local fix: last verified disk catalog loads immediately; background download verifies counts, hashes and structure, then installs a complete next-launch catalog |
| High | Admin view templates inserted arbitrary stored strings into `innerHTML` and attributes | Stored cross-site scripting in a privileged portal | Local fix: view-only escaping, safe Unicode ID restrictions, numeric output validation, API errors rendered as text/escaped content, and security headers. Inline event handlers remain a future CSP hardening opportunity |
| Medium | Verse query limited to 100 before filtering; dictionary silently truncated at 200; other queries unbounded | Missing results and unpredictable read cost | Local fix: bounded document-ID cursor pages and UI cursor traversal; local search after retrieval; explicit 15,000-record corpus cap |
| Medium | No record validation; numbers parsed loosely; payloads merged arbitrary fields | Invalid content, document/path abuse, schema drift, bad references | Local fix: shared validator, size/depth/type/field limits, Unicode-safe IDs, category normalization and full-corpus audit |
| Medium | `translations` merged without an editorial review boundary | Unreviewed translation text could reach readers and overwritten language maps could lose study data | Local fix: per-language deep merge preserves other fields, saves invalidate review, publisher/admin review endpoint, only reviewed locale maps are included in releases |
| Medium | App word-study contract uses `translations[locale].words`; implementation discussed `wordBreakdown` | Localized word study could silently fail | Validator normalizes the legacy locale key to canonical `words`; top-level `wordBreakdown` remains unchanged |
| Medium | Drift seeder read concept `title/definition` and FAQ `question/answer` instead of the fixture's actual fields | Empty concept definitions and FAQ text in the shadow database | Seeder now maps `titleEnglish/coreDefinition` and multilingual FAQ fields; this database is not presented as the reader's active backend |
| Medium | Drift bookmark tags used Dart `List.toString()` | Stored values were not valid JSON | Fixed with `jsonEncode` |
| Medium | `clock_sync.js` and Python uploader globally patched JWT time/auth internals | Unsupported authentication behavior and misleading clock guarantees | Runtime signer patches removed; use supported OS clock synchronization and server timestamps |
| Medium | Python uploader merged fixtures directly into live content and reset `latest` to 1.0.0 | Overwrite of editorial work and version rollback outside the release process | Replaced by dry-run-first validated importer with explicit project, resumability and refusal to overwrite differing existing content |
| Medium | Dependency audit initially found 8 moderate production advisories in old Firebase Admin dependencies | Known vulnerable dependency chain | Admin SDK upgraded to 14.5, Node 22+ modular APIs; admin production audit has no reported vulnerabilities. Development-tool advisories are tracked separately |
| Medium | No backup restore drill, deployment environment separation or cloud monitoring in repository | Recovery and production operations unproven | Operational runbook added; cloud backup/IAM/budget/alert settings and restore drill still require the actual project |
| Medium | Rich verse view rendered every downloaded verse card at once | Opening a full scripture could freeze the browser after pagination correctness was restored | Browser verification found the problem; 25-card pages with visible previous/next controls added |

## Corpus audit

The checked-in fixture contains 23 scriptures, 138 chapters, 1,970 verses, 192 dictionary entries, 7 concepts, 33 FAQs and 108 canon entries. It passes the structural validator, with **174 completeness/reference warnings: 146 unresolved verse citations and 28 chapter count mismatches**. The complete reproducible list is `fixture_audit.json`; regenerate it with `node backend/scripts/audit_fixture.js` from the repository root.

Examples include `dictionary/adhyasa → vivekachudamani_20`, `dictionary/pramata → katha_1_3_4`, and multiple declared chapters with no available verse records. A reference can be a legitimate citation to a verse not bundled in this edition; the auditor reports it as unresolved rather than rewriting it to a guessed verse. Declared traditional totals also need not equal the subset currently transcribed. Publication requires explicit acknowledgment of those warnings; structural errors block publication.

These numbers do not establish correctness of Sanskrit, edition attribution, translation quality or publication rights. A qualified editor must review the source editions and language layers. Content provenance and rights are an actual remaining release requirement. Existing verse IDs are preserved, including IDs that do not match the SQL prototype's naming examples.

## Design decisions

1. One cloud source of truth: Firestore. The SQL prototype is retired, with a containment migration for anyone who already deployed it.
2. Separate editable drafts from immutable reader releases. A reader never queries top-level draft collections.
3. For this corpus size, ship complete versioned snapshots rather than a timestamp delta protocol without tombstones, bounded cursors, ordering or reset semantics. Complete replacement also handles deletions and rollback correctly. Public updates never touch private bookmarks/progress.
4. Use the existing catalog adapter for the active reader. Drift remains a secondary, legacy/local experiment. It must not be advertised as the active data path until an adapter, migrations and owner scoping are implemented and tested.
5. Private backup is a bounded transactional document (5,000 bookmarks; 500 positions; at most 30 setting fields; Firestore's document size limit still applies). Unchanged local positions/settings do not overwrite newer remote values. Conflicting edits to the same setting/position use the last successful transaction; this is not a collaborative CRDT.
6. Bookmark changes use the last confirmed baseline, allowing deletion and retaining independent remote additions. On a first-ever account sync, remote settings take precedence when they already exist. Guest bookmarks stay in the guest partition; cross-account import is never automatic.
7. No unbounded public full-corpus stream or arbitrary remote scripting. Snapshot size, record count, JSON nesting and text length are bounded. Larger catalogs need chunked object-storage bundles and search indexes instead of raising limits indefinitely.

## Validation and limits

Verification covers Node schema/HTTP tests, Firestore rules and real transactions in the demo emulator, Flutter authentication/sync regression tests, offline release verification, and browser workflows using an isolated emulator corpus. Refer to `VERIFICATION.md` for the final commands and outcomes.

Production Firebase auth providers, actual deployed rules/indexes, IAM grants, live corpus differences, OS clock correctness, backup restoration, Android Google OAuth configuration and iOS builds are not established by emulator tests. No production migration or release has been run during this audit. The legacy SQL containment migration is reviewed source and has not been executed against a PostgreSQL/Supabase installation here.

## Remaining production work

1. **Deploy and inspect the intended Firebase project:** back it up, compare existing content/rules, provision trusted roles, enable only needed auth providers, deploy rules/indexes, publish a reviewed release, and validate an actual phone downloading it. This audit changes source and disposable emulator data, not the live deployment.
2. **Editorial completeness and rights:** resolve or knowingly retain the 146 citations to unavailable records and 28 chapter count mismatches; establish edition/translator/source/license attribution for the shipped corpus. Those are content decisions, not safe automatic text repairs.
3. **Recovery and hosting:** complete a restore drill, quota/budget/error alerts, deployment timeout review, and administrative MFA/edge protection in the hosting account.
4. **Development dependency advisory:** the root Firebase CLI toolchain retains three high-severity package findings in one `braces → chokidar → firebase-tools` chain. Compatible gRPC/UUID/OpenTelemetry fixes are applied via root overrides; the portal production runtime audit is clean. The remaining CLI chain is recorded in `dependency_audit_development.json`, not silently declared fixed.
5. **Product expansion:** browser-specific offline storage, a production Drift content adapter, encrypted local journals, reflection sync, account data export/deletion UI, explicit guest-data import, durable background publication and very large catalogs are not implemented features. Current documented bounds and conflict behavior are deliberate limits of this release.

The active localization contract covers shared Sanskrit/IAST, verse study locale maps, and the existing multilingual FAQ fields. Dictionary/concept locale rendering and remote cover/audio asset delivery still need dedicated reader adapters and actual reviewed source material; storing an optional metadata field does not make those product features operational.

Owner rules protect clients from other users. They do not prevent an IAM-privileged service identity or project administrator from reading private records; private backup is not end-to-end encrypted. Stronger separation from operators requires a separate database/IAM design or user-held encryption keys and a corresponding recovery design.

## Primary research used

- [Firebase rules conditions and Admin SDK bypass](https://firebase.google.com/docs/firestore/security/rules-conditions): securing only Firestore rules cannot protect an unauthenticated Admin SDK server.
- [Custom claims](https://firebase.google.com/docs/auth/admin/custom-claims) and [session cookies](https://firebase.google.com/docs/auth/admin/manage-cookies): server-verified roles, recent sign-in and revocation checks.
- [Firestore transactions](https://firebase.google.com/docs/firestore/manage-data/transactions): atomic edits/activation, retries, and no reads after transaction writes.
- [Firestore rule testing](https://firebase.google.com/docs/firestore/security/test-rules-emulator) and [emulator limitations](https://firebase.google.com/docs/emulator-suite/connect_firestore): use allow/deny tests, and separately deploy/verify production composite indexes.
- [Firebase Admin setup](https://firebase.google.com/docs/admin/setup): ADC and the supported Node runtime.
- [Flutter federated sign-in](https://firebase.google.com/docs/auth/flutter/federated-auth): native Google sign-in requires a real provider credential and platform setup.
- [Supabase RLS](https://supabase.com/docs/guides/database/postgres/row-level-security): `authenticated` is not an admin role; function execution grants and security-definer paths require explicit control.
