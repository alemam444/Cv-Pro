ALTER TABLE public.jobs
  ADD CONSTRAINT jobs_source_job_id_original_unique
  UNIQUE (source, job_id_original);