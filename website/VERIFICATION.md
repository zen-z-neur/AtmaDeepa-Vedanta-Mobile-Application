# Verification · 2 November 2026

The complete user/admin website was exercised locally at `http://localhost:3000`, against the disposable `demo-atmadeepa-web` Auth/Firestore emulators. No live Firebase project was mutated.

| Check | Result |
| --- | --- |
| Production Vite build | Passed |
| Backend schema/HTTP unit tests | 7 passed |
| Existing Firestore integration/rules tests | 6 passed |
| Existing Sangha security/rules tests | 8 passed |
| New website contract/API/emulator tests | 3 passed, none skipped in emulator run |
| Production dependency audit | 0 vulnerabilities |
| Complete website dependency audit, including development dependencies | 0 vulnerabilities |
| Initial fixture importer | Dry run completed without credentials or database changes |
| Bundled content audit | 0 structural errors, 184 editorial warnings |

The 24 automated tests cover owner isolation, cross-owner and anonymous denial, editorial roles, CSRF, unsafe path/script rejection, immutable addresses, parent validation, stale/concurrent writes, recoverable deletion, cursor progression across tombstones, audit history, script previews/apply/replay rejection, translation review, publication integrity and rollback. The Sangha suite covers membership, receipts/cooldowns, moderation, private activity, reports, saves, blocks and gratitude.

Browser checks confirmed:

- Desktop sanctuary and reader rendering, real published-edition download/checksum verification and explicit application.
- Guest verse saving, word-by-word study and navigation.
- Real Firebase admin sign-in, trusted session creation, dashboard counts, form-based dictionary entry creation and search for that saved entry.
- A 390 × 844 responsive viewport, working menu, hidden collapsed navigation, scripture library and reader with no horizontal document overflow.
- Sanskrit font increase from 28 to 30 px on mobile, with the computed text size verified.
- Reader sign-in switches from guest to the reader's private data partition.
- A signed-in reader saves a verse and completes a real online Firestore backup transaction through Preferences.

Screenshots are saved locally in `website/artifacts/` (ignored from publication): sanctuary on desktop/mobile, the mobile reader, and the admin overview.

The private hosted Site is a static reading/design preview. The full Node API and account/database integration run in the local full-stack preview and are supplied for a suitable HTTPS Node host. Production IAM, web-app registration, account providers/authorized domains, live rule migration, backup/restore configuration and deployment remain unverified. Dipa's optional live AI endpoint is not configured. The Docker image was not built. Browser speech depends on installed voices. No claim is made that the 184 content warnings or the entire canonical corpus have been editorially resolved.
