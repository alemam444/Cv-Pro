
-- Status enum
CREATE TYPE public.cv_audit_status AS ENUM ('pending', 'processing', 'done', 'error');

-- Table
CREATE TABLE public.cv_audits (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL,
  file_path TEXT NOT NULL,
  file_name TEXT NOT NULL,
  status public.cv_audit_status NOT NULL DEFAULT 'pending',
  client_name TEXT,
  target_job TEXT,
  report_html TEXT,
  error_message TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

GRANT SELECT, INSERT, UPDATE, DELETE ON public.cv_audits TO authenticated;
GRANT ALL ON public.cv_audits TO service_role;

ALTER TABLE public.cv_audits ENABLE ROW LEVEL SECURITY;

CREATE POLICY "audits_select_own_or_admin" ON public.cv_audits
  FOR SELECT USING (auth.uid() = user_id OR public.has_role(auth.uid(), 'admin'::app_role));

CREATE POLICY "audits_insert_own" ON public.cv_audits
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "audits_update_own" ON public.cv_audits
  FOR UPDATE USING (auth.uid() = user_id OR public.has_role(auth.uid(), 'admin'::app_role));

CREATE POLICY "audits_delete_own_or_admin" ON public.cv_audits
  FOR DELETE USING (auth.uid() = user_id OR public.has_role(auth.uid(), 'admin'::app_role));

CREATE TRIGGER cv_audits_set_updated_at
  BEFORE UPDATE ON public.cv_audits
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

CREATE INDEX idx_cv_audits_user ON public.cv_audits(user_id, created_at DESC);

-- Storage bucket (private)
INSERT INTO storage.buckets (id, name, public) VALUES ('cv-audits', 'cv-audits', false)
ON CONFLICT (id) DO NOTHING;

-- Files are stored under {user_id}/{filename}
CREATE POLICY "cv_audits_upload_own"
  ON storage.objects FOR INSERT TO authenticated
  WITH CHECK (bucket_id = 'cv-audits' AND auth.uid()::text = (storage.foldername(name))[1]);

CREATE POLICY "cv_audits_read_own"
  ON storage.objects FOR SELECT TO authenticated
  USING (bucket_id = 'cv-audits' AND (auth.uid()::text = (storage.foldername(name))[1] OR public.has_role(auth.uid(), 'admin'::app_role)));

CREATE POLICY "cv_audits_delete_own"
  ON storage.objects FOR DELETE TO authenticated
  USING (bucket_id = 'cv-audits' AND auth.uid()::text = (storage.foldername(name))[1]);
