-- Migration: unified_v2_rls_and_seed
-- Purpose:   Strict RLS policies (TO authenticated, (SELECT auth.uid()), USING + WITH CHECK)
--            for all Helpster Care v2.0.0 tables, plus v2.0.0 permissions and default templates.
-- Reference: docs/architecture/ADR-0006-unified-v2-consolidation.md
-- Reversible: yes

-- === UP =====================================================================

-- ============================================================================
-- 1. MULTI-TENANT & CHAT RLS HELPER FUNCTIONS
-- ============================================================================

CREATE OR REPLACE FUNCTION can_access_tenant(p_tenant_id UUID) RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY INVOKER
AS $$
    SELECT
        is_super_admin()
        OR EXISTS (
            SELECT 1
            FROM memberships m
            WHERE m.user_id = (SELECT auth.uid())
              AND m.tenant_id = p_tenant_id
              AND m.is_active = true
        );
$$;

CREATE OR REPLACE FUNCTION can_access_chat_thread(p_thread_id UUID) RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY INVOKER
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM chat_threads ct
        WHERE ct.id = p_thread_id
          AND (
              is_super_admin()
              OR (
                  can_access_tenant(ct.tenant_id)
                  AND can_access_hospital(ct.hospital_id)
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

-- ============================================================================
-- 2. ENABLE ROW-LEVEL SECURITY ON ALL V2.0.0 TABLES
-- ============================================================================

ALTER TABLE tenants          ENABLE ROW LEVEL SECURITY;
ALTER TABLE memberships      ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_settings    ENABLE ROW LEVEL SECURITY;
ALTER TABLE branches         ENABLE ROW LEVEL SECURITY;
ALTER TABLE doctors          ENABLE ROW LEVEL SECURITY;
ALTER TABLE cases            ENABLE ROW LEVEL SECURITY;
ALTER TABLE templates        ENABLE ROW LEVEL SECURITY;
ALTER TABLE invoices         ENABLE ROW LEVEL SECURITY;
ALTER TABLE reports          ENABLE ROW LEVEL SECURITY;
ALTER TABLE certificates     ENABLE ROW LEVEL SECURITY;
ALTER TABLE bulk_export_jobs ENABLE ROW LEVEL SECURITY;
ALTER TABLE storage_metadata ENABLE ROW LEVEL SECURITY;
ALTER TABLE payments         ENABLE ROW LEVEL SECURITY;
ALTER TABLE email_logs       ENABLE ROW LEVEL SECURITY;
ALTER TABLE chat_threads     ENABLE ROW LEVEL SECURITY;
ALTER TABLE chat_messages    ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_requests_log  ENABLE ROW LEVEL SECURITY;
ALTER TABLE usage_tracking   ENABLE ROW LEVEL SECURITY;

-- ============================================================================
-- 3. TENANCY, SETTINGS, BRANCHES, DOCTORS & CASES POLICIES
-- ============================================================================

CREATE POLICY rls_tenants_select ON tenants
    FOR SELECT TO authenticated
    USING (can_access_tenant(id));
CREATE POLICY rls_tenants_insert ON tenants
    FOR INSERT TO authenticated
    WITH CHECK (is_super_admin());
CREATE POLICY rls_tenants_update ON tenants
    FOR UPDATE TO authenticated
    USING (is_super_admin() OR (can_access_tenant(id) AND has_permission('settings.manage')))
    WITH CHECK (is_super_admin() OR (can_access_tenant(id) AND has_permission('settings.manage')));
CREATE POLICY rls_tenants_delete ON tenants
    FOR DELETE TO authenticated
    USING (is_super_admin());

CREATE POLICY rls_memberships_select ON memberships
    FOR SELECT TO authenticated
    USING (user_id = (SELECT auth.uid()) OR (can_access_tenant(tenant_id) AND has_permission('user.manage')));
CREATE POLICY rls_memberships_insert ON memberships
    FOR INSERT TO authenticated
    WITH CHECK (is_super_admin() OR (can_access_tenant(tenant_id) AND has_permission('user.manage')));
CREATE POLICY rls_memberships_update ON memberships
    FOR UPDATE TO authenticated
    USING (is_super_admin() OR (can_access_tenant(tenant_id) AND has_permission('user.manage')))
    WITH CHECK (is_super_admin() OR (can_access_tenant(tenant_id) AND has_permission('user.manage')));
CREATE POLICY rls_memberships_delete ON memberships
    FOR DELETE TO authenticated
    USING (is_super_admin());

CREATE POLICY rls_user_settings_select ON user_settings
    FOR SELECT TO authenticated
    USING (user_id = (SELECT auth.uid()));
CREATE POLICY rls_user_settings_insert ON user_settings
    FOR INSERT TO authenticated
    WITH CHECK (user_id = (SELECT auth.uid()));
CREATE POLICY rls_user_settings_update ON user_settings
    FOR UPDATE TO authenticated
    USING (user_id = (SELECT auth.uid()))
    WITH CHECK (user_id = (SELECT auth.uid()));
CREATE POLICY rls_user_settings_delete ON user_settings
    FOR DELETE TO authenticated
    USING (user_id = (SELECT auth.uid()) OR is_super_admin());

CREATE POLICY rls_branches_select ON branches
    FOR SELECT TO authenticated
    USING (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id));
CREATE POLICY rls_branches_insert ON branches
    FOR INSERT TO authenticated
    WITH CHECK (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND is_admin());
CREATE POLICY rls_branches_update ON branches
    FOR UPDATE TO authenticated
    USING (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND is_admin())
    WITH CHECK (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND is_admin());
CREATE POLICY rls_branches_delete ON branches
    FOR DELETE TO authenticated
    USING (is_super_admin());

CREATE POLICY rls_doctors_select ON doctors
    FOR SELECT TO authenticated
    USING (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id));
