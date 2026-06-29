
-- 1) Hide submitter PII from public/auth users via column-level SELECT revoke.
-- admin access goes through admin_get_job_submitters() RPC (SECURITY DEFINER).
REVOKE SELECT (submitter_email, submitter_name) ON public.jobs FROM anon, authenticated;

-- 2) Lock down SECURITY DEFINER functions that should not be callable via the public API.
REVOKE EXECUTE ON FUNCTION public.enqueue_email(text, jsonb) FROM anon, authenticated, public;
REVOKE EXECUTE ON FUNCTION public.read_email_batch(text, integer, integer) FROM anon, authenticated, public;
REVOKE EXECUTE ON FUNCTION public.delete_email(text, bigint) FROM anon, authenticated, public;
REVOKE EXECUTE ON FUNCTION public.move_to_dlq(text, text, bigint, jsonb) FROM anon, authenticated, public;
REVOKE EXECUTE ON FUNCTION public.handle_new_user() FROM anon, authenticated, public;
REVOKE EXECUTE ON FUNCTION public.set_job_approved_at() FROM anon, authenticated, public;
REVOKE EXECUTE ON FUNCTION public.set_updated_at() FROM anon, authenticated, public;

-- Admin-gated helpers: not needed for anon
REVOKE EXECUTE ON FUNCTION public.admin_get_job_submitters(uuid[]) FROM anon, public;
REVOKE EXECUTE ON FUNCTION public.get_company_contact(uuid) FROM anon, public;
GRANT EXECUTE ON FUNCTION public.admin_get_job_submitters(uuid[]) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_company_contact(uuid) TO authenticated;

-- increment_job_view / increment_job_click are used on public job pages by anonymous visitors — keep accessible.
-- has_role is invoked from RLS expressions for both roles — keep accessible.
