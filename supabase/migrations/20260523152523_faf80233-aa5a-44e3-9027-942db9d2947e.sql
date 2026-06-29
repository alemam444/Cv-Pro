
-- 1. Drop the broad public-read policy on avatars
DROP POLICY IF EXISTS avatars_public_read ON storage.objects;
DROP POLICY IF EXISTS "avatars_public_read" ON storage.objects;

-- 2. Restrict company contact columns at the column-privilege layer.
-- Public SELECT on approved companies is still allowed for non-sensitive columns,
-- but email/phone_whatsapp can only be read via public.get_company_contact (SECURITY DEFINER, owner/admin only).
REVOKE SELECT (email, phone_whatsapp) ON public.companies FROM anon, authenticated;
