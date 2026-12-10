DROP POLICY IF EXISTS "Everyone can view study guides" ON public.study_guides;
DROP POLICY IF EXISTS "Users can view guides from their referral code teacher" ON public.study_guides;
CREATE POLICY "Users can view permitted study guides" ON public.study_guides
FOR SELECT TO authenticated
USING (
  created_by IS NULL
  OR created_by = (select auth.uid())
  OR (select public.has_role((select auth.uid()), 'admin'::app_role))
  OR created_by IN (
    SELECT rc.created_by FROM public.user_referral_codes urc
    JOIN public.referral_codes rc ON rc.id = urc.referral_code_id
    WHERE urc.user_id = (select auth.uid())
  )
);

DROP POLICY IF EXISTS "Anyone can subscribe to newsletter" ON public.newsletter_subscriptions;
CREATE POLICY "Anyone can subscribe with a valid email" ON public.newsletter_subscriptions
FOR INSERT TO anon, authenticated
WITH CHECK (
  email IS NOT NULL
  AND length(email) <= 255
  AND email ~* '^[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}$'
);

DROP POLICY IF EXISTS "Anyone can view study materials" ON storage.objects;
DROP POLICY IF EXISTS "study_materials_authenticated_read" ON storage.objects;
CREATE POLICY "study_materials_permitted_read" ON storage.objects
FOR SELECT TO authenticated
USING (
  bucket_id = 'study-materials'
  AND (
    (select public.has_role((select auth.uid()), 'admin'::app_role))
    OR EXISTS (
      SELECT 1 FROM public.study_guides sg
      WHERE sg.file_url = storage.objects.name
         OR sg.file_url LIKE '%/study-materials/' || storage.objects.name
    )
  )
);