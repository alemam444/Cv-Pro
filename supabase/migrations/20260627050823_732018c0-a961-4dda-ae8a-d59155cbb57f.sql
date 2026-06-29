
-- 1) SECURITY DEFINER cleanup ---------------------------------------------
-- Drop publicly-callable counter RPCs (now handled server-side via admin client)
DROP FUNCTION IF EXISTS public.increment_job_view(uuid);
DROP FUNCTION IF EXISTS public.increment_job_click(uuid);

-- Recreate these two as SECURITY INVOKER (they still call has_role which is DEFINER+revoked)
DROP FUNCTION IF EXISTS public.get_company_contact(uuid);
CREATE FUNCTION public.get_company_contact(_company_id uuid)
RETURNS TABLE(email text, phone_whatsapp text)
LANGUAGE plpgsql SECURITY INVOKER SET search_path = public AS $$
BEGIN
  IF NOT (EXISTS (SELECT 1 FROM public.user_roles WHERE user_id = auth.uid() AND role = 'admin')
          OR EXISTS (SELECT 1 FROM public.companies c WHERE c.id = _company_id AND c.user_id = auth.uid())) THEN
    RAISE EXCEPTION 'forbidden';
  END IF;
  RETURN QUERY SELECT c.email, c.phone_whatsapp FROM public.companies c WHERE c.id = _company_id;
END;
$$;
REVOKE ALL ON FUNCTION public.get_company_contact(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_company_contact(uuid) TO authenticated;

DROP FUNCTION IF EXISTS public.admin_get_job_submitters(uuid[]);
CREATE FUNCTION public.admin_get_job_submitters(_job_ids uuid[])
RETURNS TABLE(job_id uuid, submitter_name text, submitter_email text)
LANGUAGE plpgsql SECURITY INVOKER SET search_path = public AS $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.user_roles WHERE user_id = auth.uid() AND role = 'admin') THEN
    RAISE EXCEPTION 'forbidden';
  END IF;
  RETURN QUERY SELECT j.id AS job_id, j.submitter_name, j.submitter_email FROM public.jobs j WHERE j.id = ANY(_job_ids);
END;
$$;
REVOKE ALL ON FUNCTION public.admin_get_job_submitters(uuid[]) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_get_job_submitters(uuid[]) TO authenticated;

-- Trigger functions must not be callable via RPC
REVOKE ALL ON FUNCTION public.handle_new_user() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.set_updated_at() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.enqueue_email(text, jsonb) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.has_role(uuid, public.app_role) FROM PUBLIC, anon, authenticated;

-- 2) Lock companies SELECT to authenticated owners/admins (public uses companies_public view) -----
DROP POLICY IF EXISTS companies_select ON public.companies;
CREATE POLICY companies_select_owner_or_admin ON public.companies
  FOR SELECT TO authenticated
  USING (auth.uid() = user_id OR EXISTS (SELECT 1 FROM public.user_roles WHERE user_id = auth.uid() AND role = 'admin'));
REVOKE SELECT ON public.companies FROM anon;

-- 3) Replace contact_insert (always-true WITH CHECK) with validated policy ---
DROP POLICY IF EXISTS contact_insert ON public.contact_messages;
CREATE POLICY contact_insert_validated ON public.contact_messages
  FOR INSERT TO anon, authenticated
  WITH CHECK (
    length(btrim(name)) BETWEEN 1 AND 100
    AND length(btrim(email)) BETWEEN 3 AND 255
    AND length(btrim(message)) BETWEEN 1 AND 4000
    AND email LIKE '%@%.%'
  );

-- 4) user_roles: explicit per-op admin policies (no ALL/permissive insert path) ---
DROP POLICY IF EXISTS roles_admin_write ON public.user_roles;
CREATE POLICY user_roles_admin_insert ON public.user_roles
  FOR INSERT TO authenticated
  WITH CHECK (EXISTS (SELECT 1 FROM public.user_roles r WHERE r.user_id = auth.uid() AND r.role = 'admin'));
CREATE POLICY user_roles_admin_update ON public.user_roles
  FOR UPDATE TO authenticated
  USING (EXISTS (SELECT 1 FROM public.user_roles r WHERE r.user_id = auth.uid() AND r.role = 'admin'))
  WITH CHECK (EXISTS (SELECT 1 FROM public.user_roles r WHERE r.user_id = auth.uid() AND r.role = 'admin'));
