-- RETIRED PROTOTYPE: the running application uses Firestore. Do not deploy this
-- schema as a new backend. Existing deployments must apply
-- migrations/20261019_secure_legacy_supabase.sql to close known access flaws.
-- See README.md and DATABASE_AUDIT.md for the supported architecture.

-- ==============================================================================
-- AtmaDeepa - Vedanta Mobile Application: Production Cloud Database Schema
-- Compatible with PostgreSQL 14+ and Supabase
-- Supports: Offline delta sync, full-text search, multi-language scripture layers,
--           granular editorial permissions (RLS), and audit versioning.
-- ==============================================================================

-- 1. EXTENSIONS
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_trgm"; -- Trigram search index support for Sanskrit & English

-- 2. TRIGGER FUNCTION: Update modified timestamp automatically
CREATE OR REPLACE FUNCTION trigger_set_timestamp()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- ------------------------------------------------------------------------------
-- 3. CONTENT RELEASES TABLE
-- Tracks published content versions so mobile devices know when an update is available.
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS content_releases (
    id SERIAL PRIMARY KEY,
    version_tag TEXT NOT NULL UNIQUE, -- e.g. '1.0.0', '1.1.0'
    release_title TEXT NOT NULL,
    release_notes TEXT DEFAULT '',
    checksum TEXT,
    is_active BOOLEAN DEFAULT true,
    published_by TEXT DEFAULT 'editor',
    published_at TIMESTAMPTZ DEFAULT NOW()
);

