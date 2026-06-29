-- New enum for Paymob plan periods (distinct from existing subscription_plan tier enum)
DO $$ BEGIN
  CREATE TYPE public.plan_period AS ENUM ('monthly', 'quarterly', 'annual');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

-- Extend subscriptions with Paymob tracking
ALTER TABLE public.subscriptions
  ADD COLUMN IF NOT EXISTS plan_type public.plan_period,
  ADD COLUMN IF NOT EXISTS paymob_order_id TEXT,
  ADD COLUMN IF NOT EXISTS paymob_transaction_id TEXT;

CREATE INDEX IF NOT EXISTS idx_subscriptions_paymob_order ON public.subscriptions(paymob_order_id);
CREATE INDEX IF NOT EXISTS idx_subscriptions_user ON public.subscriptions(user_id);

-- Extend payments with Paymob tracking
ALTER TABLE public.payments
  ADD COLUMN IF NOT EXISTS paymob_order_id TEXT;

-- Rename transaction_id semantics: keep existing column but ensure index
CREATE INDEX IF NOT EXISTS idx_payments_paymob_order ON public.payments(paymob_order_id);
CREATE INDEX IF NOT EXISTS idx_payments_transaction ON public.payments(transaction_id);
CREATE INDEX IF NOT EXISTS idx_payments_user ON public.payments(user_id);