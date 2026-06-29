-- Add scraping/aggregation fields to jobs
ALTER TABLE public.jobs
  ADD COLUMN IF NOT EXISTS source text,
  ADD COLUMN IF NOT EXISTS job_id_original text,
  ADD COLUMN IF NOT EXISTS posted_at_source timestamptz,
  ADD COLUMN IF NOT EXISTS description_html text,
  ADD COLUMN IF NOT EXISTS dedupe_key text;

CREATE UNIQUE INDEX IF NOT EXISTS jobs_source_original_uniq
  ON public.jobs (source, job_id_original)
  WHERE source IS NOT NULL AND job_id_original IS NOT NULL;

CREATE INDEX IF NOT EXISTS jobs_dedupe_key_idx ON public.jobs (dedupe_key) WHERE dedupe_key IS NOT NULL;
CREATE INDEX IF NOT EXISTS jobs_source_idx ON public.jobs (source);

-- Allow service_role to insert aggregated jobs from server
DROP POLICY IF EXISTS jobs_insert_aggregated ON public.jobs;
CREATE POLICY jobs_insert_aggregated ON public.jobs FOR INSERT TO service_role WITH CHECK (true);

-- Job search cache table
CREATE TABLE IF NOT EXISTS public.job_search_cache (
  hash text PRIMARY KEY,
  job_ids uuid[] NOT NULL DEFAULT '{}',
  result_count integer NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now()
);

GRANT SELECT ON public.job_search_cache TO authenticated, anon;
GRANT ALL ON public.job_search_cache TO service_role;

ALTER TABLE public.job_search_cache ENABLE ROW LEVEL SECURITY;

CREATE POLICY job_search_cache_select_public ON public.job_search_cache
  FOR SELECT TO anon, authenticated USING (true);