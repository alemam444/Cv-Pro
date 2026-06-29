
-- Fix articles SELECT policy that referenced has_role() which authenticated/anon can't execute
DROP POLICY IF EXISTS articles_select ON public.articles;
DROP POLICY IF EXISTS articles_admin ON public.articles;

CREATE POLICY articles_select ON public.articles
  FOR SELECT
  USING (
    status = 'published'::article_status
    OR EXISTS (SELECT 1 FROM public.user_roles ur WHERE ur.user_id = auth.uid() AND ur.role = 'admin'::app_role)
  );

CREATE POLICY articles_admin ON public.articles
  FOR ALL
  USING (EXISTS (SELECT 1 FROM public.user_roles ur WHERE ur.user_id = auth.uid() AND ur.role = 'admin'::app_role))
  WITH CHECK (EXISTS (SELECT 1 FROM public.user_roles ur WHERE ur.user_id = auth.uid() AND ur.role = 'admin'::app_role));

GRANT SELECT ON public.articles TO anon;

NOTIFY pgrst, 'reload schema';
