# AtmaDeepa website

A responsive React reading sanctuary and a Node/Express editorial API, using the mobile app's Firebase Authentication, Firestore schema, stable IDs and published-release contract. The existing Flutter working tree is independent of this website.

## Open the full local website

From the repository root:

```powershell
npm ci
npm ci --prefix website
npm run web:build
npm run web:preview
```

Open <http://localhost:3000>. The admin workspace is <http://localhost:3000/#/admin>.

The preview runs **disposable Auth and Firestore emulators**, on ports 9199 and 8180, under `demo-atmadeepa-web`. It seeds the bundled content, creates a local edition, and creates these emulator-only accounts:

| Account | Email | Password |
| --- | --- | --- |
| Administrator | `admin@atmadeepa.local` | `AtmaDeepa-demo-2026!` |
| Reader | `reader@atmadeepa.local` | `AtmaDeepa-demo-2026!` |
| Editor | `editor@atmadeepa.local` | `AtmaDeepa-demo-2026!` |

Use **Admin workspace → Continue with editorial sign-in**, then the administrator account. These accounts do not exist in production. Stopping the emulator discards its changes. Node 22+ and Java 21+ are required. On this Windows workstation the preview selects Android Studio's bundled Java runtime before the older system Java. Elsewhere set `JAVA_HOME` and put its `bin` directory on `PATH`.

The private hosted Site is a **static reading/design preview**. Its bundled scriptures, search, reader, guest bookmarks, preferences and local journal work. It does not run the Node admin API, Firebase emulator, account sign-in or live Dipa. Use the full local website above to review database/authentication features. A production full-stack deployment must host the Node server.

## Reader experience

- Sanctuary, four scripture categories, search, chapter browsing, available-content counts, reading continuation and global search (`Ctrl/Cmd K`).
- Sanskrit originals, IAST, translation, commentary, word meanings, anvaya and contemplation. Reviewed English, Hindi and Nepali content follows the existing schema; missing translations explicitly fall back to English. Navigation labels are English.
- Per-account bookmarks, reading positions, local preferences, light/dark themes, adjustable Sanskrit font size, share/copy, optional authored audio, and browser speech when a suitable voice is installed.
- Private reading backup uses an online Firestore transaction. Explicit **Preferences → Sync now** performs a three-way bookmark merge, including local removals, against the last confirmed baseline. Guest data and each account stay in separate local partitions. Guest data is not silently imported into an account.
- A reflection journal is private to the current browser/account partition and explicitly **does not sync**. Export reading IDs/preferences from Preferences. Browser storage is not end-to-end encryption.
- Sangha reads/writes the mobile community schema: circle membership and guidelines, pseudonymous identity, questions/reflections, optional verse links, cursor-paged discussions, latest 30 replies, pinned posts, saved discussion IDs, blocking, reporting and own-contribution removal. No fabricated activity is shown. The mobile rules enforce membership, write receipts and cooldowns.
- Dipa can call the existing AI service through the authenticated, throttled server proxy when `AI_ENDPOINT` is configured. Without it, guided reading paths remain available and live chat is clearly unavailable. The proxy currently sends the current question; it does not retain a conversation history on the server.
- Public readers download only published release snapshots. All seven collections must match manifest counts and SHA-256 hashes, with valid parent links. An edition is cached in IndexedDB only after verification. A new edition is offered explicitly and never replaces an open reader. Refreshing the site may load the latest verified cache. The initial bundled collection is available if no verified cache exists; the HTML shell itself is not a service-worker offline installation.

## Editorial workflow

1. **Scripture library:** open scripture → chapter → verse. Add children within the parent. Edit parent details from its own page. IDs and existing chapter/verse addresses stay fixed. The editor provides all schema fields, structured word/translation JSON and per-language approval actions.
2. **Reference data:** full CRUD for dictionary, concepts, FAQs and the 108-Upanishad canon.
3. **Recover deletion:** enable **Include deleted**, open a tombstone, uncheck Deleted and save. Parent deletion is blocked while active children remain. Published editions retain their previous copies.
4. **Scripts & import:** JSON operation arrays, preview with before values, explicit apply, revision checks, corpus validation, and draft export. Import accepts operation arrays, not arbitrary SQL/JavaScript. A corpus export is a backup format; convert selected rows to operation arrays before re-importing. The CLI fixture importer handles a complete initial corpus separately.
5. **Review & publish:** run the audit, fix structural errors, review warnings and acknowledge them, choose a new `major.minor.patch` version, and publish. Only publishers/admins can approve translations or publish/rollback. New or edited translations always start as draft. Ordinary editor inputs cannot self-approve.
6. **Database explorer (admin only):** paged inspection of content, releases, audit logs and before/after subcollections, private user records, community members/profiles/discussions/reports/activity and system metadata. Enter nested Firestore paths to browse. Operational records are inspected without arbitrary writes; publishing, moderation and account role scripts preserve their specific invariants. Pin/close/reopen/remove posts, remove replies, and resolve reports with audit entries.
7. **Accounts (admin only):** paged Firebase Auth directory, current role and enabled state. Grant/revoke roles using the trusted maintenance script below.

Script operations are **sequential transactions**, not an atomic multi-record transaction. On failure they stop and report completed operations. Create parents before children; delete children before parents. Scripts reject duplicate records in the same batch and support at most 50 operations / 750 KB per HTTP request. Browser lists use real cursors rather than silently truncating after 100 records. The application release limit remains 15,000 records per collection / 40 MiB total; larger corpora require a different export pipeline. Synchronous edition builds must fit the host request timeout.

## Connect the real Firebase project

