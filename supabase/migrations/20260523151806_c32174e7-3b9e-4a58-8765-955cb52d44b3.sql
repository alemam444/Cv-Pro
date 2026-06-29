
-- job_applications: prevent self-escalation of status/rejection_reason
DROP POLICY IF EXISTS apps_update_self_or_company_or_admin ON public.job_applications;

CREATE POLICY apps_update_owner_limited
ON public.job_applications
FOR UPDATE
USING (auth.uid() = user_id)
WITH CHECK (
  auth.uid() = user_id
  AND status = (SELECT status FROM public.job_applications ja WHERE ja.id = job_applications.id)
  AND rejection_reason IS NOT DISTINCT FROM (SELECT rejection_reason FROM public.job_applications ja WHERE ja.id = job_applications.id)
  AND improvement_suggestions IS NOT DISTINCT FROM (SELECT improvement_suggestions FROM public.job_applications ja WHERE ja.id = job_applications.id)
);

CREATE POLICY apps_update_company_or_admin
ON public.job_applications
FOR UPDATE
USING (
  has_role(auth.uid(), 'admin'::app_role)
  OR EXISTS (
    SELECT 1 FROM public.jobs j
    JOIN public.companies c ON c.id = j.company_id
    WHERE j.id = job_applications.job_id AND c.user_id = auth.uid()
  )
)
WITH CHECK (
  has_role(auth.uid(), 'admin'::app_role)
  OR EXISTS (
    SELECT 1 FROM public.jobs j
    JOIN public.companies c ON c.id = j.company_id
    WHERE j.id = job_applications.job_id AND c.user_id = auth.uid()
  )
);

-- companies: enforce status cannot be changed by owner via WITH CHECK
DROP POLICY IF EXISTS companies_update_own ON public.companies;

CREATE POLICY companies_update_own
ON public.companies
FOR UPDATE
USING ((auth.uid() = user_id) OR has_role(auth.uid(), 'admin'::app_role))
WITH CHECK (
  has_role(auth.uid(), 'admin'::app_role)
  OR (
    auth.uid() = user_id
    AND status = (SELECT status FROM public.companies c WHERE c.id = companies.id)
  )
);

-- jobs: enforce status/rejection_reason cannot be changed by company owner via WITH CHECK
DROP POLICY IF EXISTS jobs_update_company_owner_or_admin ON public.jobs;

CREATE POLICY jobs_update_company_owner_or_admin
ON public.jobs
FOR UPDATE
USING (
  has_role(auth.uid(), 'admin'::app_role)
  OR EXISTS (SELECT 1 FROM public.companies c WHERE c.id = jobs.company_id AND c.user_id = auth.uid())
)
WITH CHECK (
  has_role(auth.uid(), 'admin'::app_role)
  OR (
    EXISTS (SELECT 1 FROM public.companies c WHERE c.id = jobs.company_id AND c.user_id = auth.uid())
    AND status = (SELECT status FROM public.jobs j WHERE j.id = jobs.id)
    AND rejection_reason IS NOT DISTINCT FROM (SELECT rejection_reason FROM public.jobs j WHERE j.id = jobs.id)
  )
);

-- Storage: restrict listing of public 'avatars' bucket to owners/admins
-- Files are stored under a folder named after the user's id: {user_id}/...
DROP POLICY IF EXISTS "Avatar images are publicly accessible" ON storage.objects;
DROP POLICY IF EXISTS "Public avatars are viewable" ON storage.objects;
DROP POLICY IF EXISTS "avatars_public_select" ON storage.objects;

CREATE POLICY "avatars_owner_or_admin_select"
ON storage.objects
FOR SELECT
USING (
  bucket_id = 'avatars'
  AND (
    auth.uid()::text = (storage.foldername(name))[1]
    OR public.has_role(auth.uid(), 'admin'::app_role)
  )
);

CREATE POLICY "avatars_owner_insert"
ON storage.objects
FOR INSERT
WITH CHECK (
  bucket_id = 'avatars'
  AND auth.uid()::text = (storage.foldername(name))[1]
);

CREATE POLICY "avatars_owner_update"
ON storage.objects
FOR UPDATE
USING (
  bucket_id = 'avatars'
  AND auth.uid()::text = (storage.foldername(name))[1]
);

CREATE POLICY "avatars_owner_delete"
ON storage.objects
FOR DELETE
USING (
  bucket_id = 'avatars'
  AND auth.uid()::text = (storage.foldername(name))[1]
);
