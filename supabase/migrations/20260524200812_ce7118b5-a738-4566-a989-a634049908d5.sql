-- Revoke public access to sensitive contact columns on companies and submitter PII on jobs
REVOKE SELECT (email, phone_whatsapp) ON public.companies FROM anon, authenticated;

-- Ensure submitter PII on jobs is also revoked from authenticated (in addition to anon)
REVOKE SELECT (submitter_email, submitter_name) ON public.jobs FROM anon, authenticated;