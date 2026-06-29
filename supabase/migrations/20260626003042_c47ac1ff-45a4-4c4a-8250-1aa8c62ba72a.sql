CREATE POLICY "article_images_user_insert_own" ON storage.objects FOR INSERT TO authenticated
WITH CHECK (bucket_id = 'article-images' AND (auth.uid())::text = (storage.foldername(name))[1]);

CREATE POLICY "article_images_user_update_own" ON storage.objects FOR UPDATE TO authenticated
USING (bucket_id = 'article-images' AND (auth.uid())::text = (storage.foldername(name))[1]);

CREATE POLICY "article_images_user_delete_own" ON storage.objects FOR DELETE TO authenticated
USING (bucket_id = 'article-images' AND (auth.uid())::text = (storage.foldername(name))[1]);