
CREATE TABLE public.job_match_usage (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL UNIQUE,
  used_count integer NOT NULL DEFAULT 0,
  reset_date date NOT NULL DEFAULT (date_trunc('month', now()) + interval '1 month')::date,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

GRANT SELECT, INSERT, UPDATE ON public.job_match_usage TO authenticated;
GRANT ALL ON public.job_match_usage TO service_role;

ALTER TABLE public.job_match_usage ENABLE ROW LEVEL SECURITY;

CREATE POLICY jmu_select_own_or_admin ON public.job_match_usage
  FOR SELECT TO authenticated
  USING (auth.uid() = user_id OR public.has_role(auth.uid(), 'admin'::app_role));

CREATE POLICY jmu_insert_own ON public.job_match_usage
  FOR INSERT TO authenticated
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY jmu_update_own ON public.job_match_usage
  FOR UPDATE TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE TRIGGER trg_jmu_updated_at
  BEFORE UPDATE ON public.job_match_usage
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
