-- Only for installations that previously deployed database_schema.sql.
-- The active application uses Firestore. This is a containment migration, not
-- a second supported sync implementation. Apply in a transaction as DB owner.
BEGIN;
DO $$
DECLARE table_name text;
BEGIN
  FOREACH table_name IN ARRAY ARRAY['content_releases','scriptures','chapters','verses','dictionary_entries','concepts','faqs'] LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I',
      CASE table_name WHEN 'dictionary_entries' THEN 'Admins full access dictionary' ELSE 'Admins full access ' || table_name END, table_name);
    EXECUTE format('DROP POLICY IF EXISTS editorial_access ON public.%I', table_name);
    -- app_metadata is assigned by trusted Auth admins, unlike user_metadata.
    EXECUTE format('CREATE POLICY editorial_access ON public.%I FOR ALL TO authenticated USING ((auth.jwt()->''app_metadata''->>''role'') IN (''editor'',''publisher'',''admin'')) WITH CHECK ((auth.jwt()->''app_metadata''->>''role'') IN (''editor'',''publisher'',''admin''))', table_name);
  END LOOP;
END $$;
-- The original definer delta RPC leaked drafts/deleted rows. Disable this
-- obsolete endpoint until a separately designed Supabase release API exists.
REVOKE ALL ON FUNCTION public.get_content_delta(timestamptz) FROM PUBLIC, anon, authenticated;
ALTER FUNCTION public.get_content_delta(timestamptz) SECURITY INVOKER;
ALTER FUNCTION public.get_content_delta(timestamptz) SET search_path = public, pg_temp;
ALTER FUNCTION public.sync_user_private_data(jsonb,jsonb,jsonb) SECURITY INVOKER;
ALTER FUNCTION public.sync_user_private_data(jsonb,jsonb,jsonb) SET search_path = public, pg_temp;
REVOKE ALL ON FUNCTION public.sync_user_private_data(jsonb,jsonb,jsonb) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.sync_user_private_data(jsonb,jsonb,jsonb) TO authenticated;
ALTER FUNCTION public.handle_new_user() SET search_path = public, pg_temp;
REVOKE ALL ON FUNCTION public.handle_new_user() FROM PUBLIC, anon, authenticated;
COMMIT;
