-- 1) user_roles: explicit admin-only INSERT/UPDATE/DELETE; keep SELECT for own
DROP POLICY IF EXISTS roles_admin_manage ON public.user_roles;

CREATE POLICY user_roles_admin_insert ON public.user_roles
  FOR INSERT TO authenticated
  WITH CHECK (public.has_role(auth.uid(), 'admin'));

CREATE POLICY user_roles_admin_update ON public.user_roles
  FOR UPDATE TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));

CREATE POLICY user_roles_admin_delete ON public.user_roles
  FOR DELETE TO authenticated
  USING (public.has_role(auth.uid(), 'admin'));

-- 2) notifications: allow owners to delete their own
CREATE POLICY notif_delete_own ON public.notifications
  FOR DELETE TO authenticated
  USING (auth.uid() = user_id);

-- 3) companies: restrict table SELECT to owner/admin and expose only safe
--    columns publicly through a view (used by job browsing pages).
DROP POLICY IF EXISTS companies_select_approved_or_owner ON public.companies;

CREATE POLICY companies_select_owner_or_admin ON public.companies
  FOR SELECT
  USING (auth.uid() = user_id OR public.has_role(auth.uid(), 'admin'));

CREATE OR REPLACE VIEW public.companies_public
WITH (security_invoker = false) AS
SELECT id, name, logo, address, contract_type, status, created_at
FROM public.companies
WHERE status = 'approved';

GRANT SELECT ON public.companies_public TO anon, authenticated;

-- 4) realtime.messages: scope channel subscriptions to the user's own topic.
--    Our app uses postgres_changes (which respects table RLS on notifications),
--    but we add a strict policy so broadcast/presence subscriptions cannot
--    leak across users in the future.
ALTER TABLE realtime.messages ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users receive only their own topic" ON realtime.messages;
CREATE POLICY "Users receive only their own topic"
ON realtime.messages
FOR SELECT
TO authenticated
USING (
  topic = 'notif-' || auth.uid()::text
);

DROP POLICY IF EXISTS "Users send only on their own topic" ON realtime.messages;
CREATE POLICY "Users send only on their own topic"
ON realtime.messages
FOR INSERT
TO authenticated
WITH CHECK (
  topic = 'notif-' || auth.uid()::text
);