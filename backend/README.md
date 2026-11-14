# AtmaDeepa backend

The new reader website and editorial workspace are in [`website/`](../website/README.md). Start the full isolated user/admin preview with `npm run web:build` followed by `npm run web:preview` from the repository root. The deleted `admin_portal/` paths below describe the former portal; use the new website README for current setup, CLI commands, deployment, and editorial navigation.

The supported backend is **Firebase Authentication + Firestore**. The active reader uses the existing `ContentCatalog` contract and a verified offline release snapshot. The SQL file is a retired prototype; do not use the old “two minute Supabase setup” instructions.

Read [the detailed audit](DATABASE_AUDIT.md), [the schema/API contract](SCHEMA.md), and [verification results](VERIFICATION.md).

## Data flow

1. An editor signs into the admin portal with Firebase Authentication. The server verifies a trusted custom role and issues an HttpOnly session.
2. The server validates edits, verifies the expected revision and parent relationships, and records audit history in the same transaction. Top-level collections are private drafts.
3. A publisher reviews translations and runs the corpus audit. Structural errors block publication. Completeness warnings require explicit acknowledgment.
4. Publication locks API draft writes, copies immutable public snapshots in bounded batches and computes per-collection SHA-256 hashes. An atomic transaction marks the release published and updates `latest`.
5. The app opens its last verified disk catalog immediately, or the bundle if no valid cache exists. It checks the published manifest on launch and resume, and watches that one manifest while active. New editions download in bounded pages; counts, SHA-256 checksums and parent links must pass before the complete offline cache is replaced. Home and Settings show checking/downloading/progress, ready/current/offline/error states and retry. A downloaded edition can be applied from Home or Settings, preserving the current verse if present, or opens automatically on the next launch. An open reader is never replaced by a background download. Interrupted or invalid downloads leave the old catalog intact. Scripture sync works for guests and is separate from private account backup.
6. Private bookmarks, positions and recognized settings synchronize through an authenticated online transaction under the Firebase UID. Each seeker's local data is partitioned. Guest data stays local. Failed writes are shown as failures.
7. Rollback atomically selects an existing immutable release. Devices can follow older versions; no monotonic-version shortcut blocks rollback.

## Admin editing workflow

Open **Scripture library → Category → Scripture → Chapter → Shloka**. The four canonical categories organize the existing schema; they are not separate mutable database records. Open a scripture to edit its details alongside its chapters; open a chapter to edit its details alongside its shlokas. Child creation inherits the selected parent and supplies a suggested next number/ID. Parent/category fields are locked in the guided editor. Existing IDs and chapter/verse addresses retain the backend's immutability rules.

The portal no longer offers global chapter/verse editing lists. Old core collection entry points redirect to the library, and browser-side save guards reject a record outside the selected path. This is an editorial navigation constraint; Firebase roles, server validation, revisions and audit transactions remain the API security boundary. A trusted maintenance client can still use the documented API without simulating UI navigation.

Breadcrumbs and Back to parent return through the hierarchy. Search and page position are remembered per parent when an editor is saved or cancelled; a newly created shloka is revealed on its own page. Unsaved-change confirmation and revision conflict handling remain active. The separate **Reference data** area handles dictionary, concepts, FAQs and canon records. Draft changes still require publication to reach mobile readers.

## Reproduce locally

From the repository root, install the test tooling with `npm ci`; install the portal runtime with `npm ci --prefix admin_portal`. Node 22+ is required. Firestore Emulator requires Java 21+; this workstation has a suitable JBR under Android Studio, but production should use a managed Node runtime.

```powershell
npm test
npm run audit:content
# Set JAVA_HOME to a Java 21+ runtime before emulator commands.
npm run test:firestore
# Optional isolated browser review; demo project only, stops after ten minutes.
$env:GCLOUD_PROJECT = 'demo-atmadeepa'
npm run preview:admin
```

The demo preview starts on port 3417 and uses a disposable emulator. Its test-only operator token is in `backend/test/preview.js`; it must never be used as a production token. The integration tests explicitly refuse to run without an emulator host. Neither tests nor the importer dry run require production credentials.

The fixture auditor currently finds 146 unresolved verse citations and 28 chapter count mismatches (174 warnings), with no structural errors. See `fixture_audit.json`. The fixture is not a reviewed complete edition.

The portal production dependency audit is clean. The separate root development-tool tree still reports a high-severity `braces` advisory propagated through `chokidar` and `firebase-tools` (three package findings for one remaining chain). Patched compatible gRPC, UUID and OpenTelemetry versions are pinned through root overrides. Do not deploy the emulator/CLI dependencies as the portal runtime; track the upstream CLI fix and re-run the development audit. `dependency_audit_development.json` records the current result.

## Configure a real deployment

