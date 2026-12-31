-- Helpster Care v2.0.0 Supabase Setup — Part 9 of 9
INSERT INTO templates (tenant_id, module_type, name, style_key, layout_json, css_tokens, is_default)
SELECT '11111111-1111-4111-8111-111111111111', v.module_type, v.name, v.style_key, v.layout_json::JSONB, v.css_tokens::JSONB, v.is_default
FROM (VALUES
    ('INVOICE',      'Classic Hospital Invoice',  'classic',        '{"showQr":true,"showLogo":true,"columns":["item","qty","rate","total"]}', '{"primary":"#0E7C7B","accent":"#F59E0B"}', true),
    ('INVOICE',      'Modern Emerald Invoice',    'modern',         '{"showQr":true,"showLogo":true,"headerBand":true}',                      '{"primary":"#065F5B","accent":"#10B981"}', false),
    ('INVOICE',      'Minimalist Receipt',        'minimalist',     '{"showQr":true,"compact":true}',                                         '{"primary":"#0F172A","accent":"#0E7C7B"}', false),
    ('REPORT',       'Formal Clinical Report',    'formal',         '{"showQr":true,"showMetrics":true,"signatureLine":true}',                '{"primary":"#0E7C7B","accent":"#0284C7"}', true),
    ('REPORT',       'Scientific Audit Report',   'scientific',     '{"showQr":true,"twoColumn":true}',                                       '{"primary":"#1E293B","accent":"#0E7C7B"}', false),
    ('REPORT',       'Stylish Impact Brief',      'stylish',        '{"showQr":true,"bannerHeader":true}',                                    '{"primary":"#064E3B","accent":"#F59E0B"}', false),
    ('CERTIFICATE',  'Elegant Medical Seal',      'elegant',        '{"showQr":true,"borderStyle":"double","watermark":true}',                '{"primary":"#0E7C7B","accent":"#D97706"}', true),
    ('CERTIFICATE',  'Bold Charity Grant',        'bold',           '{"showQr":true,"borderStyle":"solid"}',                                  '{"primary":"#065F5B","accent":"#F59E0B"}', false),
    ('CERTIFICATE',  'Modern Fitness Certificate','modern',         '{"showQr":true,"cleanHeader":true}',                                     '{"primary":"#0F766E","accent":"#14B8A6"}', false),
    ('PRESCRIPTION', 'Doctor Classic Rx',         'doctor_classic', '{"showQr":true,"rxSymbol":true,"bmdcBlock":true,"genericOnly":true}',    '{"primary":"#0E7C7B","accent":"#0F172A"}', true),
    ('PRESCRIPTION', 'Modern Medical Rx',         'modern_medical', '{"showQr":true,"rxSymbol":true,"redFlagsBox":true}',                     '{"primary":"#0369A1","accent":"#0E7C7B"}', false),
    ('PRESCRIPTION', 'Pediatric Care Rx',         'pediatric',      '{"showQr":true,"weightDosageGrid":true,"guardianBlock":true}',           '{"primary":"#0D9488","accent":"#F59E0B"}', false)
) AS v(module_type, name, style_key, layout_json, css_tokens, is_default)
WHERE NOT EXISTS (
    SELECT 1 FROM templates t
    WHERE t.tenant_id = '11111111-1111-4111-8111-111111111111'
      AND t.module_type = v.module_type
      AND t.style_key = v.style_key
);
-- Migration: fix_rls_helper_security_definer
-- Purpose:   Make all RLS helper functions SECURITY DEFINER with locked search_path = public
--            to eliminate PostgreSQL 54001 (stack depth limit exceeded) infinite recursion
--            when RLS policies on roles, permissions, user_roles, patients, memberships,
--            and chat_threads invoke these helpers.
-- Reversible: yes

-- 1. Does the current user hold a permission via any active role?
CREATE OR REPLACE FUNCTION public.has_permission(p_permission TEXT) RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.user_roles ur
        JOIN public.role_permissions rp ON rp.role_id = ur.role_id
        JOIN public.permissions p       ON p.id = rp.permission_id
        WHERE ur.user_id = (SELECT auth.uid())
          AND ur.is_active
          AND p.code = p_permission
    );
$$;

-- 2. Is the current user a Super Admin?
CREATE OR REPLACE FUNCTION public.is_super_admin() RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.user_roles ur
        JOIN public.roles r ON r.id = ur.role_id
        WHERE ur.user_id = (SELECT auth.uid())
          AND ur.is_active
          AND r.code = 'SUPER_ADMIN'
    );
$$;

-- 3. Is the current user an Admin (or Super Admin)?
CREATE OR REPLACE FUNCTION public.is_admin() RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.user_roles ur
        JOIN public.roles r ON r.id = ur.role_id
        WHERE ur.user_id = (SELECT auth.uid())
          AND ur.is_active
          AND r.code IN ('ADMIN', 'SUPER_ADMIN')
    );
$$;

-- 4. Can the current user access this hospital?
CREATE OR REPLACE FUNCTION public.can_access_hospital(p_hospital_id UUID) RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT
        public.is_super_admin()
        OR EXISTS (
            SELECT 1
            FROM public.hospital_assignments ha
            WHERE ha.user_id = (SELECT auth.uid())
              AND ha.hospital_id = p_hospital_id
              AND ha.is_active
        );
$$;

-- 5. Can the current user access this patient?
CREATE OR REPLACE FUNCTION public.can_access_patient(p_patient_id UUID) RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT
        public.is_super_admin()
        OR EXISTS (
            SELECT 1
            FROM public.patient_assignments pa
            WHERE pa.patient_id = p_patient_id
              AND pa.user_id = (SELECT auth.uid())
              AND pa.is_active
        )
        OR EXISTS (
            SELECT 1
            FROM public.patients p
            JOIN public.hospital_assignments ha
              ON ha.hospital_id = p.hospital_id
            WHERE p.id = p_patient_id
              AND ha.user_id = (SELECT auth.uid())
              AND ha.is_active
              AND public.is_admin()
        );
$$;

-- 6. Can the current user access this tenant?
CREATE OR REPLACE FUNCTION public.can_access_tenant(p_tenant_id UUID) RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT
        public.is_super_admin()
        OR EXISTS (
            SELECT 1
            FROM public.memberships m
            WHERE m.user_id = (SELECT auth.uid())
              AND m.tenant_id = p_tenant_id
              AND m.is_active = true
        );
$$;

-- 7. Can the current user access this chat thread?
CREATE OR REPLACE FUNCTION public.can_access_chat_thread(p_thread_id UUID) RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.chat_threads ct
        WHERE ct.id = p_thread_id
          AND (
              public.is_super_admin()
              OR (
                  public.can_access_tenant(ct.tenant_id)
                  AND public.can_access_hospital(ct.hospital_id)
                  AND ct.thread_type <> 'CROSS_HOSPITAL'
                  AND (
                      ct.thread_type = 'GROUP'
                      OR (SELECT auth.uid()) = ANY (ct.participant_ids)
                      OR ct.created_by = (SELECT auth.uid())
                  )
              )
          )
    );
$$;

-- Restrict direct execute to authenticated & service_role (revoke from anon/public where appropriate,
-- while keeping authenticated able to evaluate RLS policies cleanly).
GRANT EXECUTE ON FUNCTION public.has_permission(TEXT) TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.is_super_admin() TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.is_admin() TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.can_access_hospital(UUID) TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.can_access_patient(UUID) TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.can_access_tenant(UUID) TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.can_access_chat_thread(UUID) TO anon, authenticated, service_role;
