-- Helpster Care v2.0.0 Supabase Setup — Part 8 of 9
CREATE POLICY rls_invoices_delete ON invoices
    FOR DELETE TO authenticated
    USING (is_super_admin());

DROP POLICY IF EXISTS rls_reports_select ON reports;

CREATE POLICY rls_reports_select ON reports
    FOR SELECT TO authenticated
    USING (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('document_studio.view'));

DROP POLICY IF EXISTS rls_reports_insert ON reports;

CREATE POLICY rls_reports_insert ON reports
    FOR INSERT TO authenticated
    WITH CHECK (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('document_studio.create'));

DROP POLICY IF EXISTS rls_reports_update ON reports;

CREATE POLICY rls_reports_update ON reports
    FOR UPDATE TO authenticated
    USING (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('document_studio.create'))
    WITH CHECK (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('document_studio.create'));

DROP POLICY IF EXISTS rls_reports_delete ON reports;

CREATE POLICY rls_reports_delete ON reports
    FOR DELETE TO authenticated
    USING (is_super_admin());

DROP POLICY IF EXISTS rls_certificates_select ON certificates;

CREATE POLICY rls_certificates_select ON certificates
    FOR SELECT TO authenticated
    USING (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('document_studio.view'));

DROP POLICY IF EXISTS rls_certificates_insert ON certificates;

CREATE POLICY rls_certificates_insert ON certificates
    FOR INSERT TO authenticated
    WITH CHECK (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('document_studio.create'));

DROP POLICY IF EXISTS rls_certificates_update ON certificates;

CREATE POLICY rls_certificates_update ON certificates
    FOR UPDATE TO authenticated
    USING (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('document_studio.create'))
    WITH CHECK (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('document_studio.create'));

DROP POLICY IF EXISTS rls_certificates_delete ON certificates;

CREATE POLICY rls_certificates_delete ON certificates
    FOR DELETE TO authenticated
    USING (is_super_admin());

DROP POLICY IF EXISTS rls_bulk_exports_select ON bulk_export_jobs;

CREATE POLICY rls_bulk_exports_select ON bulk_export_jobs
    FOR SELECT TO authenticated
    USING (can_access_tenant(tenant_id) AND (requested_by = (SELECT auth.uid()) OR is_admin()));

DROP POLICY IF EXISTS rls_bulk_exports_insert ON bulk_export_jobs;

CREATE POLICY rls_bulk_exports_insert ON bulk_export_jobs
    FOR INSERT TO authenticated
    WITH CHECK (can_access_tenant(tenant_id) AND requested_by = (SELECT auth.uid()) AND has_permission('report.export'));

DROP POLICY IF EXISTS rls_bulk_exports_update ON bulk_export_jobs;

CREATE POLICY rls_bulk_exports_update ON bulk_export_jobs
    FOR UPDATE TO authenticated
    USING (is_admin() AND can_access_tenant(tenant_id))
    WITH CHECK (is_admin() AND can_access_tenant(tenant_id));

DROP POLICY IF EXISTS rls_bulk_exports_delete ON bulk_export_jobs;

CREATE POLICY rls_bulk_exports_delete ON bulk_export_jobs
    FOR DELETE TO authenticated
    USING (is_super_admin());

DROP POLICY IF EXISTS rls_storage_meta_select ON storage_metadata;

CREATE POLICY rls_storage_meta_select ON storage_metadata
    FOR SELECT TO authenticated
    USING (can_access_tenant(tenant_id) AND (hospital_id IS NULL OR can_access_hospital(hospital_id)));

DROP POLICY IF EXISTS rls_storage_meta_insert ON storage_metadata;

CREATE POLICY rls_storage_meta_insert ON storage_metadata
    FOR INSERT TO authenticated
    WITH CHECK (can_access_tenant(tenant_id) AND uploaded_by = (SELECT auth.uid()));

DROP POLICY IF EXISTS rls_storage_meta_delete ON storage_metadata;

CREATE POLICY rls_storage_meta_delete ON storage_metadata
    FOR DELETE TO authenticated
    USING (is_super_admin());

DROP POLICY IF EXISTS rls_payments_select ON payments;

CREATE POLICY rls_payments_select ON payments
    FOR SELECT TO authenticated
    USING (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('payment.view'));

DROP POLICY IF EXISTS rls_payments_insert ON payments;

CREATE POLICY rls_payments_insert ON payments
    FOR INSERT TO authenticated
    WITH CHECK (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('payment.record'));

DROP POLICY IF EXISTS rls_payments_update ON payments;

CREATE POLICY rls_payments_update ON payments
    FOR UPDATE TO authenticated
    USING (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('payment.manage'))
    WITH CHECK (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('payment.manage'));

