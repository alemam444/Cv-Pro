
CREATE TYPE public.app_role AS ENUM ('admin', 'company', 'user');
CREATE TYPE public.cv_status AS ENUM ('draft', 'published');
CREATE TYPE public.job_status AS ENUM ('pending', 'approved', 'rejected', 'expired');
CREATE TYPE public.job_level AS ENUM ('junior', 'mid', 'senior');
CREATE TYPE public.job_type AS ENUM ('full_time', 'part_time', 'remote', 'contract', 'internship');
CREATE TYPE public.application_status AS ENUM ('pending', 'reviewing', 'accepted', 'rejected');
CREATE TYPE public.company_status AS ENUM ('pending', 'approved', 'rejected');
CREATE TYPE public.article_status AS ENUM ('draft', 'published');
CREATE TYPE public.comment_status AS ENUM ('pending', 'approved');
CREATE TYPE public.subscription_plan AS ENUM ('free', 'pro', 'premium');
CREATE TYPE public.subscription_status AS ENUM ('active', 'cancelled', 'expired');
CREATE TYPE public.payment_status AS ENUM ('pending', 'completed', 'failed', 'refunded');
CREATE TYPE public.testimonial_status AS ENUM ('pending', 'published');
CREATE TYPE public.message_type AS ENUM ('support', 'cv_advice', 'general');
CREATE TYPE public.message_status AS ENUM ('unread', 'read', 'replied');
CREATE TYPE public.cv_audit_status AS ENUM ('pending', 'processing', 'done', 'error');
CREATE TYPE public.plan_period AS ENUM ('monthly', 'quarterly', 'annual');

CREATE TABLE public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name TEXT, phone TEXT, profile_photo TEXT, country TEXT, city TEXT,
  subscription_plan public.subscription_plan NOT NULL DEFAULT 'free',
  subscription_expires_at TIMESTAMPTZ,
  is_banned BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.user_roles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role public.app_role NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (user_id, role)
);

CREATE OR REPLACE FUNCTION public.has_role(_user_id UUID, _role public.app_role)
RETURNS BOOLEAN LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (SELECT 1 FROM public.user_roles WHERE user_id = _user_id AND role = _role)
$$;

