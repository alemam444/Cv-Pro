
CREATE TABLE public.job_alerts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  keywords text NOT NULL,
  location text,
  date_filter text NOT NULL DEFAULT 'r86400' CHECK (date_filter IN ('r86400','r604800','r2592000')),
  frequency_hours integer NOT NULL DEFAULT 12 CHECK (frequency_hours IN (6,12,24)),
  email_enabled boolean NOT NULL DEFAULT true,
  sources text[] NOT NULL DEFAULT ARRAY['linkedin']::text[],
  last_triggered_at timestamptz,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX idx_job_alerts_user ON public.job_alerts(user_id);
CREATE INDEX idx_job_alerts_due ON public.job_alerts(is_active, last_triggered_at) WHERE is_active = true;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.job_alerts TO authenticated;
GRANT ALL ON public.job_alerts TO service_role;
ALTER TABLE public.job_alerts ENABLE ROW LEVEL SECURITY;
CREATE POLICY "own alerts select" ON public.job_alerts FOR SELECT TO authenticated USING (auth.uid() = user_id);
CREATE POLICY "own alerts insert" ON public.job_alerts FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);
CREATE POLICY "own alerts update" ON public.job_alerts FOR UPDATE TO authenticated USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "own alerts delete" ON public.job_alerts FOR DELETE TO authenticated USING (auth.uid() = user_id);
CREATE TRIGGER trg_job_alerts_updated BEFORE UPDATE ON public.job_alerts FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

CREATE TABLE public.job_alert_results (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  alert_id uuid NOT NULL REFERENCES public.job_alerts(id) ON DELETE CASCADE,
  job_id_original text NOT NULL,
  job_title text,
  company text,
  location text,
  apply_url text,
  posted_at timestamptz,
  sent_at timestamptz NOT NULL DEFAULT now(),
  email_sent boolean NOT NULL DEFAULT false
);
CREATE INDEX idx_job_alert_results_alert ON public.job_alert_results(alert_id, sent_at DESC);
GRANT SELECT ON public.job_alert_results TO authenticated;
GRANT ALL ON public.job_alert_results TO service_role;
ALTER TABLE public.job_alert_results ENABLE ROW LEVEL SECURITY;
CREATE POLICY "own alert results" ON public.job_alert_results FOR SELECT TO authenticated
  USING (EXISTS (SELECT 1 FROM public.job_alerts a WHERE a.id = alert_id AND a.user_id = auth.uid()));

CREATE TABLE public.job_alert_seen (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  alert_id uuid NOT NULL REFERENCES public.job_alerts(id) ON DELETE CASCADE,
  job_id_original text NOT NULL,
  seen_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (alert_id, job_id_original)
);
CREATE INDEX idx_job_alert_seen_alert ON public.job_alert_seen(alert_id);
GRANT ALL ON public.job_alert_seen TO service_role;
ALTER TABLE public.job_alert_seen ENABLE ROW LEVEL SECURITY;
-- no policies: service-role only (used by cron)
