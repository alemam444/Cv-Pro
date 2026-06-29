-- Make company_id nullable to allow aggregated jobs without a company record
ALTER TABLE public.jobs ALTER COLUMN company_id DROP NOT NULL;

-- Add new columns for the job aggregator feature
ALTER TABLE public.jobs
  ADD COLUMN IF NOT EXISTS apply_url text,
  ADD COLUMN IF NOT EXISTS submitter_name text,
  ADD COLUMN IF NOT EXISTS submitter_email text,
  ADD COLUMN IF NOT EXISTS submitted_by uuid,
  ADD COLUMN IF NOT EXISTS is_aggregated boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS is_sponsored boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS company_name text,
  ADD COLUMN IF NOT EXISTS company_logo text,
  ADD COLUMN IF NOT EXISTS category text,
  ADD COLUMN IF NOT EXISTS salary_range text,
  ADD COLUMN IF NOT EXISTS skills text[] NOT NULL DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS views_count integer NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS clicks_count integer NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS approved_at timestamptz;

-- Ensure data integrity: aggregated jobs need apply_url + company_name, company jobs need company_id
ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_source_check;
ALTER TABLE public.jobs ADD CONSTRAINT jobs_source_check CHECK (
  (is_aggregated = true AND apply_url IS NOT NULL AND company_name IS NOT NULL)
  OR (is_aggregated = false AND company_id IS NOT NULL)
);

-- RLS: allow any authenticated user to insert an aggregated job (status must be pending)
DROP POLICY IF EXISTS jobs_insert_aggregated ON public.jobs;
CREATE POLICY jobs_insert_aggregated ON public.jobs
  FOR INSERT
  TO authenticated
  WITH CHECK (
    is_aggregated = true
    AND status = 'pending'::job_status
    AND company_id IS NULL
    AND auth.uid() = submitted_by
    AND apply_url IS NOT NULL
    AND length(trim(company_name)) > 0
    AND length(trim(title)) > 0
  );

-- RLS: allow anonymous public to increment views/clicks counters on approved jobs only.
-- We do this via a SECURITY DEFINER function to avoid opening broad UPDATE on the table.
CREATE OR REPLACE FUNCTION public.increment_job_view(_job_id uuid)
RETURNS void
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
  UPDATE public.jobs SET views_count = views_count + 1
  WHERE id = _job_id AND status = 'approved'::job_status;
$$;

CREATE OR REPLACE FUNCTION public.increment_job_click(_job_id uuid)
RETURNS void
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
  UPDATE public.jobs SET clicks_count = clicks_count + 1
  WHERE id = _job_id AND status = 'approved'::job_status;
$$;

GRANT EXECUTE ON FUNCTION public.increment_job_view(uuid) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.increment_job_click(uuid) TO anon, authenticated;

-- When an admin approves a job, stamp approved_at via trigger
CREATE OR REPLACE FUNCTION public.set_job_approved_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
  IF NEW.status = 'approved'::job_status AND (OLD.status IS DISTINCT FROM NEW.status) THEN
    NEW.approved_at = now();
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_jobs_set_approved_at ON public.jobs;
CREATE TRIGGER trg_jobs_set_approved_at
BEFORE UPDATE ON public.jobs
FOR EACH ROW
EXECUTE FUNCTION public.set_job_approved_at();