CREATE POLICY rls_doctors_insert ON doctors
    FOR INSERT TO authenticated
    WITH CHECK (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('doctor.assign'));
CREATE POLICY rls_doctors_update ON doctors
    FOR UPDATE TO authenticated
    USING (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('doctor.assign'))
    WITH CHECK (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('doctor.assign'));
CREATE POLICY rls_doctors_delete ON doctors
    FOR DELETE TO authenticated
    USING (is_super_admin());

CREATE POLICY rls_cases_select ON cases
    FOR SELECT TO authenticated
    USING (can_access_tenant(tenant_id) AND can_access_patient(patient_id));
CREATE POLICY rls_cases_insert ON cases
    FOR INSERT TO authenticated
    WITH CHECK (can_access_tenant(tenant_id) AND has_permission('patient.create'));
CREATE POLICY rls_cases_update ON cases
    FOR UPDATE TO authenticated
    USING (can_access_tenant(tenant_id) AND can_access_patient(patient_id) AND has_permission('patient.update'))
    WITH CHECK (can_access_tenant(tenant_id) AND can_access_patient(patient_id) AND has_permission('patient.update'));
CREATE POLICY rls_cases_delete ON cases
    FOR DELETE TO authenticated
    USING (is_super_admin());

-- ============================================================================
-- 4. DOCUMENT STUDIO, TEMPLATES, EXPORTS & STORAGE POLICIES
-- ============================================================================

CREATE POLICY rls_templates_select ON templates
    FOR SELECT TO authenticated
    USING (can_access_tenant(tenant_id) AND (hospital_id IS NULL OR can_access_hospital(hospital_id)));
CREATE POLICY rls_templates_insert ON templates
    FOR INSERT TO authenticated
    WITH CHECK (can_access_tenant(tenant_id) AND has_permission('document_studio.manage'));
CREATE POLICY rls_templates_update ON templates
    FOR UPDATE TO authenticated
    USING (can_access_tenant(tenant_id) AND has_permission('document_studio.manage'))
    WITH CHECK (can_access_tenant(tenant_id) AND has_permission('document_studio.manage'));
CREATE POLICY rls_templates_delete ON templates
    FOR DELETE TO authenticated
    USING (is_super_admin() OR (can_access_tenant(tenant_id) AND has_permission('document_studio.manage')));

CREATE POLICY rls_invoices_select ON invoices
    FOR SELECT TO authenticated
    USING (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('document_studio.view'));
CREATE POLICY rls_invoices_insert ON invoices
    FOR INSERT TO authenticated
    WITH CHECK (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('document_studio.create'));
CREATE POLICY rls_invoices_update ON invoices
    FOR UPDATE TO authenticated
    USING (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('document_studio.create'))
    WITH CHECK (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('document_studio.create'));
CREATE POLICY rls_invoices_delete ON invoices
    FOR DELETE TO authenticated
    USING (is_super_admin());

CREATE POLICY rls_reports_select ON reports
    FOR SELECT TO authenticated
    USING (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('document_studio.view'));
CREATE POLICY rls_reports_insert ON reports
    FOR INSERT TO authenticated
    WITH CHECK (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('document_studio.create'));
CREATE POLICY rls_reports_update ON reports
    FOR UPDATE TO authenticated
    USING (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('document_studio.create'))
    WITH CHECK (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('document_studio.create'));
CREATE POLICY rls_reports_delete ON reports
    FOR DELETE TO authenticated
    USING (is_super_admin());

CREATE POLICY rls_certificates_select ON certificates
    FOR SELECT TO authenticated
    USING (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('document_studio.view'));
CREATE POLICY rls_certificates_insert ON certificates
    FOR INSERT TO authenticated
    WITH CHECK (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('document_studio.create'));
