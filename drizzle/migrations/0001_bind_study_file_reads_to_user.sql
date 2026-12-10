DROP POLICY IF EXISTS "study_materials_permitted_read" ON storage.objects;
CREATE POLICY "study_materials_permitted_read" ON storage.objects
FOR SELECT TO authenticated
USING (
  bucket_id = 'study-materials'
  AND (
    owner_id = (select auth.uid()::text)
    OR (select public.has_role((select auth.uid()), 'admin'::app_role))
    OR EXISTS (
      SELECT 1 FROM public.study_guides sg
      WHERE (sg.file_url = storage.objects.name
             OR sg.file_url LIKE '%/study-materials/' || storage.objects.name)
        AND (
          sg.created_by IS NULL
          OR sg.created_by = (select auth.uid())
          OR sg.created_by IN (
            SELECT rc.created_by FROM public.user_referral_codes urc
            JOIN public.referral_codes rc ON rc.id = urc.referral_code_id
            WHERE urc.user_id = (select auth.uid())
          )
        )
    )
  )
);