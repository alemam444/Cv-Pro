ALTER TABLE public.cvs ALTER COLUMN template TYPE text USING template::text;
ALTER TABLE public.cvs ALTER COLUMN template SET DEFAULT 'ats_clean';