CREATE POLICY rls_certificates_update ON certificates
    FOR UPDATE TO authenticated
    USING (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('document_studio.create'))
    WITH CHECK (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('document_studio.create'));
CREATE POLICY rls_certificates_delete ON certificates
    FOR DELETE TO authenticated
    USING (is_super_admin());

CREATE POLICY rls_bulk_exports_select ON bulk_export_jobs
    FOR SELECT TO authenticated
    USING (can_access_tenant(tenant_id) AND (requested_by = (SELECT auth.uid()) OR is_admin()));
CREATE POLICY rls_bulk_exports_insert ON bulk_export_jobs
    FOR INSERT TO authenticated
    WITH CHECK (can_access_tenant(tenant_id) AND requested_by = (SELECT auth.uid()) AND has_permission('report.export'));
CREATE POLICY rls_bulk_exports_update ON bulk_export_jobs
    FOR UPDATE TO authenticated
    USING (is_admin() AND can_access_tenant(tenant_id))
    WITH CHECK (is_admin() AND can_access_tenant(tenant_id));
CREATE POLICY rls_bulk_exports_delete ON bulk_export_jobs
    FOR DELETE TO authenticated
    USING (is_super_admin());

CREATE POLICY rls_storage_meta_select ON storage_metadata
    FOR SELECT TO authenticated
    USING (can_access_tenant(tenant_id) AND (hospital_id IS NULL OR can_access_hospital(hospital_id)));
CREATE POLICY rls_storage_meta_insert ON storage_metadata
    FOR INSERT TO authenticated
    WITH CHECK (can_access_tenant(tenant_id) AND uploaded_by = (SELECT auth.uid()));
CREATE POLICY rls_storage_meta_delete ON storage_metadata
    FOR DELETE TO authenticated
    USING (is_super_admin());

-- ============================================================================
-- 5. PAYMENTS & EMAIL LOGS POLICIES
-- ============================================================================

CREATE POLICY rls_payments_select ON payments
    FOR SELECT TO authenticated
    USING (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('payment.view'));
CREATE POLICY rls_payments_insert ON payments
    FOR INSERT TO authenticated
    WITH CHECK (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('payment.record'));
CREATE POLICY rls_payments_update ON payments
    FOR UPDATE TO authenticated
    USING (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('payment.manage'))
    WITH CHECK (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('payment.manage'));
CREATE POLICY rls_payments_delete ON payments
    FOR DELETE TO authenticated
    USING (is_super_admin());

CREATE POLICY rls_email_logs_select ON email_logs
    FOR SELECT TO authenticated
    USING (can_access_tenant(tenant_id) AND (hospital_id IS NULL OR can_access_hospital(hospital_id)));
CREATE POLICY rls_email_logs_insert ON email_logs
    FOR INSERT TO authenticated
    WITH CHECK (can_access_tenant(tenant_id) AND sent_by = (SELECT auth.uid()));

-- ============================================================================
-- 6. HOSPITAL-SCOPED STAFF CHAT POLICIES (STRICT ISOLATION)
-- ============================================================================

CREATE POLICY rls_chat_threads_select ON chat_threads
    FOR SELECT TO authenticated
    USING (can_access_chat_thread(id));
CREATE POLICY rls_chat_threads_insert ON chat_threads
    FOR INSERT TO authenticated
    WITH CHECK (
        has_permission('chat.send')
        AND created_by = (SELECT auth.uid())
        AND (
            is_super_admin()
            OR (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND thread_type <> 'CROSS_HOSPITAL')
        )
    );
CREATE POLICY rls_chat_threads_update ON chat_threads
    FOR UPDATE TO authenticated
    USING (can_access_chat_thread(id))
    WITH CHECK (can_access_chat_thread(id));
CREATE POLICY rls_chat_threads_delete ON chat_threads
    FOR DELETE TO authenticated
    USING (is_super_admin());

CREATE POLICY rls_chat_messages_select ON chat_messages
    FOR SELECT TO authenticated
    USING (can_access_chat_thread(thread_id));
CREATE POLICY rls_chat_messages_insert ON chat_messages
    FOR INSERT TO authenticated
    WITH CHECK (
        has_permission('chat.send')
        AND sender_id = (SELECT auth.uid())
        AND can_access_chat_thread(thread_id)
    );
CREATE POLICY rls_chat_messages_update ON chat_messages
    FOR UPDATE TO authenticated
    USING (can_access_chat_thread(thread_id))
    WITH CHECK (can_access_chat_thread(thread_id));

-- ============================================================================
-- 7. AI REQUESTS LOG (APPEND-ONLY) & USAGE TRACKING POLICIES
-- ============================================================================

CREATE POLICY rls_ai_log_select ON ai_requests_log
    FOR SELECT TO authenticated
    USING (
        is_super_admin()
        OR (can_access_tenant(tenant_id) AND (user_id = (SELECT auth.uid()) OR has_permission('audit.view')))
    );
