DROP POLICY IF EXISTS "No client access to job search cache" ON public.job_search_cache;
CREATE POLICY "No client access to job search cache"
ON public.job_search_cache
FOR ALL
TO anon, authenticated
USING (false)
WITH CHECK (false);