1. Use distinct Firebase projects for development/staging/production. Confirm the Firebase public app configuration matches the intended project. Enable Email/Password and Google only as needed. Configure Android SHA fingerprints/OAuth client and iOS URL/client configuration before native Google sign-in verification.
2. Give the portal runtime a dedicated managed identity. Use workload identity on the hosting platform; for local administration, set `GOOGLE_APPLICATION_CREDENTIALS` to a file outside this repository and `GCLOUD_PROJECT` to the intended ID. Do not give mobile/web builds Admin credentials.
3. Copy `admin_portal/.env.example` to a local ignored `.env` file or set equivalent environment variables in the host. Direct `node server.js` startup loads the portal's `.env` when present; existing environment variables take precedence. Set `ADMIN_ORIGIN` to the exact browser origin, HTTPS in production, and bind HOST appropriately behind the reverse proxy. Never enable proxy trust from arbitrary forwarded headers.
4. Assign roles using `node admin_portal/scripts/set_role.js <firebase-uid> <editor|publisher|admin|none> <project-id>` with `GCLOUD_PROJECT` explicitly set. Roles are trusted custom claims, not editable profile fields. The command revokes previous sessions; sign in again. Initial role assignment requires an operator identity with Firebase Auth administrative permissions.
5. Deploy the reviewed rules/indexes with `firebase deploy --only firestore:rules,firestore:indexes --config backend/firebase.json --project <project-id>`. This is an external mutation: choose the target deliberately. Rules deny old top-level public-content and legacy bookmark paths, so coordinate app rollout and back up before enabling them for existing clients.
6. Run `node admin_portal/scripts/import_fixture.js` for a credential-free dry run. To import NEW drafts, use `--apply --project <project-id>` with matching `GCLOUD_PROJECT`. It refuses to overwrite different existing editorial records and does not publish. Existing drafts remain usable through the admin API; the new release snapshot structure is created only by publishing.
7. Start the portal using `npm start --prefix admin_portal` after loading its environment. Sign in at the configured origin. For local-only work an optional random 32+ character `ADMIN_LOCAL_TOKEN` is supported on loopback; it is an operator identity, not a shared public deployment login.
8. Audit/review in staging, publish a new unique version, confirm published snapshot counts/checksums and mobile cache behavior, then repeat a deliberate promotion in production. Old `latest` records without `status/schemaVersion/counts/hashes` are not treated as new valid app releases.

For container hosting, build from the repository root with `docker build -f admin_portal/Dockerfile -t atmadeepa-admin .`. The image installs only production dependencies, runs as a non-root user and copies explicit runtime files; credentials, fixtures, Flutter sources and test tooling are not baked in. Supply an HTTPS ADMIN_ORIGIN, project ID and managed identity at deployment. The container health check is liveness, not proof of Firestore access. This image definition is supplied for deployment review; it was not built in this workspace.

## Recovery and operation

- Before rollout, take a managed Firestore export/backup of the actual project, including private user data and existing release metadata. Validate restore into a separate staging database; a configured backup without a restore drill is not proof of recovery.
- Enable the project's supported managed scheduled backups/PITR and verify the retention period against your recovery objectives. A source-code change cannot verify or enable those cloud settings by itself.
- Keep immutable published release documents while any device can refer to them. Roll back through the portal; do not overwrite a published snapshot in the console. Failed/building releases stay private and can be investigated. Purging them is a separately reviewed maintenance action.
- Use structured server request IDs for failures and audit events for authorship. Configure hosting error/latency alerts, Firestore quotas and billing budgets in the real project. Monitor published-document counts, release build duration, error rates and backup failures.
- The fifteen-minute publication lease blocks supported API edits; activation fails if the lease expires. Multiple API servers honor the same database lease. Operators using privileged SDK/console access can bypass application invariants; restrict those IAM grants and require reviewed migrations.
- The snapshot limit is 15,000 records per collection, 40 MiB of server content and 50 MiB on-device; record payloads are capped at 700 KB and text fields at 100,000 characters. Larger editions need a chunked object-storage release pipeline, not unlimited synchronous HTTP publication. Release builds are synchronous and must fit the hosting request timeout; use a durable worker before scaling beyond that envelope.
- Private sync is a bounded document and does not yet include reflections. Same-field settings/position conflicts use the last successful transaction. The device app sandbox is the current local privacy boundary; app-level encryption, account deletion/export UI, explicit guest-data import and journal synchronization remain product work.
- Local operator sessions live in one server process and expire after one hour. ADMIN_LOCAL_TOKEN is rejected in production. Use Firebase sessions for multiple instances. Edge rate limits/MFA should be configured for internet-exposed admin hosting; application login throttling alone is not distributed abuse protection.
- Never patch JWT clocks. Synchronize the host OS clock with a trusted time service and use Firestore server timestamps for database writes.

## Retired SQL installations

`database_schema.sql` is retained for historical inspection, with unsafe role policies and exposed delta execution closed in its source. If an installation previously applied the original file, apply `migrations/20261019_secure_legacy_supabase.sql` as the database owner in a tested maintenance window. It restricts editorial policies, disables the obsolete delta endpoint and hardens function execution. This does not convert Supabase into the running application's backend and has not been exercised against a PostgreSQL instance in this workspace.
