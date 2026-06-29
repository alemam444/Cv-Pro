ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS job_search_count integer NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS job_search_reset_at timestamptz NOT NULL DEFAULT now();