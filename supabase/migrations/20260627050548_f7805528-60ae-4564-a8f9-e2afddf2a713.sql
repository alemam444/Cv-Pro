
DROP FUNCTION IF EXISTS public.admin_get_job_submitters(UUID[]);
CREATE OR REPLACE FUNCTION public.admin_get_job_submitters(_job_ids UUID[])
RETURNS TABLE(job_id UUID, submitter_name TEXT, submitter_email TEXT)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  IF NOT public.has_role(auth.uid(), 'admin') THEN
    RAISE EXCEPTION 'forbidden';
  END IF;
  RETURN QUERY SELECT j.id AS job_id, j.submitter_name, j.submitter_email FROM public.jobs j WHERE j.id = ANY(_job_ids);
END;
$$;
REVOKE ALL ON FUNCTION public.admin_get_job_submitters(UUID[]) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_get_job_submitters(UUID[]) TO authenticated;
