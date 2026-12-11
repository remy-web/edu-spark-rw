CREATE TABLE public.schools (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 name text NOT NULL CHECK (length(trim(name)) BETWEEN 1 AND 200),
 created_by uuid NOT NULL DEFAULT auth.uid(),
 created_at timestamptz NOT NULL DEFAULT now()
);
GRANT SELECT, INSERT ON public.schools TO authenticated;
GRANT ALL ON public.schools TO service_role;
ALTER TABLE public.schools ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Administrators view schools" ON public.schools FOR SELECT TO authenticated USING ((select public.has_role((select auth.uid()), 'admin')));
CREATE POLICY "Administrators register schools" ON public.schools FOR INSERT TO authenticated WITH CHECK (created_by = (select auth.uid()) AND (select public.has_role((select auth.uid()), 'admin')));
CREATE UNIQUE INDEX schools_name_unique ON public.schools (lower(trim(name)));
CREATE INDEX schools_created_by_idx ON public.schools (created_by);
ALTER TABLE public.student_statistics ADD COLUMN school_id uuid REFERENCES public.schools(id);
CREATE INDEX student_statistics_school_id_idx ON public.student_statistics (school_id);
CREATE UNIQUE INDEX student_statistics_school_level_unique ON public.student_statistics (school_id, education_level) WHERE school_id IS NOT NULL;
CREATE FUNCTION public.register_school(school_name_input text, enrollments jsonb) RETURNS uuid LANGUAGE plpgsql SECURITY INVOKER SET search_path = public AS $$
DECLARE new_school_id uuid; entry jsonb; level_name text; student_count numeric;
BEGIN
 IF NOT coalesce(public.has_role(auth.uid(), 'admin'), false) THEN RAISE EXCEPTION 'Administrator access required' USING ERRCODE = '42501'; END IF;
 IF school_name_input IS NULL OR length(trim(school_name_input)) NOT BETWEEN 1 AND 200 THEN RAISE EXCEPTION 'School name is required (maximum 200 characters)'; END IF;
 IF enrollments IS NULL OR jsonb_typeof(enrollments) <> 'array' THEN RAISE EXCEPTION 'Add at least one education level'; END IF;
 IF jsonb_array_length(enrollments) NOT BETWEEN 1 AND 14 THEN RAISE EXCEPTION 'Add between one and fourteen education levels'; END IF;
 INSERT INTO public.schools(name) VALUES (trim(school_name_input)) RETURNING id INTO new_school_id;
 FOR entry IN SELECT value FROM jsonb_array_elements(enrollments) LOOP
  level_name := entry->>'level';
  IF level_name IS NULL OR level_name NOT IN ('Primary 1','Primary 2','Primary 3','Primary 4','Primary 5','Primary 6','Secondary 1','Secondary 2','Secondary 3','Secondary 4','Secondary 5','Secondary 6','TVET','TTC') THEN RAISE EXCEPTION 'Choose a valid education level'; END IF;
  IF jsonb_typeof(entry->'count') IS DISTINCT FROM 'number' THEN RAISE EXCEPTION 'Student count must be a whole number'; END IF;
  student_count := (entry->>'count')::numeric;
  IF student_count < 0 OR student_count > 2147483647 OR student_count <> trunc(student_count) THEN RAISE EXCEPTION 'Student count must be a non-negative whole number'; END IF;
  INSERT INTO public.student_statistics(school_id, school_name, education_level, enrolled_count) VALUES (new_school_id, trim(school_name_input), level_name, student_count::integer);
 END LOOP;
 RETURN new_school_id;
END;
$$;
REVOKE ALL ON FUNCTION public.register_school(text, jsonb) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.register_school(text, jsonb) TO authenticated, service_role;