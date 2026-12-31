-- Migration: auth_profile_sync_and_delete_rpc
-- Purpose:   1. Auto-provision public.users, default tenant membership, and initial
--               RBAC role whenever a new user registers via Supabase Auth.
--            2. Provide SECURITY DEFINER RPC public.delete_own_account() so in-app
--               account deletion permanently removes the caller's auth.users &
--               public.users records cleanly.

-- 1. Auto-provision public.users + role on new Supabase Auth sign-up
CREATE OR REPLACE FUNCTION public.handle_new_auth_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_full_name TEXT;
    v_role_id UUID;
    v_default_tenant_id UUID;
    v_existing_users INT;
BEGIN
    v_full_name := COALESCE(
        NULLIF(trim(NEW.raw_user_meta_data ->> 'full_name'), ''),
        NULLIF(trim(NEW.raw_user_meta_data ->> 'name'), ''),
        split_part(COALESCE(NEW.email, 'user'), '@', 1)
    );

    INSERT INTO public.users (id, email, full_name, is_active)
    VALUES (NEW.id, COALESCE(NEW.email, ''), v_full_name, true)
    ON CONFLICT (id) DO UPDATE
        SET email = EXCLUDED.email,
            full_name = EXCLUDED.full_name,
            updated_at = now();

    -- Assign SUPER_ADMIN to the very first registered user, ADMIN to subsequent staff
    SELECT count(*) INTO v_existing_users FROM public.user_roles;
    SELECT id INTO v_role_id
    FROM public.roles
    WHERE code = CASE WHEN v_existing_users = 0 THEN 'SUPER_ADMIN' ELSE 'ADMIN' END
    LIMIT 1;

    IF v_role_id IS NOT NULL THEN
        INSERT INTO public.user_roles (user_id, role_id, is_active)
        VALUES (NEW.id, v_role_id, true)
        ON CONFLICT (user_id, role_id) DO NOTHING;
    END IF;

    -- Attach default tenant membership if default tenant exists
    SELECT id INTO v_default_tenant_id
    FROM public.tenants
    ORDER BY created_at ASC
    LIMIT 1;

    IF v_default_tenant_id IS NOT NULL AND v_role_id IS NOT NULL THEN
        INSERT INTO public.memberships (tenant_id, user_id, role_id, is_active)
        VALUES (v_default_tenant_id, NEW.id, v_role_id, true)
        ON CONFLICT (tenant_id, user_id) DO NOTHING;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_new_auth_user();

-- 2. In-app permanent self-deletion RPC (Google Play User Data Policy)
CREATE OR REPLACE FUNCTION public.delete_own_account()
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
DECLARE
    v_uid UUID := auth.uid();
BEGIN
    IF v_uid IS NULL THEN
        RAISE EXCEPTION 'Authentication required to delete account';
    END IF;

    DELETE FROM public.user_settings WHERE user_id = v_uid;
    DELETE FROM public.memberships WHERE user_id = v_uid;
    DELETE FROM public.user_roles WHERE user_id = v_uid;
    DELETE FROM public.hospital_assignments WHERE user_id = v_uid;
    DELETE FROM public.patient_assignments WHERE user_id = v_uid;
    DELETE FROM public.sessions WHERE user_id = v_uid;
    DELETE FROM public.notifications WHERE recipient_id = v_uid;
    DELETE FROM public.users WHERE id = v_uid;
    DELETE FROM auth.users WHERE id = v_uid;
END;
$$;

REVOKE ALL ON FUNCTION public.delete_own_account() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.delete_own_account() TO authenticated;
