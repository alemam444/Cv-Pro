ALTER TABLE public.job_search_cache
  ADD COLUMN IF NOT EXISTS apify_count integer NOT NULL DEFAULT 0;