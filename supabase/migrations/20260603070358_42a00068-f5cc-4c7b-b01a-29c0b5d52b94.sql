CREATE OR REPLACE FUNCTION public.has_role(_user_id uuid, _role app_role)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public'
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM public.user_roles
    WHERE user_id = _user_id AND role = _role
  )
$function$;

INSERT INTO public.user_roles (user_id, role)
VALUES ('66352c53-129a-41f8-9520-cf6a65f11dc0', 'admin')
ON CONFLICT (user_id, role) DO NOTHING;