CREATE POLICY rls_ai_log_insert ON ai_requests_log
    FOR INSERT TO authenticated
    WITH CHECK (can_access_tenant(tenant_id) AND user_id = (SELECT auth.uid()) AND has_permission('ai.use'));

CREATE POLICY rls_usage_tracking_select ON usage_tracking
    FOR SELECT TO authenticated
    USING (can_access_tenant(tenant_id) AND has_permission('analytics.view'));
CREATE POLICY rls_usage_tracking_insert ON usage_tracking
    FOR INSERT TO authenticated
    WITH CHECK (is_admin() AND can_access_tenant(tenant_id));
CREATE POLICY rls_usage_tracking_update ON usage_tracking
    FOR UPDATE TO authenticated
    USING (is_admin() AND can_access_tenant(tenant_id))
    WITH CHECK (is_admin() AND can_access_tenant(tenant_id));

-- ============================================================================
-- 8. SEED V2.0.0 PERMISSIONS, ROLE MAPPINGS, DEFAULT TENANT & TEMPLATES
-- ============================================================================

INSERT INTO permissions (code, label, module) VALUES
    ('document_studio.view',   'View Document Studio',        'document_studio'),
    ('document_studio.create', 'Create Studio Documents',     'document_studio'),
    ('document_studio.manage', 'Manage Document Templates',   'document_studio'),
    ('prescription.verify',    'Verify & Finalize Rx',        'clinical'),
    ('payment.view',           'View Payments & Receipts',    'payments'),
    ('payment.record',         'Record Payments',             'payments'),
    ('payment.manage',         'Manage & Refund Payments',    'payments'),
    ('chat.view',              'View Hospital Staff Chat',    'staff_chat'),
    ('chat.send',              'Send Hospital Staff Messages','staff_chat'),
    ('ai.use',                 'Use Helpster AI Copilot',     'ai_copilot'),
    ('ai.commit_note',         'Commit Verified AI Notes',    'ai_copilot'),
    ('tenant.manage',          'Manage Tenants & Quotas',     'admin')
ON CONFLICT (code) DO NOTHING;

-- SUPER_ADMIN receives all v2.0.0 permissions.
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r, permissions p
WHERE r.code = 'SUPER_ADMIN'
  AND NOT EXISTS (
      SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
  );

-- ADMIN
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r, permissions p
WHERE r.code = 'ADMIN'
  AND p.code IN (
      'document_studio.view', 'document_studio.create', 'document_studio.manage',
      'payment.view', 'payment.record', 'payment.manage',
      'chat.view', 'chat.send',
      'ai.use', 'ai.commit_note'
  )
  AND NOT EXISTS (
      SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
  );

-- CASE_MANAGER
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r, permissions p
WHERE r.code = 'CASE_MANAGER'
  AND p.code IN (
      'document_studio.view', 'document_studio.create',
      'payment.view', 'payment.record',
      'chat.view', 'chat.send',
      'ai.use', 'ai.commit_note'
  )
  AND NOT EXISTS (
      SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
  );

-- DOCTOR (licensed clinician verification for AI Rx & OCR)
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r, permissions p
WHERE r.code = 'DOCTOR'
  AND p.code IN (
      'document_studio.view', 'document_studio.create', 'prescription.verify',
      'chat.view', 'chat.send',
      'ai.use', 'ai.commit_note'
  )
  AND NOT EXISTS (
      SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
  );

-- FIELD_OFFICER & VOLUNTEER
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r, permissions p
WHERE r.code IN ('FIELD_OFFICER', 'VOLUNTEER')
  AND p.code IN ('document_studio.view', 'chat.view', 'chat.send', 'ai.use')
  AND NOT EXISTS (
      SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
  );

-- AUDITOR (strictly read-only + compliance AI scans)
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r, permissions p
WHERE r.code = 'AUDITOR'
  AND p.code IN ('document_studio.view', 'payment.view', 'ai.use')
  AND NOT EXISTS (
      SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
  );

-- Default primary humanitarian tenant & starter Document Studio templates.
INSERT INTO tenants (id, slug, name, legal_name, primary_color_hex, default_currency, ai_quota_monthly)
VALUES (
    '11111111-1111-4111-8111-111111111111',
    'helpster-care-bd',
    'Helpster Care Bangladesh',
    'Helpster Care Humanitarian Healthcare Foundation',
    '#0E7C7B',
    'BDT',
    10000
)
ON CONFLICT (slug) DO NOTHING;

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

-- === DOWN ===================================================================
-- DROP FUNCTION IF EXISTS can_access_chat_thread(UUID);
-- DROP FUNCTION IF EXISTS can_access_tenant(UUID);
