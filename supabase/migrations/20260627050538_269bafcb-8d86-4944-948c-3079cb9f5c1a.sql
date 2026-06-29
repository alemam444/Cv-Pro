
-- Grants (Data API access) for all created tables
GRANT SELECT, INSERT, UPDATE, DELETE ON public.profiles TO authenticated;
GRANT ALL ON public.profiles TO service_role;
GRANT SELECT ON public.user_roles TO authenticated;
GRANT ALL ON public.user_roles TO service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.companies TO authenticated;
GRANT ALL ON public.companies TO service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.cvs TO authenticated;
GRANT ALL ON public.cvs TO service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.cover_letters TO authenticated;
GRANT ALL ON public.cover_letters TO service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.jobs TO authenticated;
GRANT SELECT ON public.jobs TO anon;
GRANT ALL ON public.jobs TO service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.job_applications TO authenticated;
GRANT ALL ON public.job_applications TO service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.articles TO authenticated;
GRANT SELECT ON public.articles TO anon;
GRANT ALL ON public.articles TO service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.comments TO authenticated;
GRANT SELECT ON public.comments TO anon;
GRANT ALL ON public.comments TO service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.subscriptions TO authenticated;
GRANT ALL ON public.subscriptions TO service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.payments TO authenticated;
GRANT ALL ON public.payments TO service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.testimonials TO authenticated;
GRANT SELECT ON public.testimonials TO anon;
GRANT ALL ON public.testimonials TO service_role;
GRANT SELECT, UPDATE, DELETE ON public.contact_messages TO authenticated;
GRANT INSERT ON public.contact_messages TO anon, authenticated;
GRANT ALL ON public.contact_messages TO service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.notifications TO authenticated;
GRANT ALL ON public.notifications TO service_role;
GRANT ALL ON public.banned_ips TO service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.cv_audits TO authenticated;
GRANT ALL ON public.cv_audits TO service_role;
GRANT SELECT ON public.job_match_usage TO authenticated;
GRANT ALL ON public.job_match_usage TO service_role;
GRANT SELECT, INSERT ON public.ai_usage TO authenticated;
GRANT ALL ON public.ai_usage TO service_role;
GRANT SELECT ON public.job_search_cache TO anon, authenticated;
GRANT ALL ON public.job_search_cache TO service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.job_alerts TO authenticated;
GRANT ALL ON public.job_alerts TO service_role;
GRANT SELECT ON public.job_alert_results TO authenticated;
GRANT ALL ON public.job_alert_results TO service_role;
GRANT ALL ON public.job_alert_seen TO service_role;
GRANT ALL ON public.email_send_log TO service_role;
GRANT ALL ON public.email_send_state TO service_role;
GRANT ALL ON public.suppressed_emails TO service_role;
GRANT ALL ON public.email_unsubscribe_tokens TO service_role;

-- Missing columns referenced in code
ALTER TABLE public.articles
  ADD COLUMN IF NOT EXISTS title_en TEXT,
  ADD COLUMN IF NOT EXISTS content_en TEXT,
  ADD COLUMN IF NOT EXISTS category_en TEXT;

ALTER TABLE public.cvs
  ADD COLUMN IF NOT EXISTS custom_sections JSONB NOT NULL DEFAULT '[]'::jsonb;

ALTER TABLE public.job_match_usage
  ADD COLUMN IF NOT EXISTS used_count INTEGER NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS reset_date DATE NOT NULL DEFAULT (now()::date + INTERVAL '30 days')::date;

-- RPC: increment view/click counters
CREATE OR REPLACE FUNCTION public.increment_job_view(_job_id UUID)
RETURNS VOID LANGUAGE sql SECURITY DEFINER SET search_path = public AS $$
  UPDATE public.jobs SET views_count = views_count + 1 WHERE id = _job_id AND status = 'approved';
$$;
REVOKE ALL ON FUNCTION public.increment_job_view(UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.increment_job_view(UUID) TO anon, authenticated;

CREATE OR REPLACE FUNCTION public.increment_job_click(_job_id UUID)
RETURNS VOID LANGUAGE sql SECURITY DEFINER SET search_path = public AS $$
  UPDATE public.jobs SET clicks_count = clicks_count + 1 WHERE id = _job_id AND status = 'approved';
$$;
REVOKE ALL ON FUNCTION public.increment_job_click(UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.increment_job_click(UUID) TO anon, authenticated;

-- RPC: get_company_contact (admin or company owner only)
CREATE OR REPLACE FUNCTION public.get_company_contact(_company_id UUID)
RETURNS TABLE(email TEXT, phone_whatsapp TEXT)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  IF NOT (public.has_role(auth.uid(), 'admin')
          OR EXISTS (SELECT 1 FROM public.companies c WHERE c.id = _company_id AND c.user_id = auth.uid())) THEN
    RAISE EXCEPTION 'forbidden';
  END IF;
  RETURN QUERY SELECT c.email, c.phone_whatsapp FROM public.companies c WHERE c.id = _company_id;
END;
$$;
REVOKE ALL ON FUNCTION public.get_company_contact(UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_company_contact(UUID) TO authenticated;

-- RPC: admin_get_job_submitters
CREATE OR REPLACE FUNCTION public.admin_get_job_submitters(_job_ids UUID[])
RETURNS TABLE(id UUID, submitter_name TEXT, submitter_email TEXT)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  IF NOT public.has_role(auth.uid(), 'admin') THEN
    RAISE EXCEPTION 'forbidden';
  END IF;
  RETURN QUERY SELECT j.id, j.submitter_name, j.submitter_email FROM public.jobs j WHERE j.id = ANY(_job_ids);
END;
$$;
REVOKE ALL ON FUNCTION public.admin_get_job_submitters(UUID[]) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_get_job_submitters(UUID[]) TO authenticated;

-- Lightweight enqueue_email RPC (service-role only): logs the payload
CREATE OR REPLACE FUNCTION public.enqueue_email(queue_name TEXT, payload JSONB)
RETURNS VOID LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  INSERT INTO public.email_send_log (message_id, template_name, recipient_email, status, metadata)
  VALUES (payload->>'message_id', COALESCE(payload->>'label','unknown'), payload->>'to', 'pending', payload);
END;
$$;
REVOKE ALL ON FUNCTION public.enqueue_email(TEXT, JSONB) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.enqueue_email(TEXT, JSONB) TO service_role;

-- Lock down has_role exposure (security linter): keep callable via RLS contexts only
REVOKE EXECUTE ON FUNCTION public.has_role(UUID, public.app_role) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.has_role(UUID, public.app_role) TO service_role;
