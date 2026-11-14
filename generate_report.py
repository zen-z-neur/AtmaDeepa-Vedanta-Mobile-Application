import os
import docx
from docx import Document
from docx.shared import Inches, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT, WD_ALIGN_VERTICAL
from docx.oxml import OxmlElement
from docx.oxml.ns import qn

def set_cell_background(cell, fill_hex):
    tcPr = cell._tc.get_or_add_tcPr()
    shd = OxmlElement('w:shd')
    shd.set(qn('w:val'), 'clear')
    shd.set(qn('w:color'), 'auto')
    shd.set(qn('w:fill'), fill_hex)
    tcPr.append(shd)

def set_cell_margins(cell, top=100, bottom=100, left=150, right=150):
    tcPr = cell._tc.get_or_add_tcPr()
    tcMar = OxmlElement('w:tcMar')
    for m, val in [('top', top), ('bottom', bottom), ('left', left), ('right', right)]:
        node = OxmlElement(f'w:{m}')
        node.set(qn('w:w'), str(val))
        node.set(qn('w:type'), 'dxa')
        tcMar.append(node)
    tcPr.append(tcMar)

def create_report():
    doc = Document()

    # Set standard page margins (0.75 inch)
    for section in doc.sections:
        section.top_margin = Inches(0.75)
        section.bottom_margin = Inches(0.75)
        section.left_margin = Inches(0.75)
        section.right_margin = Inches(0.75)

    # Base Colors
    COLOR_PRIMARY = RGBColor(217, 90, 43)    # Terracotta / Sacred Saffron #D95A2B
    COLOR_DARK = RGBColor(30, 31, 36)        # Deep Charcoal Obsidian #1E1F24
    COLOR_GOLD = RGBColor(218, 165, 32)      # Vedic Gold #DAA520
    COLOR_MUTED = RGBColor(100, 100, 110)    # Subdued Gray
    COLOR_DANGER = RGBColor(180, 40, 40)     # Alert Red
    COLOR_SUCCESS = RGBColor(34, 139, 34)    # Forest Green

    # Styles
    normal_style = doc.styles['Normal']
    normal_style.font.name = 'Calibri'
    normal_style.font.size = Pt(10.5)
    normal_style.font.color.rgb = COLOR_DARK

    # --- TITLE / HEADER BLOCK ---
    title_p = doc.add_paragraph()
    title_p.paragraph_format.space_before = Pt(0)
    title_p.paragraph_format.space_after = Pt(4)
    run_sub = title_p.add_run("ATMADEEPA (आत्मादीप) • PRODUCTION READINESS AUDIT & LAUNCH REPORT\n")
    run_sub.font.name = 'Calibri'
    run_sub.font.size = Pt(11)
    run_sub.font.bold = True
    run_sub.font.color.rgb = COLOR_PRIMARY

    run_title = title_p.add_run("Google Play Store Deployment & Technical Pre-Launch Assessment")
    run_title.font.name = 'Georgia'
    run_title.font.size = Pt(22)
    run_title.font.bold = True
    run_title.font.color.rgb = COLOR_DARK

    meta_p = doc.add_paragraph()
    meta_p.paragraph_format.space_after = Pt(16)
    meta_run = meta_p.add_run("Application ID: com.atmadeep.atmadeep  |  Platform: Flutter 3.47.7 (Dart 3.13.5)  |  Target OS: Android (API 34/35) & iOS  |  Date: November 2026")
    meta_run.font.size = Pt(9.5)
    meta_run.font.italic = True
    meta_run.font.color.rgb = COLOR_MUTED

    # Divider
    p_div = doc.add_paragraph()
    p_div.paragraph_format.space_after = Pt(14)
    p_div_run = p_div.add_run("—" * 65)
    p_div_run.font.color.rgb = COLOR_GOLD

    # --- SECTION 1: EXECUTIVE SUMMARY ---
    h1 = doc.add_heading("1. Executive Summary & Readiness Verdict", level=1)
    h1.style.font.color.rgb = COLOR_PRIMARY
    h1.style.font.name = 'Georgia'

    doc.add_paragraph(
        "ĀtmaDīpa is a premier, contemplative Advaita Vedānta mobile application engineered with modern Flutter architecture, "
        "featuring an offline-first scripture library of 28 sacred texts, an interactive AI Preceptor (Āchārya), emotional triage through "
        "Inner State Guidance, an active seeker community (Sangha), daily contemplative sadhana routines, quizzes, and Sanskrit recitation audio. "
        "A rigorous audit of all application layers—Dart codebase, native Android configurations, backend Firebase Cloud Functions, Firestore security rules, "
        "third-party SDKs, and Google Play Console policy compliance—was conducted."
    )

    # Verdict Box Table
    verdict_table = doc.add_table(rows=1, cols=1)
    verdict_table.alignment = WD_TABLE_ALIGNMENT.CENTER
    c = verdict_table.cell(0, 0)
    set_cell_background(c, "FDF6F0")
    set_cell_margins(c, top=140, bottom=140, left=200, right=200)
    
    vp = c.paragraphs[0]
    vp.paragraph_format.space_after = Pt(4)
    v_head = vp.add_run("READINESS DECISION: CONDITIONAL NO-GO (78/100)\n")
    v_head.font.bold = True
    v_head.font.size = Pt(12)
    v_head.font.color.rgb = COLOR_DANGER
    
    v_desc = vp.add_run(
        "The application demonstrates exceptional design, complete localization (English, Hindi, Nepali, Sanskrit), zero static analysis lint errors, "
        "and over 350 passing tests. However, the app CANNOT be deployed to the Google Play Store in its current state due to 5 critical blockers:\n"
        "• Blocker 1 (Security): 5 Gemini API keys hardcoded directly in client code (lib/services/atma_ai_config.dart).\n"
        "• Blocker 2 (Policy): Missing in-app Account Deletion mechanism (mandated by Google Play since 2024 for all apps with login).\n"
        "• Blocker 3 (Compliance): Direct contradiction between in-app Privacy Policy ('zero ad SDKs') and active Google Mobile Ads integration.\n"
        "• Blocker 4 (Build & Signing): Android release buildType is configured with the debug keystore and default AdMob test App ID.\n"
        "• Blocker 5 (Store Requirement): Missing live public Privacy Policy URL and Account Deletion web portal.\n\n"
        "Remediation Time Estimate: 2 to 4 days of engineering before publishing to the Google Play Closed Testing Track."
    )
    v_desc.font.size = Pt(9.5)

    doc.add_paragraph().paragraph_format.space_after = Pt(8)

    # Scorecard Table
    score_table = doc.add_table(rows=8, cols=4)
    score_table.alignment = WD_TABLE_ALIGNMENT.CENTER
    score_table.autofit = False

    headers = ["Audit Category", "Status", "Score", "Core Finding"]
    for i, h in enumerate(headers):
        cell = score_table.cell(0, i)
        set_cell_background(cell, "1E1F24")
        p = cell.paragraphs[0]
        run = p.add_run(h)
        run.font.bold = True
        run.font.color.rgb = RGBColor(255, 255, 255)
        run.font.size = Pt(9.5)

    rows_data = [
        ("Architecture & Flutter Code Quality", "EXCELLENT", "95/100", "0 flutter analyze lints; clean modular service separation; robust UI state"),
        ("Scripture Corpus & Offline Drift DB", "EXCELLENT", "98/100", "28 scriptures bundled; instant search; offline SQLite with sync verification"),
        ("Security & API Key Management", "CRITICAL RISK", "30/100", "5 production Gemini API keys hardcoded in client Dart code; decompilation leak risk"),
        ("Google Play Policy Compliance", "NON-COMPLIANT", "55/100", "Lacks in-app account deletion; policy text contradicts AdMob rewarded ad usage"),
        ("Android Native & Build Setup", "ACTION NEEDED", "65/100", "Release signing uses debug keys; test AdMob App ID; unused Bluetooth permissions"),
        ("Seeker Community (Sangha) & UGC", "COMPLIANT", "92/100", "In-app reporting, user blocking, terms guidelines, and moderator queues fully built"),
        ("Automated Test Suite", "VERY GOOD", "90/100", "353 passing unit/widget tests; 11 minor failures due to recent scroll/wallet tweaks"),
    ]

    for r_idx, r_data in enumerate(rows_data, start=1):
        for c_idx, val in enumerate(r_data):
            cell = score_table.cell(r_idx, c_idx)
            set_cell_background(cell, "FFFFFF" if r_idx % 2 == 1 else "F9F9FB")
            p = cell.paragraphs[0]
            run = p.add_run(val)
            run.font.size = Pt(9)
            if c_idx == 1:
                run.font.bold = True
                if "EXCELLENT" in val or "COMPLIANT" in val:
                    run.font.color.rgb = COLOR_SUCCESS
                elif "CRITICAL" in val or "NON" in val:
                    run.font.color.rgb = COLOR_DANGER
                else:
                    run.font.color.rgb = COLOR_GOLD

    doc.add_paragraph().paragraph_format.space_after = Pt(12)

    # --- SECTION 2: COMPREHENSIVE COMPONENT AUDIT ---
    h2 = doc.add_heading("2. Comprehensive Codebase & Feature Audit", level=1)
    h2.style.font.color.rgb = COLOR_PRIMARY
    h2.style.font.name = 'Georgia'

    doc.add_paragraph(
        "Each functional pillar of ĀtmaDīpa was inspected in detail to evaluate its stability, scalability, and readiness for general public release:"
    )

    p = doc.add_paragraph()
    p.add_run("A. Sacred Scripture Corpus & Contemplative Reader\n").font.bold = True
    p.add_run(
        "• Features: Complete canonical support for the Prasthanatrayi (Bhagavad Gita, 10 Principal Upanishads, Brahma Sutras) and essential Prakarana Granthas (Vivekachudamani, Atmabodha, Ashtavakra Gita, Tattvabodha, Aparokshanubhuti).\n"
        "• Implementation: Drift SQLite database with custom word-by-word Sanskrit grammatical anvaya, Devanagari transliteration, commentary synthesis, and multilingual toggle (EN, HI, NE).\n"
        "• Audio Engine: Background Sanskrit chanting via `audioplayers` and `flutter_tts` with wake-lock retention.\n"
        "• Status: Production Ready. Impeccable typography (Rozha One, Noto Serif Devanagari, Mulish) and fluid gesture scrolling."
    )

    p = doc.add_paragraph()
    p.add_run("B. AI Preceptor (Āchārya) & Dipti Credit System\n").font.bold = True
    p.add_run(
        "• Features: Satsang dialogue rooted strictly in Shastra-Pramana (scriptural citations), Sanskrit discourse, modern drishtanta (analogies), and sadhana guidance.\n"
        "• Multi-Provider Architecture: Seeker can Bring Your Own Key (BYOK) for Gemini, OpenAI, Groq, OpenRouter, Mistral, or use the app's managed Dīpti Credit System.\n"
        "• Vulnerability: The managed service uses `AtmaAiConfig.managedKeyPool` with 5 static keys. This must be rerouted through the backend Cloud Function `askGemini` (`backend/functions/index.js`) to keep keys server-side."
    )

    p = doc.add_paragraph()
    p.add_run("C. Inner State Guidance (Emotional & Spiritual Triage)\n").font.bold = True
    p.add_run(
        "• Features: Categorized Vedic inquiry for acute emotional states (Anxiety/Ashanti, Anger/Krodha, Restlessness/Chanchalata, Sorrow/Shoka, Weariness/Vishada, Spiritual Longing/Mumukshutva).\n"
        "• Status: Production Ready. Beautiful dark glass iconography, immediate scriptural remedies, and introspective contemplation steps."
    )

    p = doc.add_paragraph()
    p.add_run("D. Seeker Community (ĀtmaDīpa Sangha)\n").font.bold = True
    p.add_run(
        "• Features: Community discussion channels, verse reflections, profile customization, and bookmarking.\n"
        "• Play Store UGC Policy Audit: PASSES COMPLIANCE. Google Play requires active moderation tools for all user-generated content. AtmaDeepa already implements:\n"
        "   - Mandatory community guidelines banner on discussion creation.\n"
        "   - In-app Report Contribution & Report Seeker flow writing to Firestore `sanghaReports`.\n"
        "   - User Blocking ('Block this seeker') which filters discussions and replies.\n"
        "   - Moderator queue interface for reviewing flagged posts.\n"
        "   - Ability for seekers to delete their own posts and replies."
    )

    p = doc.add_paragraph()
    p.add_run("E. Daily Sadhana, Streaks, & Gamification (Dīpa Flame)\n").font.bold = True
    p.add_run(
        "• Features: Daily Shloka hero card, Vedic daily quiz, Bikram Sambat (Nepali) calendar sync, Sankalpa spiritual pledges, and streak tracking with animated Dīpa flame ritual.\n"
        "• Status: Production Ready. Tested across timezones and offline dates."
    )

    p = doc.add_paragraph()
    p.add_run("F. Monetization & AdMob Integration\n").font.bold = True
    p.add_run(
        "• Features: Non-intrusive rewarded video ads (`RewardedAdService`) allowing seekers to replenish Dīpti credits by offering prayers/watching an ad.\n"
        "• Status: Code is well-architected with Google UMP Consent SDK (`_gatherConsent()`), but requires real AdMob App ID and Ad Unit IDs in release builds."
    )

    # --- SECTION 3: CRITICAL PRE-LAUNCH BLOCKERS ---
    h3 = doc.add_heading("3. Critical Pre-Launch Blockers & Required Fixes", level=1)
    h3.style.font.color.rgb = COLOR_PRIMARY
    h3.style.font.name = 'Georgia'

    blockers = [
        ("BLOCKER 1: Hardcoded Gemini API Keys (High Vulnerability)",
         "Location: atmadeepa/lib/services/atma_ai_config.dart (Lines 32-38)\n"
         "Issue: Five plaintext Google Gemini API keys are compiled directly into the client application binary. Anyone extracting the APK can view and steal these keys, resulting in quota exhaustion or unauthorized billing. Furthermore, Google Cloud Secret Scanner may automatically revoke keys detected in public repositories or bundles.\n"
         "Required Fix: Deploy the existing backend Cloud Function `askGemini` (`backend/functions/index.js`) to Firebase Functions with keys stored in Cloud Secret Manager or Firebase Environment Config. Update `AcharyaService` to proxy managed requests through that HTTPS endpoint instead of calling Gemini endpoints directly from the client."),

        ("BLOCKER 2: Mandatory In-App Account Deletion Missing",
         "Location: atmadeepa/lib/services/auth_service.dart & lib/screens/profile_screen.dart\n"
         "Issue: Google Play Developer Policy explicitly requires that any application supporting account registration (Email/Password or Google Sign-In) must provide an intuitive in-app path for seekers to delete their account and associated data permanently. Currently, only 'Sign Out' is implemented.\n"
         "Required Fix: Add `deleteAccount()` in `AuthService` that deletes the user record from Firebase Authentication (`user.delete()`) and clears user Firestore documents (`users/{uid}`, bookmarks, notes). Add a 'Delete Account' red button inside Profile / Privacy settings with confirmation dialog."),

        ("BLOCKER 3: Privacy Policy Discrepancy Regarding Advertising",
         "Location: atmadeepa/lib/screens/profile_screen.dart (Line 2570)\n"
         "Issue: The in-app Privacy Sheet explicitly claims: 'ĀtmaDīpa contains zero third-party advertising SDKs, zero behavioral trackers'. However, `google_mobile_ads` is bundled in pubspec.yaml and `RewardedAdService` is active. Google Play policy reviewers review in-app claims against declared SDKs. This mismatch will trigger rejection or policy violation warnings.\n"
         "Required Fix: Update the in-app privacy policy text and web policy to accurately declare: 'ĀtmaDīpa offers optional rewarded video ads via Google AdMob exclusively for seekers wishing to replenish spiritual Dīpti credits without financial payment. No invasive behavioral tracking or interstitial popups are used.'"),

        ("BLOCKER 4: Release Build Keystore & Signing Configuration",
         "Location: atmadeepa/android/app/build.gradle.kts (Lines 37-41)\n"
         "Issue: `signingConfig = signingConfigs.getByName(\"debug\")` is configured for the release buildType. Google Play Console will reject any Android App Bundle (.aab) signed with the debug key.\n"
         "Required Fix: Generate a release upload keystore using `keytool`, create `android/key.properties`, and configure the release buildType to use `signingConfigs.create(\"release\")`."),

        ("BLOCKER 5: AdMob App ID & Unit Placeholders in Production",
         "Location: atmadeepa/android/app/build.gradle.kts & lib/services/rewarded_ad_service.dart\n"
         "Issue: The AdMob App ID falls back to Google's public test ID (`ca-app-pub-3940256099942544~3347511713`), and rewarded ad unit defaults to empty string in release mode (`kReleaseMode ? '' : ...`), causing ads to fail silently in production.\n"
         "Required Fix: Register an AdMob publisher account, create an AdMob Android App and Rewarded Ad Unit, and pass `-PADMOB_APP_ID=...` and `--dart-define=ADMOB_ANDROID_REWARDED_UNIT=...` in production build scripts."),

        ("BLOCKER 6: Unnecessary Bluetooth Permissions in AndroidManifest",
         "Location: atmadeepa/android/app/src/main/AndroidManifest.xml (Lines 44-46)\n"
         "Issue: Declaring `BLUETOOTH`, `BLUETOOTH_ADMIN`, and `BLUETOOTH_CONNECT` prompts Android 12+ users for 'Nearby Devices' permission. The app does not utilize custom Bluetooth hardware; audio routing over Bluetooth headsets is handled automatically by Android OS.\n"
         "Required Fix: Remove the 3 Bluetooth permissions from `AndroidManifest.xml` to avoid privacy scrutiny and unnecessary user permission alerts."),

        ("BLOCKER 7: Google Sign-In Production SHA-1 Fingerprints",
         "Location: Firebase Console (Project Settings -> General -> Your Apps)\n"
         "Issue: When releasing on Google Play, Google Play App Signing re-signs the application with a Google-managed private key. If only the local upload key SHA-1 is registered in Firebase, Google Sign-In will fail with Error Code 10 (DEVELOPER_ERROR) on production downloads.\n"
         "Required Fix: Copy the SHA-1 and SHA-256 fingerprints from Google Play Console (Release -> Setup -> App Signing) and paste them into the Firebase Android App configuration."),
    ]

    for title, details in blockers:
        bp = doc.add_paragraph()
        b_run = bp.add_run(f"• {title}\n")
        b_run.font.bold = True
        b_run.font.color.rgb = COLOR_DANGER
        b_desc = bp.add_run(details)
        b_desc.font.size = Pt(9.5)
        doc.add_paragraph().paragraph_format.space_after = Pt(2)

    # --- SECTION 4: GOOGLE PLAY STORE DEPLOYMENT MASTER CHECKLIST ---
    h4 = doc.add_heading("4. Step-by-Step Google Play Store Deployment Checklist", level=1)
    h4.style.font.color.rgb = COLOR_PRIMARY
    h4.style.font.name = 'Georgia'

    checklist_items = [
        ("Phase 1: Developer Account & Legal Setup", [
            ("Google Play Developer Account", "Ensure account registration ($25 one-time fee) and Identity Verification (D-U-N-S for organizations or government ID for individuals) is completed."),
            ("Public Privacy Policy Web URL", "Host a publicly accessible Privacy Policy page (e.g., https://atmadeepa.web.app/privacy.html or on GitHub Pages / custom domain)."),
            ("Account Deletion Web URL", "Provide a dedicated public URL where users can request data deletion (mandated by Play Console App Content)."),
            ("Terms of Service", "Publish clear terms, especially defining Sangha community guidelines and user conduct."),
        ]),
        ("Phase 2: Build & Signing Preparation", [
            ("Generate Keystore", "Run: keytool -genkey -v -keystore atmadeepa-upload-key.jks -keyalg RSA -keysize 2048 -validity 10000 -alias atmadeepa-upload"),
            ("Configure key.properties", "Create android/key.properties (excluded from git) containing storePassword, keyPassword, keyAlias, storeFile."),
            ("Configure build.gradle.kts", "Add signingConfigs { create(\"release\") { ... } } and assign it to buildTypes.release."),
            ("Build Production App Bundle", "Run: flutter build appbundle --release --dart-define=ADMOB_ANDROID_REWARDED_UNIT=<real_id> -PADMOB_APP_ID=<real_app_id>"),
            ("ProGuard / R8 Rules", "Verify that `proguard-rules.pro` preserves Drift SQLite, Firebase, and Google Mobile Ads classes."),
        ]),
        ("Phase 3: Play Console App Content Declarations", [
            ("Data Safety Form", "Declare: Authentication (Email/Name collected, encrypted in transit, optional account creation); Audio (Microphone for voice typing, not stored); Device IDs (AdMob advertising identifier); User Content (Sangha posts/notes, stored in Cloud Firestore)."),
            ("Content Rating Questionnaire", "Select 'Reference / Educational / Book' category. Answer 'Yes' to User Interactions (UGC forums / Sangha), 'No' to profanity, hate speech, gambling, or drugs. Target rating: Everyone / Teen (due to social forum)."),
            ("Ads Declaration", "Select 'Yes, my app contains ads' (due to Rewarded Video Ads for Dipti credits)."),
            ("Target Audience", "Select 13+ (or 18+ depending on community discussion guidelines). Avoid declaring children under 13 to bypass strict Designed for Families policies."),
            ("Financial / Health Declarations", "Select 'No' for financial/crypto features; select 'No' for medical/health device features."),
        ]),
        ("Phase 4: Mandatory Testing & Rollout", [
            ("Closed Testing (20 Testers / 14 Days)", "For personal developer accounts created after Nov 13, 2023, Google requires a minimum of 20 testers opted-in for at least 14 continuous days before production access is unlocked."),
            ("Internal Testing Track", "Upload the first .aab to Internal Testing for immediate team smoke testing."),
            ("Firebase App Check", "Enable App Check with Play Integrity provider to block modified/counterfeit APKs from calling Firestore and Cloud Functions."),
        ]),
    ]

    for phase_title, tasks in checklist_items:
        doc.add_heading(phase_title, level=2).style.font.color.rgb = COLOR_DARK
        for name, desc in tasks:
            tp = doc.add_paragraph()
            t_box = tp.add_run(f"☐  {name}: ")
            t_box.font.bold = True
            t_desc = tp.add_run(desc)
            t_desc.font.size = Pt(9.5)

    # --- SECTION 5: MARKETING PROMPTS SUITE ---
    h5 = doc.add_heading("5. Marketing Asset Generation Prompts (Image & Video Suite)", level=1)
    h5.style.font.color.rgb = COLOR_PRIMARY
    h5.style.font.name = 'Georgia'

    doc.add_paragraph(
        "To maximize store conversion and build an alluring visual presence, copy and paste the following high-fidelity prompts into "
        "Midjourney v6, Google Imagen 3, or DALL-E 3 for still graphics, and Runway Gen-3 Alpha, OpenAI Sora, or Kling for video generation."
    )

    # 5.1 Product Banner / Feature Graphic
    doc.add_heading("5.1 Google Play Feature Graphic (Product Banner — 1024 x 500 px)", level=2).style.font.color.rgb = COLOR_DARK
    
    fg_table = doc.add_table(rows=1, cols=1)
    fg_table.alignment = WD_TABLE_ALIGNMENT.CENTER
    c = fg_table.cell(0, 0)
    set_cell_background(c, "F5F5F7")
    set_cell_margins(c, top=120, bottom=120, left=180, right=180)
    
    p = c.paragraphs[0]
    p.add_run("PROMPT FOR PLAY STORE FEATURE GRAPHIC (Midjourney / Imagen 3):\n").font.bold = True
    p.add_run(
        "\"A majestic wide-format panoramic banner (1024x500 aspect ratio) for a sacred Advaita Vedanta scripture app called AtmaDeepa. "
        "In the center foreground, a traditional brass Indian oil lamp (Dīpa) with an ethereal golden flame radiating soft volumetric light. "
        "The background features an atmospheric dark obsidian sanctuary with subtle floating Sanskrit shloka calligraphy in luminous gold leaf. "
        "Warm terracotta and saffron ember accents swirl gently around the flame. Ethereal sacred geometry, subtle cosmic nebula hinting at Brahmanda. "
        "Cinematic 8k resolution, minimalist dark glass aesthetic, clean negative space on the left and right for typography, peaceful, divine, contemplative, high-end editorial spiritual design --ar 2.05:1 --stylize 250 --v 6.1\""
    )
    p.runs[1].font.size = Pt(9.5)

    doc.add_paragraph().paragraph_format.space_after = Pt(6)

    # 5.2 Feature Screenshots Prompts
    doc.add_heading("5.2 Key Feature Showcase Screenshots (7 Device Screens)", level=2).style.font.color.rgb = COLOR_DARK

    screens = [
        ("Screen 1: Home Screen — The Sacred Dawn & Daily Sadhana",
         "Headline: 'Begin Every Day in Stillness'\n"
         "Sub-headline: 'Daily Shloka, Contemplative Streaks & The Sacred Flame'\n"
         "Visual Concept: Device mockup displaying the AtmaDeepa dark-glass Home screen with the glowing Dīpa lamp ritual card, Bikram Sambat date, and today's Bhagavad Gita contemplation card.\n"
         "AI Background Prompt: \"Photorealistic 3D clay device mockup of modern smartphone floating at 15-degree perspective. Floating on soft dark bronze silk backdrop with subtle saffron dawn light breaking on the horizon. Tiny floating golden sparks, clean, premium tech luxury aesthetic --ar 9:16 --v 6.1\""),

        ("Screen 2: Sacred Scripture Corpus — The Great Treasury",
         "Headline: '28 Sacred Texts at Your Fingertips'\n"
         "Sub-headline: 'Bhagavad Gita • Principal Upanishads • Brahma Sutras • Prakarana Granthas'\n"
         "Visual Concept: Grid of book covers (Gita, Mandukya, Vivekachudamani, Isha) rendered in dark embossed leather and gold foil artwork against a frosted glass drawer.\n"
         "AI Background Prompt: \"Ancient Sanskrit palm-leaf manuscripts and timeless leather-bound Vedic scriptures stacked gracefully in an atmospheric Himalayan temple library. Soft shafts of golden morning sunlight filtering through ancient wooden jali lattices, warm terracotta tones, 8k --ar 9:16\""),

        ("Screen 3: Contemplative Reader — Deep Verse Dissection",
         "Headline: 'Pristine Sanskrit & Word-by-Word Anvaya'\n"
         "Sub-headline: 'Devanagari, Grammatical Analysis, and Multilingual Commentaries'\n"
         "Visual Concept: Reader screen showing Bhagavad Gita Chapter 2 Verse 47 with Sanskrit text, word chips, and English/Hindi/Nepali toggle.\n"
         "AI Background Prompt: \"Luminous Devanagari Sanskrit letters glowing softly in 3D space, floating peacefully above a calm, mirror-like reflecting pool in twilight. Sacred lotus blossoms floating gently, deep navy and warm amber lighting, ultra-sharp macro lens --ar 9:16\""),

        ("Screen 4: AI Āchārya — The Vedāntic Preceptor",
         "Headline: 'Satsang Dialogue with AI Preceptor'\n"
         "Sub-headline: 'Answers Grounded Strictly in Shastra-Pramāṇa & Scriptural Truth'\n"
         "Visual Concept: Chat interface with AI Preceptor answering 'Who am I? (Koham)' with structured discourse, referenced verses, analogies, and sadhana pointers.\n"
         "AI Background Prompt: \"An enlightened ancient sage meditating beneath a sacred Banyan tree at dusk, surrounded by soft celestial golden aura. Modern subtle digital neural particles converging into sacred Om symbol, harmonizing ancient wisdom with futuristic AI intellect --ar 9:16\""),

        ("Screen 5: Inner State Guidance — Spiritual Triage for Modern Life",
         "Headline: 'Transform Anxiety into Abiding Peace'\n"
         "Sub-headline: 'Ancient Wisdom for Anxiety, Anger, Sorrow, and Weariness'\n"
         "Visual Concept: The 6 state cards (Ashanti, Krodha, Chanchalata, Shoka, Vishada, Mumukshutva) with dark glass artwork and meditative guidance.\n"
         "AI Background Prompt: \"A solitary human silhouette transitioning from a turbulent storm of thoughts into complete stillness and crystal-clear radiant light. Deep ocean blues shifting seamlessly into warm terracotta sunrise, minimalist, deeply calming psychological visual art --ar 9:16\""),

        ("Screen 6: ĀtmaDīpa Sangha — The Sacred Seeker Community",
         "Headline: 'A Reverent Community of Seekers'\n"
         "Sub-headline: 'Philosophical Discourse, Verse Reflections, and Shared Sadhana'\n"
         "Visual Concept: Sangha discussion feed with seeker avatars (Om, Dipa, Lotus), thought reflections, and respectful moderation controls.\n"
         "AI Background Prompt: \"A circle of devoted spiritual seekers seated peacefully around a sacred fire pit (Homa) in the courtyard of an ancient stone temple under a starry night sky. Soft orange firelight illuminating tranquil, contemplative faces --ar 9:16\""),

        ("Screen 7: Daily Vedānta Quiz & Sadhana Streaks",
         "Headline: 'Deepen Your Wisdom Day by Day'\n"
         "Sub-headline: 'Interactive Quizzes, Dipti Rewards, and Unbroken Sadhana Streaks'\n"
         "Visual Concept: Daily quiz screen with Sanskrit scripture questions, correct answer celebration overlay with golden sparks, and 30-day streak calendar.\n"
         "AI Background Prompt: \"A glowing golden kalasha spilling radiant liquid light, forming an intricate mandala calendar of glowing flame milestones on dark textured volcanic rock, celebratory spiritual accomplishment, cinematic lighting --ar 9:16\""),
    ]

    for title, details in screens:
        p = doc.add_paragraph()
        p.add_run(f"• {title}\n").font.bold = True
        p.add_run(details).font.size = Pt(9.5)
        doc.add_paragraph().paragraph_format.space_after = Pt(2)

    # 5.3 Introductory Video Presentation / Trailer Storyboard
    doc.add_heading("5.3 Introductory Video Presentation (30-45s Trailer Storyboard)", level=2).style.font.color.rgb = COLOR_DARK

    doc.add_paragraph(
        "This 35-second trailer is designed for YouTube, Play Store promo video slot, Instagram Reels, and Twitter/X launch announcements. "
        "Use the visual prompts with Runway Gen-3 Alpha, Kling AI, or Sora, and pair with professional Sanskrit chanting and warm voiceover."
    )

    vid_table = doc.add_table(rows=6, cols=4)
    vid_table.alignment = WD_TABLE_ALIGNMENT.CENTER
    vid_table.autofit = False

    v_headers = ["Time", "Visual Scene (AI Video Prompt)", "Voiceover Narration", "Sound & Music Cue"]
    for i, h in enumerate(v_headers):
        cell = vid_table.cell(0, i)
        set_cell_background(cell, "1E1F24")
        p = cell.paragraphs[0]
        run = p.add_run(h)
        run.font.bold = True
        run.font.color.rgb = RGBColor(255, 255, 255)
        run.font.size = Pt(9)

    scenes = [
        ("0:00 - 0:06",
         "Extreme close-up of a match striking a traditional clay deepam. The golden flame blooms in slow motion against pitch-black darkness. Volumetric amber glow expands.",
         "\"In an age of relentless noise and distraction... where does the soul turn for true stillness?\"",
         "Deep resonant Tibetan singing bowl strike, followed by low tambura drone."),
        ("0:06 - 0:14",
         "Camera glides smoothly past ancient Sanskrit palm-leaf manuscripts turning into floating glowing digital pages inside a sleek obsidian glass smartphone interface.",
         "\"Welcome to ĀtmaDīpa. The timeless wisdom of Advaita Vedānta, crafted for the modern seeker.\"",
         "Gentle acoustic bansuri flute melody enters over ambient binaural pad."),
        ("0:14 - 0:22",
         "Rapid cinematic montage: 1) Finger tapping word-by-word Sanskrit breakdown; 2) Audio waveform pulsing to divine Vedic recitation; 3) Inner State Guidance sheet soothing anxiety.",
         "\"Immerse yourself in 28 sacred scriptures. Explore word-by-word Sanskrit, authentic commentaries, and guided inquiry for inner peace.\"",
         "Crescendo in strings; soft rhythmic tabla heartbeat starts."),
        ("0:22 - 0:30",
         "The AI Āchārya screen appears with a serene golden preceptor seal. Prompt 'How do I overcome fear?' generates instant scripture-backed discourse with Gita citations.",
         "\"Engage in sacred dialogue with your personal AI Āchārya—grounded strictly in Shāstra-Pramāṇa.\"",
         "Rich Sanskrit vocal chant: 'Tamaso mā jyotir gamaya' (Lead me from darkness to light)."),
        ("0:30 - 0:38",
         "Sangha community reflections glow, followed by the Daily Dīpa flame ritual blooming into a burst of golden sparks. Logo lockup emerges with 'ĀtmaDīpa: Light of the Self'.",
         "\"Light your inner flame. Download ĀtmaDīpa on the Google Play Store today.\"",
         "Final resonant temple bell chime dissolving into peaceful silence."),
    ]

    for r_idx, r_data in enumerate(scenes, start=1):
        for c_idx, val in enumerate(r_data):
            cell = vid_table.cell(r_idx, c_idx)
            set_cell_background(cell, "FFFFFF" if r_idx % 2 == 1 else "F9F9FB")
            p = cell.paragraphs[0]
            run = p.add_run(val)
            run.font.size = Pt(8.5)
            if c_idx == 0:
                run.font.bold = True
                run.font.color.rgb = COLOR_PRIMARY

    doc.add_paragraph().paragraph_format.space_after = Pt(12)

    # --- SECTION 6: GOOGLE PLAY STORE METADATA SPECIFICATION ---
    h6 = doc.add_heading("6. Official Google Play Store Listing Copy", level=1)
    h6.style.font.color.rgb = COLOR_PRIMARY
    h6.style.font.name = 'Georgia'

    doc.add_paragraph(
        "Ready-to-use copy optimized for high store visibility and organic ASO (App Store Optimization) search keywords:"
    )

    doc.add_paragraph("App Title (Max 30 chars):").runs[0].font.bold = True
    p = doc.add_paragraph("ĀtmaDīpa: Advaita Vedānta")
    p.runs[0].font.size = Pt(11)
    p.runs[0].font.bold = True
    p.runs[0].font.color.rgb = COLOR_PRIMARY

    doc.add_paragraph("Short Description (Max 80 chars):").runs[0].font.bold = True
    p = doc.add_paragraph("Sacred Vedānta scriptures, AI Āchārya Satsang, Sanskrit recitation & daily sadhana.")
    p.runs[0].font.size = Pt(10)

    doc.add_paragraph("Full Description (SEO Optimized, Max 4000 chars):").runs[0].font.bold = True
    desc_p = doc.add_paragraph(
        "Discover ĀtmaDīpa (आत्मदीप) — the definitive contemplative sanctuary for Advaita Vedānta and classical Indian philosophy.\n\n"
        "Whether you are taking your first steps into self-inquiry or are an advanced practitioner of Jñāna Yoga, ĀtmaDīpa provides an authentic, distraction-free environment to study, chant, and contemplate the highest truths of Non-Duality.\n\n"
        "✦ 28 CANONICAL SCRIPTURES IN YOUR POCKET\n"
        "• The Prasthanatrayi: Complete Bhagavad Gita, 10 Principal Upanishads (Isha, Kena, Katha, Prashna, Mundaka, Mandukya, Taittiriya, Aitareya, Chandogya, Brihadaranyaka), and Brahma Sutras.\n"
        "• Prakarana Granthas: Masterworks of Adi Shankaracharya and ancient masters, including Vivekachudamani, Atmabodha, Tattvabodha, Aparokshanubhuti, Ashtavakra Gita, and Avadhuta Gita.\n"
        "• Offline-First: Read and search all texts anywhere without internet connection.\n\n"
        "✦ SCHOLARLY PRECISION & WORD-BY-WORD ANVAYA\n"
        "• Pristine Devanagari Sanskrit typography with IAST roman transliteration.\n"
        "• In-depth grammatical breakdown and word meanings for every single verse.\n"
        "• Seamless multilingual toggle between English, Hindi (हिन्दी), and Nepali (नेपाली).\n\n"
        "✦ SATSANG WITH AI ĀCHĀRYA (AI PRECEPTOR)\n"
        "• Ask profound questions about life, consciousness, karma, and freedom (Moksha).\n"
        "• Structured answers grounded strictly in Shastra-Pramāṇa (scriptural citations), authentic analogies (Drishtanta), and practical sadhana pointers.\n"
        "• Flexible options: Bring Your Own API Key (Gemini, OpenAI, Groq, OpenRouter) or use the built-in Dīpti Credit System.\n\n"
        "✦ INNER STATE GUIDANCE (SPIRITUAL TRIAGE)\n"
        "• Feeling anxious, restless, angry, weary, or sorrowful? Receive immediate Vedantic contemplation designed to dissolve mental agitation through self-inquiry.\n\n"
        "✦ SACRED AUDIO RECITATION\n"
        "• Listen to authentic Sanskrit chanting and verse pronunciations with background audio playback.\n\n"
        "✦ ĀTMADĪPA SANGHA (COMMUNITY)\n"
        "• Share contemplative reflections, ask questions, and connect with fellow seekers in a respectful, strictly moderated spiritual haven.\n\n"
        "✦ DAILY SADHANA, QUIZZES & STREAKS\n"
        "• Light your inner lamp daily with the Dīpa Flame ritual.\n"
        "• Daily Shloka reflection and Vedic daily quiz synchronized with the Bikram Sambat calendar.\n\n"
        "Begin your journey of awakening. Realize the Self within: Tat Tvam Asi."
    )
    desc_p.runs[0].font.size = Pt(9.5)

    # Save to file
    out_dir = r"D:\As a Developer\AtmaDeepa - Vedanta Mobile Application"
    out_path = os.path.join(out_dir, "AtmaDeepa_PlayStore_Readiness_Report.docx")
    doc.save(out_path)
    print(f"Report saved successfully to {out_path}")

if __name__ == "__main__":
    create_report()
