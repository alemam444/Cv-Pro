ALTER TABLE public.jobs ADD CONSTRAINT jobs_source_job_id_original_key UNIQUE (source, job_id_original);
DELETE FROM public.job_search_cache;