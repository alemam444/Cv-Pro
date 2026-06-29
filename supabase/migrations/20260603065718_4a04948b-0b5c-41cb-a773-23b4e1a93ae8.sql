-- Add 'samsung_ultra' to the subscription_plan enum as a special unlimited tier
ALTER TYPE public.subscription_plan ADD VALUE IF NOT EXISTS 'samsung_ultra';