-- Helpster Care v2.0.0 Supabase Setup — Part 7 of 9
CREATE TABLE IF NOT EXISTS chat_threads (
    id                   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id            UUID NOT NULL REFERENCES tenants (id) ON DELETE CASCADE,
    hospital_id          UUID NOT NULL REFERENCES hospitals (id) ON DELETE CASCADE,
    thread_type          TEXT NOT NULL CHECK (thread_type IN ('DIRECT', 'GROUP', 'CROSS_HOSPITAL')),
    title                TEXT NOT NULL,
    patient_id           UUID REFERENCES patients (id),
    participant_ids      UUID[] NOT NULL DEFAULT '{}'::UUID[],
    last_message_preview TEXT,
    last_message_at      TIMESTAMPTZ,
    created_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
    created_by           UUID NOT NULL REFERENCES users (id),
    updated_by           UUID REFERENCES users (id)
);

CREATE INDEX IF NOT EXISTS idx_chat_threads_tenant   ON chat_threads (tenant_id);

CREATE INDEX IF NOT EXISTS idx_chat_threads_hospital ON chat_threads (hospital_id, last_message_at DESC);

CREATE INDEX IF NOT EXISTS idx_chat_threads_members  ON chat_threads USING GIN (participant_ids);

CREATE TABLE IF NOT EXISTS chat_messages (
    id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id      UUID NOT NULL REFERENCES tenants (id) ON DELETE CASCADE,
    hospital_id    UUID NOT NULL REFERENCES hospitals (id) ON DELETE CASCADE,
    thread_id      UUID NOT NULL REFERENCES chat_threads (id) ON DELETE CASCADE,
    sender_id      UUID NOT NULL REFERENCES users (id),
    sender_name    TEXT NOT NULL,
    body           TEXT NOT NULL CHECK (length(trim(body)) > 0),
    patient_ref_id UUID REFERENCES patients (id),
    read_by        UUID[] NOT NULL DEFAULT '{}'::UUID[],
    client_temp_id TEXT,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_chat_messages_thread   ON chat_messages (thread_id, created_at ASC);

CREATE INDEX IF NOT EXISTS idx_chat_messages_hospital ON chat_messages (hospital_id);

CREATE INDEX IF NOT EXISTS idx_chat_messages_sender   ON chat_messages (sender_id);

CREATE TABLE IF NOT EXISTS ai_requests_log (
    id                 UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id          UUID NOT NULL REFERENCES tenants (id) ON DELETE CASCADE,
    hospital_id        UUID REFERENCES hospitals (id),
    user_id            UUID NOT NULL REFERENCES users (id),
    patient_id         UUID REFERENCES patients (id),
    module_key         TEXT NOT NULL,
    model_id           TEXT NOT NULL,
    prompt_type        TEXT NOT NULL,
    input_tokens       INT NOT NULL DEFAULT 0 CHECK (input_tokens >= 0),
    output_tokens      INT NOT NULL DEFAULT 0 CHECK (output_tokens >= 0),
    latency_ms         INT NOT NULL DEFAULT 0 CHECK (latency_ms >= 0),
    tool_invoked       TEXT,
    status             TEXT NOT NULL DEFAULT 'SUCCESS' CHECK (status IN ('SUCCESS', 'DENIED', 'QUOTA_EXCEEDED', 'ERROR')),
    clinician_verified BOOLEAN NOT NULL DEFAULT false,
    created_at         TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_ai_log_tenant   ON ai_requests_log (tenant_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_ai_log_hospital ON ai_requests_log (hospital_id);

CREATE INDEX IF NOT EXISTS idx_ai_log_user     ON ai_requests_log (user_id);

CREATE TABLE IF NOT EXISTS usage_tracking (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id           UUID NOT NULL REFERENCES tenants (id) ON DELETE CASCADE,
    period_month        TEXT NOT NULL CHECK (period_month ~ '^[0-9]{4}-[0-9]{2}$'),
    ai_calls_used       INT NOT NULL DEFAULT 0 CHECK (ai_calls_used >= 0),
    documents_generated INT NOT NULL DEFAULT 0 CHECK (documents_generated >= 0),
    storage_bytes_used  BIGINT NOT NULL DEFAULT 0 CHECK (storage_bytes_used >= 0),
    emails_sent         INT NOT NULL DEFAULT 0 CHECK (emails_sent >= 0),
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uq_usage_tracking_tenant_month UNIQUE (tenant_id, period_month)
);

CREATE INDEX IF NOT EXISTS idx_usage_tracking_tenant ON usage_tracking (tenant_id, period_month);

DO $$
DECLARE
    tbl TEXT;
BEGIN
    FOREACH tbl IN ARRAY ARRAY[
        'tenants', 'memberships', 'user_settings', 'branches', 'doctors', 'cases',
        'templates', 'invoices', 'reports', 'certificates', 'bulk_export_jobs',
        'payments', 'chat_threads', 'usage_tracking'
    ] LOOP
        EXECUTE format('DROP TRIGGER IF EXISTS trg_%I_updated_at ON %I;', tbl, tbl);
        EXECUTE format(
            'CREATE TRIGGER trg_%I_updated_at BEFORE UPDATE ON %I FOR EACH ROW EXECUTE FUNCTION set_updated_at();',
            tbl, tbl
        );
    END LOOP;
END;
$$;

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

DROP POLICY IF EXISTS rls_tenants_select ON tenants;

CREATE POLICY rls_tenants_select ON tenants
    FOR SELECT TO authenticated
    USING (can_access_tenant(id));

DROP POLICY IF EXISTS rls_tenants_insert ON tenants;

CREATE POLICY rls_tenants_insert ON tenants
    FOR INSERT TO authenticated
    WITH CHECK (is_super_admin());

DROP POLICY IF EXISTS rls_tenants_update ON tenants;

CREATE POLICY rls_tenants_update ON tenants
    FOR UPDATE TO authenticated
    USING (is_super_admin() OR (can_access_tenant(id) AND has_permission('settings.manage')))
    WITH CHECK (is_super_admin() OR (can_access_tenant(id) AND has_permission('settings.manage')));

DROP POLICY IF EXISTS rls_tenants_delete ON tenants;

CREATE POLICY rls_tenants_delete ON tenants
    FOR DELETE TO authenticated
    USING (is_super_admin());

DROP POLICY IF EXISTS rls_memberships_select ON memberships;

CREATE POLICY rls_memberships_select ON memberships
    FOR SELECT TO authenticated
    USING (user_id = (SELECT auth.uid()) OR (can_access_tenant(tenant_id) AND has_permission('user.manage')));

DROP POLICY IF EXISTS rls_memberships_insert ON memberships;

CREATE POLICY rls_memberships_insert ON memberships
    FOR INSERT TO authenticated
    WITH CHECK (is_super_admin() OR (can_access_tenant(tenant_id) AND has_permission('user.manage')));

DROP POLICY IF EXISTS rls_memberships_update ON memberships;

CREATE POLICY rls_memberships_update ON memberships
    FOR UPDATE TO authenticated
    USING (is_super_admin() OR (can_access_tenant(tenant_id) AND has_permission('user.manage')))
    WITH CHECK (is_super_admin() OR (can_access_tenant(tenant_id) AND has_permission('user.manage')));

DROP POLICY IF EXISTS rls_memberships_delete ON memberships;

CREATE POLICY rls_memberships_delete ON memberships
    FOR DELETE TO authenticated
    USING (is_super_admin());

DROP POLICY IF EXISTS rls_user_settings_select ON user_settings;

CREATE POLICY rls_user_settings_select ON user_settings
    FOR SELECT TO authenticated
    USING (user_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS rls_user_settings_insert ON user_settings;

CREATE POLICY rls_user_settings_insert ON user_settings
    FOR INSERT TO authenticated
    WITH CHECK (user_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS rls_user_settings_update ON user_settings;

CREATE POLICY rls_user_settings_update ON user_settings
    FOR UPDATE TO authenticated
    USING (user_id = (SELECT auth.uid()))
    WITH CHECK (user_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS rls_user_settings_delete ON user_settings;

CREATE POLICY rls_user_settings_delete ON user_settings
    FOR DELETE TO authenticated
    USING (user_id = (SELECT auth.uid()) OR is_super_admin());

DROP POLICY IF EXISTS rls_branches_select ON branches;

CREATE POLICY rls_branches_select ON branches
    FOR SELECT TO authenticated
    USING (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id));

DROP POLICY IF EXISTS rls_branches_insert ON branches;

CREATE POLICY rls_branches_insert ON branches
    FOR INSERT TO authenticated
    WITH CHECK (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND is_admin());

DROP POLICY IF EXISTS rls_branches_update ON branches;

CREATE POLICY rls_branches_update ON branches
    FOR UPDATE TO authenticated
    USING (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND is_admin())
    WITH CHECK (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND is_admin());

DROP POLICY IF EXISTS rls_branches_delete ON branches;

CREATE POLICY rls_branches_delete ON branches
    FOR DELETE TO authenticated
    USING (is_super_admin());

DROP POLICY IF EXISTS rls_doctors_select ON doctors;

CREATE POLICY rls_doctors_select ON doctors
    FOR SELECT TO authenticated
    USING (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id));

DROP POLICY IF EXISTS rls_doctors_insert ON doctors;

CREATE POLICY rls_doctors_insert ON doctors
    FOR INSERT TO authenticated
    WITH CHECK (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('doctor.assign'));

DROP POLICY IF EXISTS rls_doctors_update ON doctors;

CREATE POLICY rls_doctors_update ON doctors
    FOR UPDATE TO authenticated
    USING (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('doctor.assign'))
    WITH CHECK (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('doctor.assign'));

DROP POLICY IF EXISTS rls_doctors_delete ON doctors;

CREATE POLICY rls_doctors_delete ON doctors
    FOR DELETE TO authenticated
    USING (is_super_admin());

DROP POLICY IF EXISTS rls_cases_select ON cases;

CREATE POLICY rls_cases_select ON cases
    FOR SELECT TO authenticated
    USING (can_access_tenant(tenant_id) AND can_access_patient(patient_id));

DROP POLICY IF EXISTS rls_cases_insert ON cases;

CREATE POLICY rls_cases_insert ON cases
    FOR INSERT TO authenticated
    WITH CHECK (can_access_tenant(tenant_id) AND has_permission('patient.create'));

DROP POLICY IF EXISTS rls_cases_update ON cases;

CREATE POLICY rls_cases_update ON cases
    FOR UPDATE TO authenticated
    USING (can_access_tenant(tenant_id) AND can_access_patient(patient_id) AND has_permission('patient.update'))
    WITH CHECK (can_access_tenant(tenant_id) AND can_access_patient(patient_id) AND has_permission('patient.update'));

DROP POLICY IF EXISTS rls_cases_delete ON cases;

CREATE POLICY rls_cases_delete ON cases
    FOR DELETE TO authenticated
    USING (is_super_admin());

DROP POLICY IF EXISTS rls_templates_select ON templates;

CREATE POLICY rls_templates_select ON templates
    FOR SELECT TO authenticated
    USING (can_access_tenant(tenant_id) AND (hospital_id IS NULL OR can_access_hospital(hospital_id)));

DROP POLICY IF EXISTS rls_templates_insert ON templates;

CREATE POLICY rls_templates_insert ON templates
    FOR INSERT TO authenticated
    WITH CHECK (can_access_tenant(tenant_id) AND has_permission('document_studio.manage'));

DROP POLICY IF EXISTS rls_templates_update ON templates;

CREATE POLICY rls_templates_update ON templates
    FOR UPDATE TO authenticated
    USING (can_access_tenant(tenant_id) AND has_permission('document_studio.manage'))
    WITH CHECK (can_access_tenant(tenant_id) AND has_permission('document_studio.manage'));

DROP POLICY IF EXISTS rls_templates_delete ON templates;

CREATE POLICY rls_templates_delete ON templates
    FOR DELETE TO authenticated
    USING (is_super_admin() OR (can_access_tenant(tenant_id) AND has_permission('document_studio.manage')));

DROP POLICY IF EXISTS rls_invoices_select ON invoices;

CREATE POLICY rls_invoices_select ON invoices
    FOR SELECT TO authenticated
    USING (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('document_studio.view'));

DROP POLICY IF EXISTS rls_invoices_insert ON invoices;

CREATE POLICY rls_invoices_insert ON invoices
    FOR INSERT TO authenticated
    WITH CHECK (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('document_studio.create'));

DROP POLICY IF EXISTS rls_invoices_update ON invoices;

CREATE POLICY rls_invoices_update ON invoices
    FOR UPDATE TO authenticated
    USING (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('document_studio.create'))
    WITH CHECK (can_access_tenant(tenant_id) AND can_access_hospital(hospital_id) AND has_permission('document_studio.create'));

DROP POLICY IF EXISTS rls_invoices_delete ON invoices;
