-- 1) Drop duplicate avatars storage policies (keep avatars_owner_* set)
DROP POLICY IF EXISTS "avatars_user_insert" ON storage.objects;
DROP POLICY IF EXISTS "avatars_user_update" ON storage.objects;
DROP POLICY IF EXISTS "avatars_user_delete" ON storage.objects;

-- 2) Protect submitter PII on jobs (column-level): revoke from anon/authenticated
REVOKE SELECT (submitter_email, submitter_name) ON public.jobs FROM anon, authenticated;

-- Admin-only SECURITY DEFINER fn to fetch submitter info for given job ids
CREATE OR REPLACE FUNCTION public.admin_get_job_submitters(_job_ids uuid[])
RETURNS TABLE(job_id uuid, submitter_name text, submitter_email text)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = public
AS $$
  SELECT j.id, j.submitter_name, j.submitter_email
  FROM public.jobs j
  WHERE j.id = ANY(_job_ids)
    AND public.has_role(auth.uid(), 'admin'::app_role);
$$;

REVOKE EXECUTE ON FUNCTION public.admin_get_job_submitters(uuid[]) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_get_job_submitters(uuid[]) TO authenticated;

-- 3) Set search_path on email queue helper functions (mutable search_path lint)
ALTER FUNCTION public.enqueue_email(text, jsonb) SET search_path = public, pgmq;
ALTER FUNCTION public.delete_email(text, bigint) SET search_path = public, pgmq;
ALTER FUNCTION public.read_email_batch(text, integer, integer) SET search_path = public, pgmq;
ALTER FUNCTION public.move_to_dlq(text, text, bigint, jsonb) SET search_path = public, pgmq;

-- 4) Revoke EXECUTE from anon/authenticated on SECURITY DEFINER functions not meant for clients
REVOKE EXECUTE ON FUNCTION public.enqueue_email(text, jsonb) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.delete_email(text, bigint) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.read_email_batch(text, integer, integer) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.move_to_dlq(text, text, bigint, jsonb) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.get_company_contact(uuid) FROM anon;