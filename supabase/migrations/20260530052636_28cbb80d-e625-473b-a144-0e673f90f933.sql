
-- 1) Companies: hide email + phone_whatsapp from anon
REVOKE SELECT ON public.companies FROM anon;
GRANT SELECT (id, user_id, name, logo, address, contract_type, status, subscription_plan, created_at, updated_at) ON public.companies TO anon;
-- authenticated keeps full SELECT (already granted via defaults); ensure explicit
GRANT SELECT ON public.companies TO authenticated;

-- 2) Coupons: remove public SELECT, add redeem RPC
DROP POLICY IF EXISTS coupons_select_active ON public.coupons;
REVOKE SELECT ON public.coupons FROM anon, authenticated;

CREATE OR REPLACE FUNCTION public.redeem_coupon(_code text)
RETURNS TABLE(code text, discount_percent integer, description text)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT c.code, c.discount_percent, c.description
  FROM public.coupons c
  WHERE upper(c.code) = upper(_code)
    AND c.is_active = true
    AND (c.expires_at IS NULL OR c.expires_at > now())
    AND (c.max_uses IS NULL OR c.uses_count < c.max_uses)
  LIMIT 1;
$$;

REVOKE ALL ON FUNCTION public.redeem_coupon(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.redeem_coupon(text) TO anon, authenticated;

-- 3) Fix search_path on pgmq wrapper functions
ALTER FUNCTION public.enqueue_email(text, jsonb) SET search_path = public;
ALTER FUNCTION public.delete_email(text, bigint) SET search_path = public;
ALTER FUNCTION public.read_email_batch(text, integer, integer) SET search_path = public;
ALTER FUNCTION public.move_to_dlq(text, text, bigint, jsonb) SET search_path = public;
