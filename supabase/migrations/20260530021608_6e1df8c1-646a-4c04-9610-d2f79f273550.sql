
CREATE TABLE public.coupons (
  id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  code text NOT NULL UNIQUE,
  discount_percent integer NOT NULL DEFAULT 0,
  description text,
  is_active boolean NOT NULL DEFAULT true,
  expires_at timestamp with time zone,
  max_uses integer,
  uses_count integer NOT NULL DEFAULT 0,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

GRANT SELECT ON public.coupons TO anon, authenticated;
GRANT ALL ON public.coupons TO service_role;

ALTER TABLE public.coupons ENABLE ROW LEVEL SECURITY;

CREATE POLICY "coupons_select_active" ON public.coupons
  FOR SELECT USING (is_active = true AND (expires_at IS NULL OR expires_at > now()));

CREATE POLICY "coupons_admin_manage" ON public.coupons
  FOR ALL USING (has_role(auth.uid(), 'admin'::app_role));

INSERT INTO public.coupons (code, discount_percent, description) VALUES
  ('CVPRO20', 20, 'خصم 20%'),
  ('WELCOME', 15, 'خصم ترحيبي'),
  ('IMAM50', 50, 'خصم 50%');