-- ------------------------------------------------------------------------------
-- 4. SCRIPTURES TABLE
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS scriptures (
    id TEXT PRIMARY KEY, -- e.g. 'isha', 'gita', 'tattvabodha'
    title_sanskrit TEXT NOT NULL,
    title_english TEXT NOT NULL,
    category TEXT NOT NULL CHECK (category IN ('UPANISHADS', 'BHAGAVAD_GITA', 'BRAHMA_SUTRAS', 'PRAKARANA_GRANTHAS')),
    veda_origin TEXT DEFAULT '',
    summary TEXT DEFAULT '',
    central_theme TEXT DEFAULT '',
    badge_symbol TEXT DEFAULT 'ॐ',
    author_or_rishi TEXT DEFAULT '',
    total_verses INT DEFAULT 0,
    total_chapters INT DEFAULT 1,
    sort_order INT DEFAULT 0,
    cover_asset_path TEXT,
    is_published BOOLEAN DEFAULT true,
    is_deleted BOOLEAN DEFAULT false, -- Soft delete for mobile delta sync
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_scriptures_category ON scriptures(category);
CREATE INDEX IF NOT EXISTS idx_scriptures_updated_at ON scriptures(updated_at);

CREATE TRIGGER set_timestamp_scriptures
BEFORE UPDATE ON scriptures
FOR EACH ROW
EXECUTE FUNCTION trigger_set_timestamp();

-- ------------------------------------------------------------------------------
-- 5. CHAPTERS TABLE
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS chapters (
    id TEXT PRIMARY KEY, -- e.g. 'gita_ch_1'
    scripture_id TEXT NOT NULL REFERENCES scriptures(id) ON DELETE CASCADE,
    chapter_number INT NOT NULL,
    title_sanskrit TEXT NOT NULL,
    title_english TEXT NOT NULL,
    summary TEXT DEFAULT '',
    verse_count INT DEFAULT 0,
    is_published BOOLEAN DEFAULT true,
    is_deleted BOOLEAN DEFAULT false,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE (scripture_id, chapter_number)
);

CREATE INDEX IF NOT EXISTS idx_chapters_scripture ON chapters(scripture_id);
CREATE INDEX IF NOT EXISTS idx_chapters_updated_at ON chapters(updated_at);

CREATE TRIGGER set_timestamp_chapters
BEFORE UPDATE ON chapters
FOR EACH ROW
EXECUTE FUNCTION trigger_set_timestamp();

-- ------------------------------------------------------------------------------
-- 6. VERSES TABLE (MANTRA / SHLOKA / SUTRA CORPUS)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS verses (
    id TEXT PRIMARY KEY, -- e.g. 'gita_1_1', 'isha_1'
    scripture_id TEXT NOT NULL REFERENCES scriptures(id) ON DELETE CASCADE,
    chapter_number INT NOT NULL DEFAULT 1,
    verse_number INT NOT NULL,
    chapter_title TEXT DEFAULT '',
    reference TEXT DEFAULT '',
    sanskrit_verse TEXT NOT NULL,
    transliteration TEXT DEFAULT '',
    anvaya TEXT DEFAULT '',
    word_breakdown_json JSONB DEFAULT '[]'::jsonb,
    as_it_is_meaning TEXT DEFAULT '',
    vedantic_explanation TEXT DEFAULT '',
    key_concepts_json JSONB DEFAULT '[]'::jsonb,
    is_mahavakya BOOLEAN DEFAULT false,
    mahavakya_text TEXT,
    contemplation_question TEXT DEFAULT '',
    audio_asset_url TEXT,
    translations_json JSONB DEFAULT '{}'::jsonb,
    sort_order INT DEFAULT 0,
    is_published BOOLEAN DEFAULT true,
    is_deleted BOOLEAN DEFAULT false,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE (scripture_id, chapter_number, verse_number)
);

CREATE INDEX IF NOT EXISTS idx_verses_lookup ON verses(scripture_id, chapter_number, verse_number);
CREATE INDEX IF NOT EXISTS idx_verses_mahavakya ON verses(is_mahavakya) WHERE is_mahavakya = true;
CREATE INDEX IF NOT EXISTS idx_verses_updated_at ON verses(updated_at);
CREATE INDEX IF NOT EXISTS idx_verses_sanskrit_trgm ON verses USING gin (sanskrit_verse gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_verses_translit_trgm ON verses USING gin (transliteration gin_trgm_ops);

CREATE TRIGGER set_timestamp_verses
BEFORE UPDATE ON verses
FOR EACH ROW
EXECUTE FUNCTION trigger_set_timestamp();

-- ------------------------------------------------------------------------------
-- 7. DICTIONARY & GLOSSARY ENTRIES
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS dictionary_entries (
    id TEXT PRIMARY KEY, -- e.g. 'atman', 'brahman', 'maya'
    sanskrit_word TEXT NOT NULL,
    transliteration TEXT NOT NULL,
    grammatical_category TEXT DEFAULT '',
    root_and_breakdown TEXT DEFAULT '',
    literal_meaning TEXT DEFAULT '',
    vedantic_meaning TEXT DEFAULT '',
    classical_analogy TEXT DEFAULT '',
    category TEXT DEFAULT '',
    key_verses_json JSONB DEFAULT '[]'::jsonb,
    translations_json JSONB DEFAULT '{}'::jsonb,
    is_published BOOLEAN DEFAULT true,
    is_deleted BOOLEAN DEFAULT false,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_dict_word ON dictionary_entries(sanskrit_word);
CREATE INDEX IF NOT EXISTS idx_dict_translit ON dictionary_entries(transliteration);
CREATE INDEX IF NOT EXISTS idx_dict_updated_at ON dictionary_entries(updated_at);

CREATE TRIGGER set_timestamp_dictionary
BEFORE UPDATE ON dictionary_entries
FOR EACH ROW
EXECUTE FUNCTION trigger_set_timestamp();

-- ------------------------------------------------------------------------------
-- 8. PHILOSOPHICAL CONCEPTS
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS concepts (
    id TEXT PRIMARY KEY,
    title TEXT NOT NULL,
    title_sanskrit TEXT DEFAULT '',
    transliteration TEXT DEFAULT '',
    definition TEXT NOT NULL,
    category TEXT DEFAULT '',
    scriptural_references_json JSONB DEFAULT '[]'::jsonb,
    translations_json JSONB DEFAULT '{}'::jsonb,
    is_published BOOLEAN DEFAULT true,
    is_deleted BOOLEAN DEFAULT false,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TRIGGER set_timestamp_concepts
BEFORE UPDATE ON concepts
FOR EACH ROW
EXECUTE FUNCTION trigger_set_timestamp();

-- ------------------------------------------------------------------------------
-- 9. ACHARYA FAQ & AUTHORITATIVE CANON
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS faqs (
    id TEXT PRIMARY KEY,
    question TEXT NOT NULL,
    answer TEXT NOT NULL,
    category TEXT DEFAULT '',
    scripture_references_json JSONB DEFAULT '[]'::jsonb,
    translations_json JSONB DEFAULT '{}'::jsonb,
    sort_order INT DEFAULT 0,
    is_published BOOLEAN DEFAULT true,
    is_deleted BOOLEAN DEFAULT false,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TRIGGER set_timestamp_faqs
BEFORE UPDATE ON faqs
FOR EACH ROW
EXECUTE FUNCTION trigger_set_timestamp();

-- ------------------------------------------------------------------------------
-- 10. ROW LEVEL SECURITY (RLS) POLICIES
-- Ensures public apps can only READ published scriptures,
-- while authenticated administrators can author and publish.
-- ------------------------------------------------------------------------------
ALTER TABLE content_releases ENABLE ROW LEVEL SECURITY;
ALTER TABLE scriptures ENABLE ROW LEVEL SECURITY;
ALTER TABLE chapters ENABLE ROW LEVEL SECURITY;
ALTER TABLE verses ENABLE ROW LEVEL SECURITY;
ALTER TABLE dictionary_entries ENABLE ROW LEVEL SECURITY;
ALTER TABLE concepts ENABLE ROW LEVEL SECURITY;
ALTER TABLE faqs ENABLE ROW LEVEL SECURITY;

-- Anonymous public read access for published, non-deleted records
CREATE POLICY "Public read published content_releases" ON content_releases FOR SELECT USING (is_active = true);
CREATE POLICY "Public read published scriptures" ON scriptures FOR SELECT USING (is_published = true AND is_deleted = false);
CREATE POLICY "Public read published chapters" ON chapters FOR SELECT USING (is_published = true AND is_deleted = false);
CREATE POLICY "Public read published verses" ON verses FOR SELECT USING (is_published = true AND is_deleted = false);
CREATE POLICY "Public read published dictionary" ON dictionary_entries FOR SELECT USING (is_published = true AND is_deleted = false);
CREATE POLICY "Public read published concepts" ON concepts FOR SELECT USING (is_published = true AND is_deleted = false);
CREATE POLICY "Public read published faqs" ON faqs FOR SELECT USING (is_published = true AND is_deleted = false);

-- Authenticated editors full access
CREATE POLICY "Admins full access content_releases" ON content_releases FOR ALL TO authenticated USING ((auth.jwt()->'app_metadata'->>'role') IN ('editor','publisher','admin')) WITH CHECK ((auth.jwt()->'app_metadata'->>'role') IN ('editor','publisher','admin'));
CREATE POLICY "Admins full access scriptures" ON scriptures FOR ALL TO authenticated USING ((auth.jwt()->'app_metadata'->>'role') IN ('editor','publisher','admin')) WITH CHECK ((auth.jwt()->'app_metadata'->>'role') IN ('editor','publisher','admin'));
CREATE POLICY "Admins full access chapters" ON chapters FOR ALL TO authenticated USING ((auth.jwt()->'app_metadata'->>'role') IN ('editor','publisher','admin')) WITH CHECK ((auth.jwt()->'app_metadata'->>'role') IN ('editor','publisher','admin'));
CREATE POLICY "Admins full access verses" ON verses FOR ALL TO authenticated USING ((auth.jwt()->'app_metadata'->>'role') IN ('editor','publisher','admin')) WITH CHECK ((auth.jwt()->'app_metadata'->>'role') IN ('editor','publisher','admin'));
CREATE POLICY "Admins full access dictionary" ON dictionary_entries FOR ALL TO authenticated USING ((auth.jwt()->'app_metadata'->>'role') IN ('editor','publisher','admin')) WITH CHECK ((auth.jwt()->'app_metadata'->>'role') IN ('editor','publisher','admin'));
CREATE POLICY "Admins full access concepts" ON concepts FOR ALL TO authenticated USING ((auth.jwt()->'app_metadata'->>'role') IN ('editor','publisher','admin')) WITH CHECK ((auth.jwt()->'app_metadata'->>'role') IN ('editor','publisher','admin'));
CREATE POLICY "Admins full access faqs" ON faqs FOR ALL TO authenticated USING ((auth.jwt()->'app_metadata'->>'role') IN ('editor','publisher','admin')) WITH CHECK ((auth.jwt()->'app_metadata'->>'role') IN ('editor','publisher','admin'));

-- ------------------------------------------------------------------------------
-- 11. DELTA SYNC STORED PROCEDURE
-- Called by the mobile application when syncing updates:
-- SELECT * FROM get_content_delta('2026-01-01T00:00:00Z');
-- ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION get_content_delta(since_timestamp TIMESTAMPTZ)
RETURNS JSONB AS $$
DECLARE
    result JSONB;
BEGIN
    SELECT jsonb_build_object(
        'scriptures', COALESCE((SELECT jsonb_agg(row_to_json(s)) FROM scriptures s WHERE s.updated_at > since_timestamp), '[]'::jsonb),
        'chapters', COALESCE((SELECT jsonb_agg(row_to_json(c)) FROM chapters c WHERE c.updated_at > since_timestamp), '[]'::jsonb),
        'verses', COALESCE((SELECT jsonb_agg(row_to_json(v)) FROM verses v WHERE v.updated_at > since_timestamp), '[]'::jsonb),
        'dictionary', COALESCE((SELECT jsonb_agg(row_to_json(d)) FROM dictionary_entries d WHERE d.updated_at > since_timestamp), '[]'::jsonb),
        'concepts', COALESCE((SELECT jsonb_agg(row_to_json(cp)) FROM concepts cp WHERE cp.updated_at > since_timestamp), '[]'::jsonb),
        'faqs', COALESCE((SELECT jsonb_agg(row_to_json(f)) FROM faqs f WHERE f.updated_at > since_timestamp), '[]'::jsonb),
        'server_timestamp', NOW()
    ) INTO result;
    RETURN result;
END;
$ LANGUAGE plpgsql SECURITY INVOKER SET search_path = public, pg_temp;

-- ==============================================================================
-- 12. PRIVATE USER DATA CLOUD SCHEMA (STRICT USER ISOLATION)
-- NOTE: User data is completely PRIVATE. Anonymous users have ZERO access.
-- Only the authenticated user whose token matches auth.uid() can read or write
-- their own bookmarks, reading positions, reflections, and settings.
-- ==============================================================================

-- 12.1 USER PROFILES
CREATE TABLE IF NOT EXISTS user_profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email TEXT NOT NULL,
    display_name TEXT DEFAULT '',
    avatar_url TEXT DEFAULT '',
    spiritual_intent TEXT DEFAULT '',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TRIGGER set_timestamp_user_profiles
BEFORE UPDATE ON user_profiles
FOR EACH ROW
EXECUTE FUNCTION trigger_set_timestamp();

-- Auto-provision user profile upon Supabase auth sign-up
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.user_profiles (id, email, display_name)
    VALUES (
        NEW.id,
        NEW.email,
        COALESCE(NEW.raw_user_meta_data->>'display_name', split_part(NEW.email, '@', 1))
    )
    ON CONFLICT (id) DO NOTHING;
    RETURN NEW;
END;
$ LANGUAGE plpgsql SECURITY INVOKER SET search_path = public, pg_temp;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
AFTER INSERT ON auth.users
FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- 12.2 PRIVATE USER BOOKMARKS
CREATE TABLE IF NOT EXISTS user_bookmarks (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    verse_id TEXT NOT NULL REFERENCES verses(id) ON DELETE CASCADE,
    tags JSONB DEFAULT '[]'::jsonb,
    note TEXT DEFAULT '',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE (user_id, verse_id)
);

CREATE INDEX IF NOT EXISTS idx_user_bookmarks_lookup ON user_bookmarks(user_id, verse_id);

CREATE TRIGGER set_timestamp_user_bookmarks
BEFORE UPDATE ON user_bookmarks
FOR EACH ROW
EXECUTE FUNCTION trigger_set_timestamp();

-- 12.3 PRIVATE USER READING POSITIONS
CREATE TABLE IF NOT EXISTS user_reading_positions (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    scripture_id TEXT NOT NULL REFERENCES scriptures(id) ON DELETE CASCADE,
    verse_id TEXT NOT NULL REFERENCES verses(id) ON DELETE CASCADE,
    chapter_number INT DEFAULT 1,
    scroll_offset REAL DEFAULT 0.0,
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE (user_id, scripture_id)
);

CREATE INDEX IF NOT EXISTS idx_user_positions_lookup ON user_reading_positions(user_id, scripture_id);

CREATE TRIGGER set_timestamp_user_reading_positions
BEFORE UPDATE ON user_reading_positions
FOR EACH ROW
EXECUTE FUNCTION trigger_set_timestamp();

-- 12.4 PRIVATE USER SETTINGS (Cloud backup of theme, font scale, languages, etc.)
CREATE TABLE IF NOT EXISTS user_settings (
    user_id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    theme_mode TEXT DEFAULT 'system',
    font_scale REAL DEFAULT 1.0,
    keep_awake BOOLEAN DEFAULT false,
    ui_language TEXT DEFAULT 'en',
    reading_language TEXT DEFAULT 'en',
    layer_order JSONB DEFAULT '[]'::jsonb,
    visible_layers JSONB DEFAULT '[]'::jsonb,
    speech_engine TEXT DEFAULT 'Device Voice',
    speech_voice TEXT DEFAULT 'Kore',
    pace TEXT DEFAULT 'Balanced',
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TRIGGER set_timestamp_user_settings
BEFORE UPDATE ON user_settings
FOR EACH ROW
EXECUTE FUNCTION trigger_set_timestamp();

-- 12.5 PRIVATE USER REFLECTIONS & NOTES (Nididhyasana personal journal)
CREATE TABLE IF NOT EXISTS user_reflections (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    verse_id TEXT NOT NULL REFERENCES verses(id) ON DELETE CASCADE,
    note_text TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_user_reflections_lookup ON user_reflections(user_id, verse_id);

CREATE TRIGGER set_timestamp_user_reflections
BEFORE UPDATE ON user_reflections
FOR EACH ROW
EXECUTE FUNCTION trigger_set_timestamp();

-- ------------------------------------------------------------------------------
-- 13. PRIVATE USER ROW LEVEL SECURITY (RLS) POLICIES
-- Zero anonymous access. Only authenticated user can access their own row.
-- ------------------------------------------------------------------------------
ALTER TABLE user_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_bookmarks ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_reading_positions ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_reflections ENABLE ROW LEVEL SECURITY;

-- 13.1 User Profiles RLS
CREATE POLICY "Users can only read own profile"
    ON user_profiles FOR SELECT
    TO authenticated
    USING (auth.uid() = id);

CREATE POLICY "Users can update own profile"
    ON user_profiles FOR UPDATE
    TO authenticated
    USING (auth.uid() = id)
    WITH CHECK (auth.uid() = id);

-- 13.2 User Bookmarks RLS
CREATE POLICY "Users can only read own bookmarks"
    ON user_bookmarks FOR SELECT
    TO authenticated
    USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own bookmarks"
    ON user_bookmarks FOR INSERT
    TO authenticated
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own bookmarks"
    ON user_bookmarks FOR UPDATE
    TO authenticated
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete own bookmarks"
    ON user_bookmarks FOR DELETE
    TO authenticated
    USING (auth.uid() = user_id);

-- 13.3 User Reading Positions RLS
CREATE POLICY "Users can read own reading positions"
    ON user_reading_positions FOR SELECT
    TO authenticated
    USING (auth.uid() = user_id);

CREATE POLICY "Users can insert/update own reading positions"
    ON user_reading_positions FOR ALL
    TO authenticated
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- 13.4 User Settings RLS
CREATE POLICY "Users can read own settings"
    ON user_settings FOR SELECT
    TO authenticated
    USING (auth.uid() = user_id);

CREATE POLICY "Users can upsert own settings"
    ON user_settings FOR ALL
    TO authenticated
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- 13.5 User Reflections RLS
CREATE POLICY "Users can read own reflections"
    ON user_reflections FOR SELECT
    TO authenticated
    USING (auth.uid() = user_id);

CREATE POLICY "Users can manage own reflections"
    ON user_reflections FOR ALL
    TO authenticated
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- ------------------------------------------------------------------------------
-- 14. PRIVATE USER CLOUD SYNC PROCEDURE
-- Secure atomic sync RPC: syncs local bookmarks and settings to cloud,
-- and returns merged cloud state. Strictly verifies auth.uid().
-- ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sync_user_private_data(
    p_bookmarks JSONB,
    p_positions JSONB,
    p_settings JSONB
)
RETURNS JSONB AS $$
DECLARE
    v_user_id UUID;
    v_item RECORD;
    v_result JSONB;
BEGIN
    v_user_id := auth.uid();
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Not authenticated. User data is strictly private.';
    END IF;

    -- Upsert bookmarks from mobile device
    IF p_bookmarks IS NOT NULL AND jsonb_array_length(p_bookmarks) > 0 THEN
        FOR v_item IN SELECT * FROM jsonb_to_recordset(p_bookmarks) AS x(verse_id TEXT, tags JSONB, note TEXT)
        LOOP
            INSERT INTO user_bookmarks (user_id, verse_id, tags, note, updated_at)
            VALUES (v_user_id, v_item.verse_id, COALESCE(v_item.tags, '[]'::jsonb), COALESCE(v_item.note, ''), NOW())
            ON CONFLICT (user_id, verse_id)
            DO UPDATE SET
                tags = EXCLUDED.tags,
                note = EXCLUDED.note,
                updated_at = NOW();
        END LOOP;
    END IF;

    -- Upsert reading positions
    IF p_positions IS NOT NULL AND jsonb_array_length(p_positions) > 0 THEN
        FOR v_item IN SELECT * FROM jsonb_to_recordset(p_positions) AS x(scripture_id TEXT, verse_id TEXT, chapter_number INT, scroll_offset REAL)
        LOOP
            INSERT INTO user_reading_positions (user_id, scripture_id, verse_id, chapter_number, scroll_offset, updated_at)
            VALUES (v_user_id, v_item.scripture_id, v_item.verse_id, COALESCE(v_item.chapter_number, 1), COALESCE(v_item.scroll_offset, 0.0), NOW())
            ON CONFLICT (user_id, scripture_id)
            DO UPDATE SET
                verse_id = EXCLUDED.verse_id,
                chapter_number = EXCLUDED.chapter_number,
                scroll_offset = EXCLUDED.scroll_offset,
                updated_at = NOW();
        END LOOP;
    END IF;

    -- Upsert user settings
    IF p_settings IS NOT NULL THEN
        INSERT INTO user_settings (
            user_id, theme_mode, font_scale, keep_awake, ui_language,
            reading_language, layer_order, visible_layers, updated_at
        )
        VALUES (
            v_user_id,
            COALESCE(p_settings->>'theme_mode', 'system'),
            COALESCE((p_settings->>'font_scale')::real, 1.0),
            COALESCE((p_settings->>'keep_awake')::boolean, false),
            COALESCE(p_settings->>'ui_language', 'en'),
            COALESCE(p_settings->>'reading_language', 'en'),
            COALESCE(p_settings->'layer_order', '[]'::jsonb),
            COALESCE(p_settings->'visible_layers', '[]'::jsonb),
            NOW()
        )
        ON CONFLICT (user_id)
        DO UPDATE SET
            theme_mode = EXCLUDED.theme_mode,
            font_scale = EXCLUDED.font_scale,
            keep_awake = EXCLUDED.keep_awake,
            ui_language = EXCLUDED.ui_language,
            reading_language = EXCLUDED.reading_language,
            layer_order = EXCLUDED.layer_order,
            visible_layers = EXCLUDED.visible_layers,
            updated_at = NOW();
    END IF;

    -- Return consolidated current private user state
    SELECT jsonb_build_object(
        'bookmarks', COALESCE((SELECT jsonb_agg(row_to_json(b)) FROM user_bookmarks b WHERE b.user_id = v_user_id), '[]'::jsonb),
        'positions', COALESCE((SELECT jsonb_agg(row_to_json(p)) FROM user_reading_positions p WHERE p.user_id = v_user_id), '[]'::jsonb),
        'settings', (SELECT row_to_json(s) FROM user_settings s WHERE s.user_id = v_user_id),
        'synced_at', NOW()
    ) INTO v_result;

    RETURN v_result;
END;
$ LANGUAGE plpgsql SECURITY INVOKER SET search_path = public, pg_temp;



-- Obsolete delta endpoint is not a supported public API.
REVOKE ALL ON FUNCTION public.get_content_delta(timestamptz) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.sync_user_private_data(jsonb,jsonb,jsonb) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.sync_user_private_data(jsonb,jsonb,jsonb) TO authenticated;
