-- Update has_role to also consider samsung_ultra subscription plan as admin equivalent
CREATE OR REPLACE FUNCTION public.has_role(_user_id uuid, _role app_role)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.user_roles
    WHERE user_id = _user_id
      AND role = _role
  )
  OR (
    _role = 'admin'::app_role
    AND EXISTS (
      SELECT 1
      FROM public.profiles
      WHERE id = _user_id
        AND subscription_plan = 'samsung_ultra'
    )
  )
$$;