CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
BEGIN
  INSERT INTO public.profiles (id, full_name, education_level)
  VALUES (NEW.id, COALESCE(NEW.raw_user_meta_data->>'full_name', 'User'), NULLIF(NEW.raw_user_meta_data->>'education_level', ''));
  INSERT INTO public.user_roles (user_id, role)
  VALUES (NEW.id, 'student'::public.app_role)
  ON CONFLICT (user_id, role) DO NOTHING;
  IF COALESCE(NEW.raw_user_meta_data->>'admin_request', '') = 'true' THEN
    INSERT INTO public.admin_requests (user_id, full_name, email)
    VALUES (NEW.id, left(COALESCE(NEW.raw_user_meta_data->>'full_name', 'User'), 100), COALESCE(NEW.email, ''))
    ON CONFLICT (user_id) DO NOTHING;
  END IF;
  RETURN NEW;
END;
$function$;