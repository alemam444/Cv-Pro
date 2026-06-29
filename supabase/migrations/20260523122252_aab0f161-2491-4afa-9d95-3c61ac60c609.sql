ALTER TABLE public.cvs
  ADD COLUMN IF NOT EXISTS accent_color text NOT NULL DEFAULT '#0f2c4a',
  ADD COLUMN IF NOT EXISTS language text NOT NULL DEFAULT 'ar';

ALTER TABLE public.cvs
  ADD CONSTRAINT cvs_language_check CHECK (language IN ('ar', 'en'));