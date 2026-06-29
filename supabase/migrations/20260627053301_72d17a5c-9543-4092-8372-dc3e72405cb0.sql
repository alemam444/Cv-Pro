
-- Fix cv_audits update policy: add WITH CHECK to prevent ownership transfer
DROP POLICY IF EXISTS audits_update ON public.cv_audits;
CREATE POLICY audits_update ON public.cv_audits
  FOR UPDATE TO authenticated
  USING (auth.uid() = user_id OR public.has_role(auth.uid(), 'admin'))
  WITH CHECK (auth.uid() = user_id OR public.has_role(auth.uid(), 'admin'));

-- Fix jobs update policy: add WITH CHECK to prevent reassigning to other companies
DROP POLICY IF EXISTS jobs_update ON public.jobs;
CREATE POLICY jobs_update ON public.jobs
  FOR UPDATE TO authenticated
  USING (
    public.has_role(auth.uid(), 'admin')
    OR EXISTS (SELECT 1 FROM public.companies c WHERE c.id = jobs.company_id AND c.user_id = auth.uid())
  )
  WITH CHECK (
    public.has_role(auth.uid(), 'admin')
    OR EXISTS (SELECT 1 FROM public.companies c WHERE c.id = jobs.company_id AND c.user_id = auth.uid())
  );

-- Restrict job_search_cache to service_role only (backend access)
DROP POLICY IF EXISTS jsc_select ON public.job_search_cache;
REVOKE SELECT, INSERT, UPDATE, DELETE ON public.job_search_cache FROM anon, authenticated;