The current mobile configuration names `atmadipa-1b2a1`. No live database, role, rule, index, account or cloud deployment was changed by this implementation. A local emulator is not evidence that production IAM/Auth/rules are configured.

1. Copy `.env.example` to an ignored `website/.env`. Set `GCLOUD_PROJECT`, the Firebase **web app** public API key/app ID, and the exact `ADMIN_ORIGIN`. Verify the web app registration in Firebase rather than assuming an Android app ID is suitable. Enable Email/Password and add the website hostname to authorized domains. No Admin credentials go to the browser.
2. Give the Node runtime a dedicated managed identity with the necessary Firestore/Firebase Auth permissions. For local administration use `GOOGLE_APPLICATION_CREDENTIALS` pointing to a file **outside the repository**, or valid Application Default Credentials. Do not put private keys in frontend config, Site source, script arguments or tracked files.
3. Grant the first trusted account a role with the maintenance script. Use the exact UID and explicit project. Role changes revoke existing sessions; sign in again:

   ```powershell
   $env:GCLOUD_PROJECT = 'your-reviewed-project-id'
   node website/scripts/set_role.js <firebase-uid> admin your-reviewed-project-id
   # Other roles: editor, publisher, none
   ```

4. Review the existing live Firestore rules before any deployment. `backend/firebase.sangha-live.json` deliberately preserves legacy non-community access; the stricter `backend/firebase.json` and `website/shared/firestore.rules` permit public reads only through published releases. Do not replace the live configuration blindly. The website uses that strict release contract and needs a published manifest, plus owner rules for reading backup and the Sangha rules/indexes. Coordinate migration with the mobile app. Back up and verify restore in staging first.
5. Inspect/import drafts, audit translations, publish a staging edition and verify its reader hashes before promoting production. Initial fixture import defaults to a credential-free dry run:

   ```powershell
   npm run db:import --prefix website
   # Only after choosing a target and configuring its operator identity:
   npm run db:import --prefix website -- --apply --project your-reviewed-project-id
   ```

6. `npm start --prefix website` runs the built full website. It loads `website/.env` when present; existing environment variables take precedence. For production set `NODE_ENV=production`, `HOST=0.0.0.0`, an HTTPS `ADMIN_ORIGIN`, and managed credentials. The server refuses production local-token login and incomplete production configuration. Terminate TLS at the hosting platform. Configure production rate limiting/MFA in the host/Firebase environment; the built-in login limiter is per process.
7. Optionally set `AI_ENDPOINT` to the reviewed HTTPS `askGemini` function URL. AI provider secrets remain on the existing function, never in this website. Do not point the proxy at an untrusted service.

For Cloud Run or another Node container host, build from the website directory:

```powershell
docker build -t atmadeepa-web website
```

The multi-stage image builds the frontend, installs only runtime dependencies in its final stage, omits seed data and credentials, and runs as a non-root user. The Docker image definition was supplied but not built here. `/health` is liveness, not proof of database access. Configure request timeouts for edition publication, alerts, budgets and managed Firestore backups/PITR in the actual project.

## Maintenance CLI

The CLI requires `--project` to exactly match `GCLOUD_PROJECT`. It uses the shared content store and an operator identity. It does not accept arbitrary executable code.

```powershell
npm run db --prefix website -- audit --project your-project
npm run db --prefix website -- get --collection verses --id gita_2_47 --project your-project
npm run db --prefix website -- export --out drafts.json --project your-project
npm run db --prefix website -- apply --file operations.json --project your-project
npm run db --prefix website -- apply --file operations.json --project your-project --apply
npm run db --prefix website -- publish --version 1.0.0 --project your-project --apply --acknowledge-warnings
npm run db --prefix website -- rollback --version 1.0.0 --project your-project --apply
```

Exports never overwrite an existing file. Apply without `--apply` is a validation preview. Publication and rollback require explicit `--apply`. Supply notes using `--notes` as one quoted argument. Follow the preview/apply workflow in the UI for a hash-bound browser preview.

## Verification

```powershell
npm test
npm test --prefix website
# With the isolated preview emulator running:
$env:FIRESTORE_EMULATOR_HOST = '127.0.0.1:8180'
npm test --prefix website
node --test backend/test/firestore.test.js
node --test backend/test/sangha.test.js
npm audit --omit=dev --prefix website
npm run web:build
```

The website API tests cover authorization, CSRF, privileged database inspection, unsafe path rejection and disabled arbitrary code execution. Emulator tests cover CRUD, expected revisions, immutable addresses, active-child deletion protection, script preview/apply/replay rejection, non-forgeable translation review, immutable publication, rollback and restore. Existing backend rules tests continue to target the new website content store/API.

The bundled seed currently has **23 scriptures, 138 chapters, 1,970 verses, 192 dictionary entries, 7 concepts, 33 FAQs and 108 canon records**. Its audit has **0 structural errors and 184 editorial warnings**. Traditional totals and actual available verses are different; UI counts use actual available records. The bundled source is a study fixture, not a claim of a complete, verified canon.

The shared schema/rules are derived from `backend/content_schema.js`, `backend/firestore.rules` and `backend/firestore.indexes.json`. Update the website copies deliberately when that contract changes; the compatibility test catches schema divergence. Run `node website/scripts/prepare-content.js` from the workspace after intentional fixture updates. Website styles and all assets are local; existing fonts retain their OFL licenses.

Authentication follows [Firebase session-cookie guidance](https://firebase.google.com/docs/auth/admin/manage-cookies); account backup and editorial mutations use [Firestore transactions](https://firebase.google.com/docs/firestore/manage-data/transactions). HTML authored in scripture fields is rendered as text, never executed.
