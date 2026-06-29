-- Lock down SECURITY DEFINER functions: revoke from PUBLIC/anon, grant only what's needed.

-- Trigger-only functions: no API callers needed
REVOKE ALL ON FUNCTION public.handle_new_user() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.set_updated_at() FROM PUBLIC, anon, authenticated;

-- has_role: used inside RLS policies; authenticated must execute, anon must not
REVOKE ALL ON FUNCTION public.has_role(uuid, public.app_role) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.has_role(uuid, public.app_role) TO authenticated;

-- get_company_contact: admins / company owners; authenticated only
REVOKE ALL ON FUNCTION public.get_company_contact(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_company_contact(uuid) TO authenticated;
