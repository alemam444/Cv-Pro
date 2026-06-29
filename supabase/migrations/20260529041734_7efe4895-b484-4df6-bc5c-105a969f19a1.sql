
-- 1) Extend cvs table with new section management columns
ALTER TABLE public.cvs
  ADD COLUMN IF NOT EXISTS sections_order jsonb NOT NULL DEFAULT '["personal","summary","experience","education","skills","languages","certifications"]'::jsonb,
  ADD COLUMN IF NOT EXISTS section_names jsonb NOT NULL DEFAULT '{}'::jsonb,
  ADD COLUMN IF NOT EXISTS custom_sections jsonb NOT NULL DEFAULT '[]'::jsonb;

-- 2) Create public cv-photos storage bucket (idempotent)
INSERT INTO storage.buckets (id, name, public)
VALUES ('cv-photos', 'cv-photos', true)
ON CONFLICT (id) DO UPDATE SET public = EXCLUDED.public;

-- 3) Storage policies: public read, owner-only write under <user_id>/...
DROP POLICY IF EXISTS "cv_photos_public_read" ON storage.objects;
CREATE POLICY "cv_photos_public_read"
  ON storage.objects FOR SELECT
  USING (bucket_id = 'cv-photos');

DROP POLICY IF EXISTS "cv_photos_owner_insert" ON storage.objects;
CREATE POLICY "cv_photos_owner_insert"
  ON storage.objects FOR INSERT
  WITH CHECK (
    bucket_id = 'cv-photos'
    AND auth.uid()::text = (storage.foldername(name))[1]
  );

DROP POLICY IF EXISTS "cv_photos_owner_update" ON storage.objects;
CREATE POLICY "cv_photos_owner_update"
  ON storage.objects FOR UPDATE
  USING (
    bucket_id = 'cv-photos'
    AND auth.uid()::text = (storage.foldername(name))[1]
  );

DROP POLICY IF EXISTS "cv_photos_owner_delete" ON storage.objects;
CREATE POLICY "cv_photos_owner_delete"
  ON storage.objects FOR DELETE
  USING (
    bucket_id = 'cv-photos'
    AND auth.uid()::text = (storage.foldername(name))[1]
  );
