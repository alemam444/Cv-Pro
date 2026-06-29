
REVOKE UPDATE (is_banned, subscription_plan, subscription_expires_at) ON public.profiles FROM authenticated, anon;

REVOKE UPDATE (status) ON public.companies FROM authenticated, anon;

DROP POLICY IF EXISTS companies_insert_self ON public.companies;
CREATE POLICY companies_insert_self ON public.companies FOR INSERT
  WITH CHECK (auth.uid() = user_id AND status = 'pending');

REVOKE UPDATE (status, rejection_reason) ON public.jobs FROM authenticated, anon;

DROP POLICY IF EXISTS jobs_insert_company_owner ON public.jobs;
CREATE POLICY jobs_insert_company_owner ON public.jobs FOR INSERT
  WITH CHECK (
    status = 'pending'
    AND EXISTS (SELECT 1 FROM public.companies c WHERE c.id = company_id AND c.user_id = auth.uid())
  );

DROP POLICY IF EXISTS test_insert_self ON public.testimonials;
CREATE POLICY test_insert_self ON public.testimonials FOR INSERT
  WITH CHECK (auth.uid() = user_id AND status = 'pending');

DROP POLICY IF EXISTS comments_insert_self ON public.comments;
CREATE POLICY comments_insert_self ON public.comments FOR INSERT
  WITH CHECK (auth.uid() = user_id AND status = 'pending');