CREATE POLICY user_roles_admin_delete ON public.user_roles
  FOR DELETE TO authenticated
  USING (EXISTS (SELECT 1 FROM public.user_roles r WHERE r.user_id = auth.uid() AND r.role = 'admin'));

-- 5) job_alert_seen RLS policies (owner-scoped via alert) ---
GRANT SELECT, INSERT, DELETE ON public.job_alert_seen TO authenticated;
CREATE POLICY alert_seen_select_own ON public.job_alert_seen
  FOR SELECT TO authenticated
  USING (EXISTS (SELECT 1 FROM public.job_alerts a WHERE a.id = alert_id AND a.user_id = auth.uid()));
CREATE POLICY alert_seen_insert_own ON public.job_alert_seen
  FOR INSERT TO authenticated
  WITH CHECK (EXISTS (SELECT 1 FROM public.job_alerts a WHERE a.id = alert_id AND a.user_id = auth.uid()));
CREATE POLICY alert_seen_delete_own ON public.job_alert_seen
  FOR DELETE TO authenticated
  USING (EXISTS (SELECT 1 FROM public.job_alerts a WHERE a.id = alert_id AND a.user_id = auth.uid()));

-- 6) Storage policies for the three buckets ---
-- avatars: user uploads under <auth.uid()>/...  (bucket is public for reads)
CREATE POLICY avatars_public_read ON storage.objects
  FOR SELECT TO anon, authenticated
  USING (bucket_id = 'avatars');
CREATE POLICY avatars_owner_insert ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (bucket_id = 'avatars' AND auth.uid()::text = (storage.foldername(name))[1]);
CREATE POLICY avatars_owner_update ON storage.objects
  FOR UPDATE TO authenticated
  USING (bucket_id = 'avatars' AND auth.uid()::text = (storage.foldername(name))[1])
  WITH CHECK (bucket_id = 'avatars' AND auth.uid()::text = (storage.foldername(name))[1]);
CREATE POLICY avatars_owner_delete ON storage.objects
  FOR DELETE TO authenticated
  USING (bucket_id = 'avatars' AND auth.uid()::text = (storage.foldername(name))[1]);

-- article-images: public read, admin-only writes
CREATE POLICY article_images_public_read ON storage.objects
  FOR SELECT TO anon, authenticated
  USING (bucket_id = 'article-images');
CREATE POLICY article_images_admin_insert ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (bucket_id = 'article-images' AND EXISTS (SELECT 1 FROM public.user_roles WHERE user_id = auth.uid() AND role = 'admin'));
CREATE POLICY article_images_admin_update ON storage.objects
  FOR UPDATE TO authenticated
  USING (bucket_id = 'article-images' AND EXISTS (SELECT 1 FROM public.user_roles WHERE user_id = auth.uid() AND role = 'admin'))
  WITH CHECK (bucket_id = 'article-images' AND EXISTS (SELECT 1 FROM public.user_roles WHERE user_id = auth.uid() AND role = 'admin'));
CREATE POLICY article_images_admin_delete ON storage.objects
  FOR DELETE TO authenticated
  USING (bucket_id = 'article-images' AND EXISTS (SELECT 1 FROM public.user_roles WHERE user_id = auth.uid() AND role = 'admin'));

-- cv-audits: private; uploads + reads + deletes scoped to owning user folder
CREATE POLICY cv_audits_owner_read ON storage.objects
  FOR SELECT TO authenticated
  USING (
    bucket_id = 'cv-audits'
    AND (
      auth.uid()::text = (storage.foldername(name))[1]
      OR EXISTS (SELECT 1 FROM public.user_roles WHERE user_id = auth.uid() AND role = 'admin')
    )
  );
CREATE POLICY cv_audits_owner_insert ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (bucket_id = 'cv-audits' AND auth.uid()::text = (storage.foldername(name))[1]);
CREATE POLICY cv_audits_owner_delete ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'cv-audits'
    AND (
      auth.uid()::text = (storage.foldername(name))[1]
      OR EXISTS (SELECT 1 FROM public.user_roles WHERE user_id = auth.uid() AND role = 'admin')
    )
  );
