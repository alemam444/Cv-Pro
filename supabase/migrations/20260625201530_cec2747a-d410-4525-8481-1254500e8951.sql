
-- Companies: add fields for employer portal
ALTER TABLE public.companies
  ADD COLUMN IF NOT EXISTS description text,
  ADD COLUMN IF NOT EXISTS industry text,
  ADD COLUMN IF NOT EXISTS is_verified boolean NOT NULL DEFAULT false;

-- Jobs: add industry + application deadline
ALTER TABLE public.jobs
  ADD COLUMN IF NOT EXISTS industry text,
  ADD COLUMN IF NOT EXISTS application_deadline date;

CREATE INDEX IF NOT EXISTS jobs_industry_idx ON public.jobs (industry) WHERE industry IS NOT NULL;
CREATE INDEX IF NOT EXISTS jobs_company_id_idx ON public.jobs (company_id) WHERE company_id IS NOT NULL;

-- Ensure employer can manage own jobs (insert/update/delete jobs tied to their company)
DROP POLICY IF EXISTS "Employers can insert their jobs" ON public.jobs;
CREATE POLICY "Employers can insert their jobs" ON public.jobs
  FOR INSERT TO authenticated
  WITH CHECK (
    company_id IS NOT NULL AND EXISTS (
      SELECT 1 FROM public.companies c
      WHERE c.id = jobs.company_id AND c.user_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS "Employers can update their jobs" ON public.jobs;
CREATE POLICY "Employers can update their jobs" ON public.jobs
  FOR UPDATE TO authenticated
  USING (
    company_id IS NOT NULL AND EXISTS (
      SELECT 1 FROM public.companies c
      WHERE c.id = jobs.company_id AND c.user_id = auth.uid()
    )
  )
  WITH CHECK (
    company_id IS NOT NULL AND EXISTS (
      SELECT 1 FROM public.companies c
      WHERE c.id = jobs.company_id AND c.user_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS "Employers can delete their jobs" ON public.jobs;
CREATE POLICY "Employers can delete their jobs" ON public.jobs
  FOR DELETE TO authenticated
  USING (
    company_id IS NOT NULL AND EXISTS (
      SELECT 1 FROM public.companies c
      WHERE c.id = jobs.company_id AND c.user_id = auth.uid()
    )
  );
