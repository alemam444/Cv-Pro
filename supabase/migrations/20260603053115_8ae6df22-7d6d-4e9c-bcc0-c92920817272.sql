DROP POLICY IF EXISTS jmu_insert_own ON public.job_match_usage;
REVOKE INSERT ON public.job_match_usage FROM authenticated;