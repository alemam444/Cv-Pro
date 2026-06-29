
DO $$
DECLARE
  r record;
  new_title text;
  new_content text;
  m text;
  cp int;
BEGIN
  FOR r IN SELECT id, title, content FROM public.articles WHERE title ~ 'u[0-9a-f]{4}' OR content ~ 'u[0-9a-f]{4}' LOOP
    new_title := r.title;
    LOOP
      m := substring(new_title from 'u([0-9a-fA-F]{4})');
      EXIT WHEN m IS NULL;
      cp := ('x' || m)::bit(16)::int;
      new_title := replace(new_title, 'u' || m, chr(cp));
    END LOOP;

    new_content := r.content;
    LOOP
      m := substring(new_content from 'u([0-9a-fA-F]{4})');
      EXIT WHEN m IS NULL;
      cp := ('x' || m)::bit(16)::int;
      new_content := replace(new_content, 'u' || m, chr(cp));
    END LOOP;

    UPDATE public.articles SET title = new_title, content = new_content WHERE id = r.id;
  END LOOP;
END$$;
