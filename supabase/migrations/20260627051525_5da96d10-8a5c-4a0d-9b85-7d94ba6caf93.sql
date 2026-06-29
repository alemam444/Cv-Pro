
-- Fix 1: Remove public bucket listing — public files remain accessible via CDN URL.
DROP POLICY IF EXISTS avatars_public_read ON storage.objects;
DROP POLICY IF EXISTS article_images_public_read ON storage.objects;

-- Fix 2: Harden user_roles admin policies via SECURITY DEFINER has_role()
DROP POLICY IF EXISTS user_roles_admin_insert ON public.user_roles;
DROP POLICY IF EXISTS user_roles_admin_update ON public.user_roles;
DROP POLICY IF EXISTS user_roles_admin_delete ON public.user_roles;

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

-- Defense-in-depth trigger: block any non-service-role attempt to grant 'admin'
-- unless the caller is already an admin. Bootstrapping happens via migration/service_role only.
CREATE OR REPLACE FUNCTION public.guard_admin_role_grant()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NEW.role = 'admin'::app_role THEN
    IF auth.uid() IS NULL THEN
      -- service_role / migration path
      RETURN NEW;
    END IF;
    IF NOT public.has_role(auth.uid(), 'admin') THEN
      RAISE EXCEPTION 'Only existing admins can grant the admin role';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS guard_admin_role_grant_trg ON public.user_roles;
CREATE TRIGGER guard_admin_role_grant_trg
  BEFORE INSERT OR UPDATE ON public.user_roles
  FOR EACH ROW EXECUTE FUNCTION public.guard_admin_role_grant();

REVOKE EXECUTE ON FUNCTION public.guard_admin_role_grant() FROM PUBLIC, anon, authenticated;
