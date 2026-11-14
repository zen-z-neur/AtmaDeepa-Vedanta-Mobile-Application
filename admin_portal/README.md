# AtmaDeepa editorial workspace

A responsive admin portal with the Terracotta & Clay brand palette, focused content editors, and a persistent light/dark preference. The sidebar, sign-in screen, and overview use the original round logo in matching circular frames; light and dark assets switch with the theme. Favicons use the matching square assets.

## Content workflows

- **Overview:** API counts, all seven collections, active release, connection status, and last refresh time. Aggregate counts include soft-deleted documents; browsers show active records.
- **Database explorer:** scriptures, chapters, verses, dictionary, concepts, FAQs, and the Upanishad canon. Search entire loaded collections, paginate results, and export matching records as JSON. Server cursors are followed before client pagination.
- **Editors:** structured content forms, contextual scripture/chapter navigation, Sanskrit source, and English, Nepali, and Hindi verse translations.
- **Safe editing:** unsaved-change prompts, Ctrl/Cmd+S, save progress, revision-conflict feedback, and confirmation before soft deletion. New records use revision zero to prevent replacement of an existing ID. The server blocks deleting parents with active children.
- **Translation review:** publishers and administrators can mark saved verse translations as reviewed. Editing translation text invalidates its review; only reviewed translation maps enter published snapshots.
- **Content health:** readable structural errors, completeness warnings, and the full corpus audit.
- **Publishing:** versioned snapshots, release notes, explicit warning acknowledgment, and restoration of existing published releases. The server enforces role permissions independently of the interface.

## Run locally

Requires Node.js 22 or later. From this folder:

```powershell
npm install
```

Use `.env.example` to configure `.env`. Keep service-account credentials outside the repository. Set the Firebase project, public web API key, and admin origin. Load the environment file explicitly:

```powershell
node --env-file=.env server.js
```

If the environment is already configured, use `npm start`. Open http://localhost:3000 and sign in with an account assigned an `editor`, `publisher`, or `admin` role. The optional operator token works only over loopback.

## Verification

```powershell
npm test
npx playwright install chromium
npm run test:ui
```

On Windows, use an installed browser instead of downloading Chromium:

```powershell
$env:PLAYWRIGHT_CHANNEL = 'chrome' # or msedge
npm run test:ui
```

Browser tests start an isolated fixture server on an ephemeral loopback port. They do not initialize Firebase or modify the live database. They cover browsing, pagination, export, creation, revision protection, unsaved changes, deletion, category filters, chapter navigation, multilingual saving, translation review, audits, release failures, role restrictions, responsive layouts, and theme persistence. Screenshots are written to `artifacts/ui/`.

`npm run preview:fixture` serves a temporary fixture database at http://127.0.0.1:3101 for development. Changes remain in memory and disappear when the process stops. This test server is separate from the production entry point, `server.js`.