CREATE TABLE public.companies (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL, logo TEXT, email TEXT NOT NULL, phone_whatsapp TEXT,
  address TEXT, contract_type TEXT,
  subscription_plan public.subscription_plan NOT NULL DEFAULT 'free',
  status public.company_status NOT NULL DEFAULT 'pending',
  description TEXT, industry TEXT, is_verified BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.cvs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  title TEXT NOT NULL DEFAULT 'My CV', target_job TEXT,
  status public.cv_status NOT NULL DEFAULT 'draft',
  template TEXT NOT NULL DEFAULT 'ats_clean',
  personal_info JSONB NOT NULL DEFAULT '{}'::jsonb,
  experience JSONB NOT NULL DEFAULT '[]'::jsonb,
  education JSONB NOT NULL DEFAULT '[]'::jsonb,
  skills JSONB NOT NULL DEFAULT '[]'::jsonb,
  languages JSONB NOT NULL DEFAULT '[]'::jsonb,
  certifications JSONB NOT NULL DEFAULT '[]'::jsonb,
  accent_color TEXT NOT NULL DEFAULT '#0f2c4a',
  language TEXT NOT NULL DEFAULT 'ar' CHECK (language IN ('ar','en')),
  font_size TEXT NOT NULL DEFAULT 'M',
  font_family TEXT NOT NULL DEFAULT 'Arial',
  download_count INTEGER NOT NULL DEFAULT 0,
  last_downloaded_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.cover_letters (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  title TEXT NOT NULL DEFAULT 'My Cover Letter',
  content TEXT NOT NULL DEFAULT '',
  template TEXT NOT NULL DEFAULT 'classic',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.jobs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE,
  title TEXT NOT NULL, title_en TEXT,
  description TEXT NOT NULL, description_en TEXT,
  requirements TEXT, requirements_en TEXT,
  skills_required JSONB NOT NULL DEFAULT '[]'::jsonb,
  tools_required JSONB NOT NULL DEFAULT '[]'::jsonb,
  experience_years INTEGER DEFAULT 0,
  level public.job_level NOT NULL DEFAULT 'mid',
  job_type public.job_type NOT NULL DEFAULT 'full_time',
  city TEXT, city_en TEXT, country TEXT, country_en TEXT,
  salary_min NUMERIC, salary_max NUMERIC, currency TEXT DEFAULT 'AED',
  salary_range TEXT,
  status public.job_status NOT NULL DEFAULT 'pending',
  rejection_reason TEXT, expires_at TIMESTAMPTZ,
  apply_url TEXT,
  submitter_name TEXT, submitter_email TEXT, submitted_by UUID,
  is_aggregated BOOLEAN NOT NULL DEFAULT false,
  is_sponsored BOOLEAN NOT NULL DEFAULT false,
  company_name TEXT, company_name_en TEXT, company_logo TEXT,
  category TEXT,
  skills TEXT[] NOT NULL DEFAULT '{}',
  views_count INTEGER NOT NULL DEFAULT 0,
  clicks_count INTEGER NOT NULL DEFAULT 0,
  approved_at TIMESTAMPTZ,
  source TEXT, job_id_original TEXT, posted_at_source TIMESTAMPTZ,
  description_html TEXT, dedupe_key TEXT,
  industry TEXT, application_deadline DATE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.job_applications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  job_id UUID NOT NULL REFERENCES public.jobs(id) ON DELETE CASCADE,
  cv_id UUID NOT NULL REFERENCES public.cvs(id) ON DELETE CASCADE,
  status public.application_status NOT NULL DEFAULT 'pending',
  rejection_reason TEXT, improvement_suggestions TEXT,
  applied_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (user_id, job_id)
);

CREATE TABLE public.articles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  admin_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  title TEXT NOT NULL, slug TEXT NOT NULL UNIQUE, content TEXT NOT NULL,
  category TEXT, thumbnail TEXT,
  views_count INTEGER NOT NULL DEFAULT 0,
  status public.article_status NOT NULL DEFAULT 'draft',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.comments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  article_id UUID NOT NULL REFERENCES public.articles(id) ON DELETE CASCADE,
  content TEXT NOT NULL,
  status public.comment_status NOT NULL DEFAULT 'pending',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.subscriptions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  plan_name public.subscription_plan NOT NULL,
  price NUMERIC NOT NULL,
  currency TEXT NOT NULL DEFAULT 'AED',
  starts_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  expires_at TIMESTAMPTZ,
  auto_renew BOOLEAN NOT NULL DEFAULT false,
  status public.subscription_status NOT NULL DEFAULT 'active',
  plan_type public.plan_period,
  paymob_order_id TEXT, paymob_transaction_id TEXT,
  created_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.payments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  subscription_id UUID REFERENCES public.subscriptions(id) ON DELETE SET NULL,
  amount NUMERIC NOT NULL,
  currency TEXT NOT NULL DEFAULT 'AED',
  payment_method TEXT, transaction_id TEXT,
  paymob_order_id TEXT,
  status public.payment_status NOT NULL DEFAULT 'pending',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.testimonials (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  content TEXT NOT NULL,
  rating INTEGER NOT NULL DEFAULT 5 CHECK (rating BETWEEN 1 AND 5),
  status public.testimonial_status NOT NULL DEFAULT 'pending',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.contact_messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL, email TEXT NOT NULL, message TEXT NOT NULL,
  type public.message_type NOT NULL DEFAULT 'general',
  status public.message_status NOT NULL DEFAULT 'unread',
  reply TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  type TEXT NOT NULL, title TEXT NOT NULL, message TEXT,
  is_read BOOLEAN NOT NULL DEFAULT false,
  data JSONB DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.banned_ips (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  ip_address TEXT NOT NULL UNIQUE, reason TEXT,
  banned_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.cv_audits (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL,
  file_path TEXT NOT NULL, file_name TEXT NOT NULL,
  status public.cv_audit_status NOT NULL DEFAULT 'pending',
  client_name TEXT, target_job TEXT,
  report_html TEXT, error_message TEXT,
  cv_text TEXT, current_step TEXT,
  report_lang TEXT NOT NULL DEFAULT 'ar' CHECK (report_lang IN ('ar','en')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.job_match_usage (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL,
  count INTEGER NOT NULL DEFAULT 0,
  period_start TIMESTAMPTZ NOT NULL DEFAULT now(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.ai_usage (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL,
  feature TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ai_usage_user_feature_created_idx ON public.ai_usage (user_id, feature, created_at DESC);

CREATE TABLE public.job_search_cache (
  hash TEXT PRIMARY KEY,
  job_ids UUID[] NOT NULL DEFAULT '{}',
  result_count INTEGER NOT NULL DEFAULT 0,
  apify_count INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.job_alerts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  keywords TEXT NOT NULL, location TEXT,
  date_filter TEXT NOT NULL DEFAULT 'r86400' CHECK (date_filter IN ('r86400','r604800','r2592000')),
  frequency_hours INTEGER NOT NULL DEFAULT 12 CHECK (frequency_hours IN (6,12,24)),
  email_enabled BOOLEAN NOT NULL DEFAULT true,
  sources TEXT[] NOT NULL DEFAULT ARRAY['linkedin']::text[],
  last_triggered_at TIMESTAMPTZ,
  is_active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.job_alert_results (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  alert_id UUID NOT NULL REFERENCES public.job_alerts(id) ON DELETE CASCADE,
  job_id_original TEXT NOT NULL,
  job_title TEXT, company TEXT, location TEXT, apply_url TEXT,
  posted_at TIMESTAMPTZ,
  sent_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  email_sent BOOLEAN NOT NULL DEFAULT false
);

CREATE TABLE public.job_alert_seen (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  alert_id UUID NOT NULL REFERENCES public.job_alerts(id) ON DELETE CASCADE,
  job_id_original TEXT NOT NULL,
  seen_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (alert_id, job_id_original)
);

CREATE TABLE public.email_send_log (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  message_id TEXT, template_name TEXT NOT NULL, recipient_email TEXT NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('pending','sent','suppressed','failed','bounced','complained','dlq')),
  error_message TEXT, metadata JSONB,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.email_send_state (
  id INT PRIMARY KEY DEFAULT 1 CHECK (id = 1),
  retry_after_until TIMESTAMPTZ,
  batch_size INTEGER NOT NULL DEFAULT 10,
  send_delay_ms INTEGER NOT NULL DEFAULT 200,
  auth_email_ttl_minutes INTEGER NOT NULL DEFAULT 15,
  transactional_email_ttl_minutes INTEGER NOT NULL DEFAULT 60,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
INSERT INTO public.email_send_state (id) VALUES (1) ON CONFLICT DO NOTHING;

CREATE TABLE public.suppressed_emails (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email TEXT NOT NULL UNIQUE,
  reason TEXT NOT NULL CHECK (reason IN ('unsubscribe','bounce','complaint')),
  metadata JSONB,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.email_unsubscribe_tokens (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  token TEXT NOT NULL UNIQUE,
  email TEXT NOT NULL UNIQUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  used_at TIMESTAMPTZ
);

-- updated_at trigger
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER LANGUAGE plpgsql SET search_path = public AS $$
BEGIN NEW.updated_at = now(); RETURN NEW; END; $$;

CREATE TRIGGER trg_profiles_updated BEFORE UPDATE ON public.profiles FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_companies_updated BEFORE UPDATE ON public.companies FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_cvs_updated BEFORE UPDATE ON public.cvs FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_cover_letters_updated BEFORE UPDATE ON public.cover_letters FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_jobs_updated BEFORE UPDATE ON public.jobs FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_job_applications_updated BEFORE UPDATE ON public.job_applications FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_subscriptions_updated BEFORE UPDATE ON public.subscriptions FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_cv_audits_updated BEFORE UPDATE ON public.cv_audits FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_jmu_updated BEFORE UPDATE ON public.job_match_usage FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_job_alerts_updated BEFORE UPDATE ON public.job_alerts FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  INSERT INTO public.profiles (id, full_name, phone) VALUES (NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'full_name', NEW.raw_user_meta_data->>'name', ''),
    COALESCE(NEW.raw_user_meta_data->>'phone', ''));
  INSERT INTO public.user_roles (user_id, role) VALUES (NEW.id, 'user');
  RETURN NEW;
END; $$;
CREATE TRIGGER on_auth_user_created AFTER INSERT ON auth.users FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Enable RLS
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.companies ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cvs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cover_letters ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.jobs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.job_applications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.articles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.comments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subscriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.testimonials ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.contact_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.banned_ips ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cv_audits ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.job_match_usage ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ai_usage ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.job_search_cache ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.job_alerts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.job_alert_results ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.job_alert_seen ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.email_send_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.email_send_state ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.suppressed_emails ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.email_unsubscribe_tokens ENABLE ROW LEVEL SECURITY;

-- Policies
CREATE POLICY profiles_select ON public.profiles FOR SELECT USING (auth.uid() = id OR public.has_role(auth.uid(),'admin'));
CREATE POLICY profiles_update ON public.profiles FOR UPDATE USING (auth.uid() = id OR public.has_role(auth.uid(),'admin'));
CREATE POLICY profiles_admin_all ON public.profiles FOR ALL USING (public.has_role(auth.uid(),'admin'));

CREATE POLICY roles_select_own ON public.user_roles FOR SELECT USING (auth.uid() = user_id OR public.has_role(auth.uid(),'admin'));
CREATE POLICY roles_admin_write ON public.user_roles FOR ALL USING (public.has_role(auth.uid(),'admin')) WITH CHECK (public.has_role(auth.uid(),'admin'));

CREATE POLICY companies_select ON public.companies FOR SELECT USING (status='approved' OR auth.uid()=user_id OR public.has_role(auth.uid(),'admin'));
CREATE POLICY companies_insert ON public.companies FOR INSERT WITH CHECK (auth.uid()=user_id);
CREATE POLICY companies_update ON public.companies FOR UPDATE USING (auth.uid()=user_id OR public.has_role(auth.uid(),'admin'));
CREATE POLICY companies_delete ON public.companies FOR DELETE USING (public.has_role(auth.uid(),'admin'));

CREATE OR REPLACE VIEW public.companies_public WITH (security_invoker=true) AS
SELECT id, name, logo, address, contract_type, status, created_at FROM public.companies WHERE status='approved';
GRANT SELECT ON public.companies_public TO anon, authenticated;

CREATE POLICY cvs_select ON public.cvs FOR SELECT USING (auth.uid()=user_id OR public.has_role(auth.uid(),'admin'));
CREATE POLICY cvs_insert ON public.cvs FOR INSERT WITH CHECK (auth.uid()=user_id);
CREATE POLICY cvs_update ON public.cvs FOR UPDATE USING (auth.uid()=user_id);
CREATE POLICY cvs_delete ON public.cvs FOR DELETE USING (auth.uid()=user_id OR public.has_role(auth.uid(),'admin'));

CREATE POLICY cl_all ON public.cover_letters FOR ALL USING (auth.uid()=user_id OR public.has_role(auth.uid(),'admin')) WITH CHECK (auth.uid()=user_id);

CREATE POLICY jobs_select ON public.jobs FOR SELECT USING (status='approved' OR public.has_role(auth.uid(),'admin') OR EXISTS (SELECT 1 FROM public.companies c WHERE c.id=jobs.company_id AND c.user_id=auth.uid()));
CREATE POLICY jobs_insert ON public.jobs FOR INSERT WITH CHECK (EXISTS (SELECT 1 FROM public.companies c WHERE c.id=company_id AND c.user_id=auth.uid()));
CREATE POLICY jobs_update ON public.jobs FOR UPDATE USING (public.has_role(auth.uid(),'admin') OR EXISTS (SELECT 1 FROM public.companies c WHERE c.id=jobs.company_id AND c.user_id=auth.uid()));
CREATE POLICY jobs_delete ON public.jobs FOR DELETE USING (public.has_role(auth.uid(),'admin') OR EXISTS (SELECT 1 FROM public.companies c WHERE c.id=jobs.company_id AND c.user_id=auth.uid()));

CREATE POLICY apps_select ON public.job_applications FOR SELECT USING (auth.uid()=user_id OR public.has_role(auth.uid(),'admin') OR EXISTS (SELECT 1 FROM public.jobs j JOIN public.companies c ON c.id=j.company_id WHERE j.id=job_applications.job_id AND c.user_id=auth.uid()));
CREATE POLICY apps_insert ON public.job_applications FOR INSERT WITH CHECK (auth.uid()=user_id);
CREATE POLICY apps_update ON public.job_applications FOR UPDATE USING (auth.uid()=user_id) WITH CHECK (auth.uid()=user_id);
CREATE POLICY apps_delete ON public.job_applications FOR DELETE USING (auth.uid()=user_id);

CREATE POLICY articles_select ON public.articles FOR SELECT USING (status='published' OR public.has_role(auth.uid(),'admin'));
CREATE POLICY articles_admin ON public.articles FOR ALL USING (public.has_role(auth.uid(),'admin'));

CREATE POLICY comments_select ON public.comments FOR SELECT USING (status='approved' OR auth.uid()=user_id OR public.has_role(auth.uid(),'admin'));
CREATE POLICY comments_insert ON public.comments FOR INSERT WITH CHECK (auth.uid()=user_id);
CREATE POLICY comments_update_admin ON public.comments FOR UPDATE USING (public.has_role(auth.uid(),'admin'));
CREATE POLICY comments_delete ON public.comments FOR DELETE USING (auth.uid()=user_id OR public.has_role(auth.uid(),'admin'));

CREATE POLICY subs_select ON public.subscriptions FOR SELECT USING (auth.uid()=user_id OR public.has_role(auth.uid(),'admin'));
CREATE POLICY subs_admin ON public.subscriptions FOR ALL USING (public.has_role(auth.uid(),'admin'));
CREATE POLICY pay_select ON public.payments FOR SELECT USING (auth.uid()=user_id OR public.has_role(auth.uid(),'admin'));
CREATE POLICY pay_admin ON public.payments FOR ALL USING (public.has_role(auth.uid(),'admin'));

CREATE POLICY test_select ON public.testimonials FOR SELECT USING (status='published' OR auth.uid()=user_id OR public.has_role(auth.uid(),'admin'));
CREATE POLICY test_insert ON public.testimonials FOR INSERT WITH CHECK (auth.uid()=user_id);
CREATE POLICY test_update ON public.testimonials FOR UPDATE USING (public.has_role(auth.uid(),'admin'));
CREATE POLICY test_delete ON public.testimonials FOR DELETE USING (auth.uid()=user_id OR public.has_role(auth.uid(),'admin'));

CREATE POLICY contact_insert ON public.contact_messages FOR INSERT WITH CHECK (true);
CREATE POLICY contact_admin ON public.contact_messages FOR ALL USING (public.has_role(auth.uid(),'admin'));

CREATE POLICY notif_select ON public.notifications FOR SELECT USING (auth.uid()=user_id OR public.has_role(auth.uid(),'admin'));
CREATE POLICY notif_update ON public.notifications FOR UPDATE USING (auth.uid()=user_id);
CREATE POLICY notif_delete ON public.notifications FOR DELETE USING (auth.uid()=user_id);
CREATE POLICY notif_insert ON public.notifications FOR INSERT WITH CHECK (public.has_role(auth.uid(),'admin'));

CREATE POLICY ips_admin ON public.banned_ips FOR ALL USING (public.has_role(auth.uid(),'admin'));

CREATE POLICY audits_select ON public.cv_audits FOR SELECT USING (auth.uid()=user_id OR public.has_role(auth.uid(),'admin'));
CREATE POLICY audits_insert ON public.cv_audits FOR INSERT WITH CHECK (auth.uid()=user_id);
CREATE POLICY audits_update ON public.cv_audits FOR UPDATE USING (auth.uid()=user_id OR public.has_role(auth.uid(),'admin'));
CREATE POLICY audits_delete ON public.cv_audits FOR DELETE USING (auth.uid()=user_id OR public.has_role(auth.uid(),'admin'));

CREATE POLICY jmu_select ON public.job_match_usage FOR SELECT USING (auth.uid()=user_id OR public.has_role(auth.uid(),'admin'));

CREATE POLICY ai_usage_select ON public.ai_usage FOR SELECT TO authenticated USING (auth.uid()=user_id OR public.has_role(auth.uid(),'admin'));
CREATE POLICY ai_usage_insert ON public.ai_usage FOR INSERT TO authenticated WITH CHECK (auth.uid()=user_id);

CREATE POLICY jsc_select ON public.job_search_cache FOR SELECT TO anon, authenticated USING (true);

CREATE POLICY alerts_select ON public.job_alerts FOR SELECT TO authenticated USING (auth.uid()=user_id);
CREATE POLICY alerts_insert ON public.job_alerts FOR INSERT TO authenticated WITH CHECK (auth.uid()=user_id);
CREATE POLICY alerts_update ON public.job_alerts FOR UPDATE TO authenticated USING (auth.uid()=user_id) WITH CHECK (auth.uid()=user_id);
CREATE POLICY alerts_delete ON public.job_alerts FOR DELETE TO authenticated USING (auth.uid()=user_id);

CREATE POLICY alert_results_select ON public.job_alert_results FOR SELECT TO authenticated USING (EXISTS (SELECT 1 FROM public.job_alerts a WHERE a.id=alert_id AND a.user_id=auth.uid()));

CREATE POLICY email_log_service ON public.email_send_log FOR ALL USING (auth.role()='service_role') WITH CHECK (auth.role()='service_role');
CREATE POLICY email_state_service ON public.email_send_state FOR ALL USING (auth.role()='service_role') WITH CHECK (auth.role()='service_role');
CREATE POLICY suppressed_service ON public.suppressed_emails FOR ALL USING (auth.role()='service_role') WITH CHECK (auth.role()='service_role');
CREATE POLICY unsub_service ON public.email_unsubscribe_tokens FOR ALL USING (auth.role()='service_role') WITH CHECK (auth.role()='service_role');

GRANT EXECUTE ON FUNCTION public.has_role(uuid, public.app_role) TO authenticated, anon;
