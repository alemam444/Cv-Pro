
-- Restrict jobs.submitter_email/submitter_name from public SELECT via column-level grants
REVOKE SELECT ON public.jobs FROM anon, authenticated;
GRANT SELECT (id, company_id, title, title_en, description, description_en, requirements, requirements_en, skills_required, tools_required, experience_years, level, job_type, city, city_en, country, country_en, salary_min, salary_max, currency, salary_range, status, rejection_reason, expires_at, apply_url, submitted_by, is_aggregated, is_sponsored, company_name, company_name_en, company_logo, category, skills, views_count, clicks_count, approved_at, source, job_id_original, posted_at_source, description_html, dedupe_key, industry, application_deadline, created_at, updated_at) ON public.jobs TO anon, authenticated;
-- submitter_email/submitter_name remain readable only to service_role and via admin_get_job_submitters RPC

-- Reaffirm: companies SELECT already restricted to owner/admin via RLS; no change needed.
NOTIFY pgrst, 'reload schema';
