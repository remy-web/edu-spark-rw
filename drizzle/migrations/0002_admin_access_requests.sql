CREATE TABLE public.admin_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL UNIQUE REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name text NOT NULL,
  email text NOT NULL,
  status text NOT NULL DEFAULT 'pending',
  created_at timestamptz NOT NULL DEFAULT now(),
  reviewed_at timestamptz,
  reviewed_by uuid
);
ALTER TABLE public.admin_requests ENABLE ROW LEVEL SECURITY;
CREATE POLICY "View own or all as admin" ON public.admin_requests
FOR SELECT TO authenticated
USING (user_id = (select auth.uid()) OR (select public.has_role((select auth.uid()), 'admin'::app_role)));
CREATE INDEX admin_requests_status_idx ON public.admin_requests (status, created_at desc);

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public' AS $$
BEGIN
  INSERT INTO public.profiles (id, full_name)
  VALUES (NEW.id, COALESCE(NEW.raw_user_meta_data->>'full_name', 'User'));
  IF COALESCE(NEW.raw_user_meta_data->>'admin_request', '') = 'true' THEN
    INSERT INTO public.admin_requests (user_id, full_name, email)
    VALUES (NEW.id, left(COALESCE(NEW.raw_user_meta_data->>'full_name', 'User'), 100), COALESCE(NEW.email, ''))
    ON CONFLICT (user_id) DO NOTHING;
  END IF;
  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.review_admin_request(_request_id uuid, _approve boolean)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public' AS $$
DECLARE _uid uuid;
BEGIN
  IF NOT public.has_role(auth.uid(), 'admin'::app_role) THEN
    RAISE EXCEPTION 'Only administrators can review requests';
  END IF;
  SELECT user_id INTO _uid FROM public.admin_requests WHERE id = _request_id AND status = 'pending';
  IF _uid IS NULL THEN RAISE EXCEPTION 'Request not found or already reviewed'; END IF;
  UPDATE public.admin_requests
    SET status = CASE WHEN _approve THEN 'approved' ELSE 'rejected' END,
        reviewed_at = now(), reviewed_by = auth.uid()
    WHERE id = _request_id;
  IF _approve THEN
    UPDATE public.user_roles SET role = 'admin' WHERE user_id = _uid;
    IF NOT FOUND THEN
      INSERT INTO public.user_roles (user_id, role) VALUES (_uid, 'admin');
    END IF;
  END IF;
END;
$$;
REVOKE EXECUTE ON FUNCTION public.review_admin_request(uuid, boolean) FROM public, anon;
GRANT EXECUTE ON FUNCTION public.review_admin_request(uuid, boolean) TO authenticated;