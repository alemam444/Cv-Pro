-- Restore broad SELECT policy on companies (approved rows readable by all);
-- column-level revokes below prevent sensitive fields from leaking.
DROP POLICY IF EXISTS companies_select_owner_or_admin ON public.companies;

CREATE POLICY companies_select_approved_or_owner ON public.companies
  FOR SELECT
  USING (
    status = 'approved'
    OR auth.uid() = user_id
    OR public.has_role(auth.uid(), 'admin')
  );

-- Hide email + phone_whatsapp from direct table reads
REVOKE SELECT (email, phone_whatsapp) ON public.companies FROM anon, authenticated;

-- Switch the public view to security_invoker so it inherits RLS / permissions
DROP VIEW IF EXISTS public.companies_public;
CREATE VIEW public.companies_public
WITH (security_invoker = true) AS
SELECT id, name, logo, address, contract_type, status, created_at
FROM public.companies
WHERE status = 'approved';

GRANT SELECT ON public.companies_public TO anon, authenticated;

-- Dedicated getter for sensitive contact fields, callable only by owner/admin
CREATE OR REPLACE FUNCTION public.get_company_contact(_company_id uuid)
RETURNS TABLE(email text, phone_whatsapp text)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT c.email, c.phone_whatsapp
  FROM public.companies c
  WHERE c.id = _company_id
    AND (c.user_id = auth.uid() OR public.has_role(auth.uid(), 'admin'));
$$;

REVOKE ALL ON FUNCTION public.get_company_contact(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_company_contact(uuid) TO authenticated;