DROP POLICY IF EXISTS rls_payments_delete ON payments;

CREATE POLICY rls_payments_delete ON payments
    FOR DELETE TO authenticated
    USING (is_super_admin());

DROP POLICY IF EXISTS rls_email_logs_select ON email_logs;

CREATE POLICY rls_email_logs_select ON email_logs
    FOR SELECT TO authenticated
    USING (can_access_tenant(tenant_id) AND (hospital_id IS NULL OR can_access_hospital(hospital_id)));

DROP POLICY IF EXISTS rls_email_logs_insert ON email_logs;

CREATE POLICY rls_email_logs_insert ON email_logs
    FOR INSERT TO authenticated
    WITH CHECK (can_access_tenant(tenant_id) AND sent_by = (SELECT auth.uid()));

DROP POLICY IF EXISTS rls_chat_threads_select ON chat_threads;

CREATE POLICY rls_chat_threads_select ON chat_threads
    FOR SELECT TO authenticated
    USING (can_access_chat_thread(id));

DROP POLICY IF EXISTS rls_chat_threads_insert ON chat_threads;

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

DROP POLICY IF EXISTS rls_chat_threads_update ON chat_threads;

CREATE POLICY rls_chat_threads_update ON chat_threads
    FOR UPDATE TO authenticated
    USING (can_access_chat_thread(id))
    WITH CHECK (can_access_chat_thread(id));

DROP POLICY IF EXISTS rls_chat_threads_delete ON chat_threads;

CREATE POLICY rls_chat_threads_delete ON chat_threads
    FOR DELETE TO authenticated
    USING (is_super_admin());

DROP POLICY IF EXISTS rls_chat_messages_select ON chat_messages;

CREATE POLICY rls_chat_messages_select ON chat_messages
    FOR SELECT TO authenticated
    USING (can_access_chat_thread(thread_id));

DROP POLICY IF EXISTS rls_chat_messages_insert ON chat_messages;

CREATE POLICY rls_chat_messages_insert ON chat_messages
    FOR INSERT TO authenticated
    WITH CHECK (
        has_permission('chat.send')
        AND sender_id = (SELECT auth.uid())
        AND can_access_chat_thread(thread_id)
    );

DROP POLICY IF EXISTS rls_chat_messages_update ON chat_messages;

CREATE POLICY rls_chat_messages_update ON chat_messages
    FOR UPDATE TO authenticated
    USING (can_access_chat_thread(thread_id))
    WITH CHECK (can_access_chat_thread(thread_id));

DROP POLICY IF EXISTS rls_ai_log_select ON ai_requests_log;

CREATE POLICY rls_ai_log_select ON ai_requests_log
    FOR SELECT TO authenticated
    USING (
        is_super_admin()
        OR (can_access_tenant(tenant_id) AND (user_id = (SELECT auth.uid()) OR has_permission('audit.view')))
    );

DROP POLICY IF EXISTS rls_ai_log_insert ON ai_requests_log;

CREATE POLICY rls_ai_log_insert ON ai_requests_log
    FOR INSERT TO authenticated
    WITH CHECK (can_access_tenant(tenant_id) AND user_id = (SELECT auth.uid()) AND has_permission('ai.use'));

DROP POLICY IF EXISTS rls_usage_tracking_select ON usage_tracking;

CREATE POLICY rls_usage_tracking_select ON usage_tracking
    FOR SELECT TO authenticated
    USING (can_access_tenant(tenant_id) AND has_permission('analytics.view'));

DROP POLICY IF EXISTS rls_usage_tracking_insert ON usage_tracking;

CREATE POLICY rls_usage_tracking_insert ON usage_tracking
    FOR INSERT TO authenticated
    WITH CHECK (is_admin() AND can_access_tenant(tenant_id));

DROP POLICY IF EXISTS rls_usage_tracking_update ON usage_tracking;

CREATE POLICY rls_usage_tracking_update ON usage_tracking
    FOR UPDATE TO authenticated
    USING (is_admin() AND can_access_tenant(tenant_id))
    WITH CHECK (is_admin() AND can_access_tenant(tenant_id));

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

INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r, permissions p
WHERE r.code = 'SUPER_ADMIN'
  AND NOT EXISTS (
      SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
  );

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

INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r, permissions p
WHERE r.code IN ('FIELD_OFFICER', 'VOLUNTEER')
  AND p.code IN ('document_studio.view', 'chat.view', 'chat.send', 'ai.use')
  AND NOT EXISTS (
      SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
  );

INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r, permissions p
WHERE r.code = 'AUDITOR'
  AND p.code IN ('document_studio.view', 'payment.view', 'ai.use')
  AND NOT EXISTS (
      SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
  );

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
