-- Remove samsung_ultra from subscription_plan enum
-- First ensure no rows use it
UPDATE public.profiles SET subscription_plan = 'free' WHERE subscription_plan::text = 'samsung_ultra';

-- Recreate enum without samsung_ultra
ALTER TYPE public.subscription_plan RENAME TO subscription_plan_old;

CREATE TYPE public.subscription_plan AS ENUM ('free', 'pro', 'premium');

ALTER TABLE public.profiles
  ALTER COLUMN subscription_plan DROP DEFAULT,
  ALTER COLUMN subscription_plan TYPE public.subscription_plan
    USING (CASE WHEN subscription_plan::text IN ('free','pro','premium')
                THEN subscription_plan::text
                ELSE 'free' END)::public.subscription_plan,
  ALTER COLUMN subscription_plan SET DEFAULT 'free'::public.subscription_plan;

ALTER TABLE public.companies
  ALTER COLUMN subscription_plan DROP DEFAULT,
  ALTER COLUMN subscription_plan TYPE public.subscription_plan
    USING (CASE WHEN subscription_plan::text IN ('free','pro','premium')
                THEN subscription_plan::text
                ELSE 'free' END)::public.subscription_plan,
  ALTER COLUMN subscription_plan SET DEFAULT 'free'::public.subscription_plan;

ALTER TABLE public.subscriptions
  ALTER COLUMN plan_name TYPE public.subscription_plan
    USING (CASE WHEN plan_name::text IN ('free','pro','premium')
                THEN plan_name::text
                ELSE 'free' END)::public.subscription_plan;

DROP TYPE public.subscription_plan_old;