DROP POLICY IF EXISTS roles_select_own ON public.user_roles;

CREATE POLICY roles_select_own
ON public.user_roles
FOR SELECT
TO public
USING (auth.uid() = user_id);

NOTIFY pgrst, 'reload schema';