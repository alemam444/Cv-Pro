-- Restrict direct SELECT of sensitive contact fields; owners/admins access via SECURITY DEFINER RPCs

-- companies: revoke table-level SELECT and grant column-level SELECT excluding email/phone_whatsapp
REVOKE SELECT ON public.companies FROM anon, authenticated;
GRANT SELECT (id, user_id, name, logo, address, contract_type, subscription_plan, status, created_at, updated_at) ON public.companies TO anon, authenticated;

-- jobs: revoke table-level SELECT and grant column-level SELECT excluding submitter_email/submitter_name
REVOKE SELECT ON public.jobs FROM anon, authenticated;
GRANT SELECT (
  id, company_id, title, title_en, description, description_en, requirements, requirements_en,
  skills_required, tools_required, experience_years, level, job_type,
  city, city_en, country, country_en, salary_min, salary_max, currency, salary_range,
  status, rejection_reason, expires_at, created_at, updated_at, approved_at,
  apply_url, submitted_by, is_aggregated, is_sponsored,
  company_name, company_name_en, company_logo, category, skills, views_count, clicks_count
) ON public.jobs TO anon, authenticated;