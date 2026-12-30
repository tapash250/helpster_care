-- Migration: unified_v2_schema
-- Purpose:   Helpster Care v2.0.0 unified multi-tenancy, Document Studio,
--            Bangladesh payments, hospital-scoped Staff Chat, and AI Copilot tables.
--            Additive and reversible; does not alter previously applied migrations.
-- Reference: docs/architecture/ADR-0006-unified-v2-consolidation.md
-- Reversible: yes

-- === UP =====================================================================

-- ============================================================================
-- 1. HIERARCHICAL MULTI-TENANCY, SETTINGS, BRANCHES & DOCTORS
-- ============================================================================

CREATE TABLE IF NOT EXISTS tenants (
    id                 UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    slug               TEXT NOT NULL UNIQUE,
    name               TEXT NOT NULL,
    legal_name         TEXT,
    logo_url           TEXT,
    primary_color_hex  TEXT NOT NULL DEFAULT '#0E7C7B',
    default_currency   TEXT NOT NULL DEFAULT 'BDT',
    ai_quota_monthly   INT NOT NULL DEFAULT 5000 CHECK (ai_quota_monthly >= 0),
    storage_quota_mb   INT NOT NULL DEFAULT 10240 CHECK (storage_quota_mb > 0),
    is_active          BOOLEAN NOT NULL DEFAULT true,
    created_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
    created_by         UUID REFERENCES users (id),
    updated_by         UUID REFERENCES users (id)
);

CREATE INDEX IF NOT EXISTS idx_tenants_slug   ON tenants (slug);
CREATE INDEX IF NOT EXISTS idx_tenants_active ON tenants (is_active);

-- Multi-tenant organization memberships (users may belong to multiple tenants).
CREATE TABLE IF NOT EXISTS memberships (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id           UUID NOT NULL REFERENCES tenants (id) ON DELETE CASCADE,
    user_id             UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    role_id             UUID NOT NULL REFERENCES roles (id),
    default_hospital_id UUID REFERENCES hospitals (id),
    is_active           BOOLEAN NOT NULL DEFAULT true,
    invited_by          UUID REFERENCES users (id),
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uq_memberships_tenant_user UNIQUE (tenant_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_memberships_tenant ON memberships (tenant_id);
CREATE INDEX IF NOT EXISTS idx_memberships_user   ON memberships (user_id);
CREATE INDEX IF NOT EXISTS idx_memberships_role   ON memberships (role_id);

-- Per-user preferences & active context (tenant/hospital switcher, theme, EN/BN).
CREATE TABLE IF NOT EXISTS user_settings (
    user_id                     UUID PRIMARY KEY REFERENCES users (id) ON DELETE CASCADE,
    active_tenant_id            UUID REFERENCES tenants (id),
    active_hospital_id          UUID REFERENCES hospitals (id),
    theme_mode                  TEXT NOT NULL DEFAULT 'system'
                                  CHECK (theme_mode IN ('system', 'light', 'dark')),
    locale_code                 TEXT NOT NULL DEFAULT 'en'
                                  CHECK (locale_code IN ('en', 'bn')),
    biometric_enabled           BOOLEAN NOT NULL DEFAULT false,
    push_enabled                BOOLEAN NOT NULL DEFAULT true,
    notify_on_approval          BOOLEAN NOT NULL DEFAULT true,
    notify_on_followup          BOOLEAN NOT NULL DEFAULT true,
    notify_on_treatment_update  BOOLEAN NOT NULL DEFAULT true,
    notify_on_message           BOOLEAN NOT NULL DEFAULT true,
    email_digest                BOOLEAN NOT NULL DEFAULT false,
    created_at                  TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at                  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Link existing hospitals & patients into tenants (additive, backward-compatible).
ALTER TABLE hospitals
    ADD COLUMN IF NOT EXISTS tenant_id UUID REFERENCES tenants (id);
CREATE INDEX IF NOT EXISTS idx_hospitals_tenant ON hospitals (tenant_id);

ALTER TABLE patients
    ADD COLUMN IF NOT EXISTS tenant_id UUID REFERENCES tenants (id);
CREATE INDEX IF NOT EXISTS idx_patients_tenant ON patients (tenant_id);

-- ICU & lock metadata on beds for ICU/Reserved bed lock guards (AGENTS.md §6A).
ALTER TABLE beds
    ADD COLUMN IF NOT EXISTS is_icu BOOLEAN NOT NULL DEFAULT false,
    ADD COLUMN IF NOT EXISTS lock_reason TEXT;

-- Hospital branches (sub-facilities / outreach clinics under a hospital).
CREATE TABLE IF NOT EXISTS branches (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id   UUID NOT NULL REFERENCES tenants (id) ON DELETE CASCADE,
    hospital_id UUID NOT NULL REFERENCES hospitals (id) ON DELETE CASCADE,
    name        TEXT NOT NULL,
    code        TEXT NOT NULL,
    address     TEXT,
    phone       TEXT,
    is_active   BOOLEAN NOT NULL DEFAULT true,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    created_by  UUID REFERENCES users (id),
    updated_by  UUID REFERENCES users (id),
    CONSTRAINT uq_branches_hospital_code UNIQUE (hospital_id, code)
);

CREATE INDEX IF NOT EXISTS idx_branches_tenant   ON branches (tenant_id);
CREATE INDEX IF NOT EXISTS idx_branches_hospital ON branches (hospital_id);

-- Clinician directory (doctors linked to hospitals & departments).
CREATE TABLE IF NOT EXISTS doctors (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id     UUID NOT NULL REFERENCES tenants (id) ON DELETE CASCADE,
    user_id       UUID REFERENCES users (id),
    hospital_id   UUID NOT NULL REFERENCES hospitals (id) ON DELETE CASCADE,
    department_id UUID REFERENCES departments (id),
    full_name     TEXT NOT NULL,
    bmdc_reg_no   TEXT,
    specialty     TEXT NOT NULL,
    qualification TEXT,
    phone         TEXT,
    email         TEXT,
    is_active     BOOLEAN NOT NULL DEFAULT true,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    created_by    UUID REFERENCES users (id),
    updated_by    UUID REFERENCES users (id)
);

CREATE INDEX IF NOT EXISTS idx_doctors_tenant   ON doctors (tenant_id);
CREATE INDEX IF NOT EXISTS idx_doctors_hospital ON doctors (hospital_id);
CREATE INDEX IF NOT EXISTS idx_doctors_user     ON doctors (user_id);

-- Charity case wrapper for multi-episode funding, donor grants & triage priority.
CREATE TABLE IF NOT EXISTS cases (
    id                    UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id             UUID NOT NULL REFERENCES tenants (id) ON DELETE CASCADE,
    patient_id            UUID NOT NULL REFERENCES patients (id) ON DELETE CASCADE,
    hospital_id           UUID REFERENCES hospitals (id),
    case_code             TEXT NOT NULL UNIQUE,
    chief_complaint       TEXT NOT NULL,
    priority              TEXT NOT NULL DEFAULT 'NORMAL'
                            CHECK (priority IN ('LOW', 'NORMAL', 'HIGH', 'CRITICAL')),
    status                TEXT NOT NULL DEFAULT 'OPEN'
                            CHECK (status IN ('OPEN', 'IN_REVIEW', 'APPROVED', 'ACTIVE', 'CLOSED', 'REJECTED')),
    estimated_cost        NUMERIC(12, 2) NOT NULL DEFAULT 0 CHECK (estimated_cost >= 0),
    approved_grant_amount NUMERIC(12, 2) NOT NULL DEFAULT 0 CHECK (approved_grant_amount >= 0),
    donor_fund_name       TEXT,
    is_deleted            BOOLEAN NOT NULL DEFAULT false,
    deleted_at            TIMESTAMPTZ,
    deleted_by            UUID REFERENCES users (id),
    created_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
    created_by            UUID REFERENCES users (id),
    updated_by            UUID REFERENCES users (id)
);

CREATE INDEX IF NOT EXISTS idx_cases_tenant   ON cases (tenant_id);
CREATE INDEX IF NOT EXISTS idx_cases_patient  ON cases (patient_id);
CREATE INDEX IF NOT EXISTS idx_cases_hospital ON cases (hospital_id);
CREATE INDEX IF NOT EXISTS idx_cases_status   ON cases (status);

-- Backend-generated sequential immutable patient IDs (PAT-YYYY-NNNNNN).
CREATE SEQUENCE IF NOT EXISTS patient_code_seq START 1;

CREATE OR REPLACE FUNCTION next_patient_code() RETURNS TEXT
LANGUAGE plpgsql
SECURITY INVOKER
AS $$
DECLARE
    v_seq BIGINT;
BEGIN
    v_seq := nextval('patient_code_seq');
    RETURN 'PAT-' || to_char(now(), 'YYYY') || '-' || lpad(v_seq::TEXT, 6, '0');
END;
$$;

-- ============================================================================
-- 2. DOCUMENT STUDIO & CUSTOMIZABLE TEMPLATE ENGINE
-- ============================================================================

CREATE TABLE IF NOT EXISTS templates (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id   UUID NOT NULL REFERENCES tenants (id) ON DELETE CASCADE,
    hospital_id UUID REFERENCES hospitals (id) ON DELETE CASCADE,
    module_type TEXT NOT NULL
                  CHECK (module_type IN ('INVOICE', 'REPORT', 'CERTIFICATE', 'PRESCRIPTION')),
    name        TEXT NOT NULL,
    style_key   TEXT NOT NULL,
    layout_json JSONB NOT NULL DEFAULT '{}'::JSONB,
    css_tokens  JSONB NOT NULL DEFAULT '{}'::JSONB,
    is_default  BOOLEAN NOT NULL DEFAULT false,
    is_active   BOOLEAN NOT NULL DEFAULT true,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    created_by  UUID REFERENCES users (id),
    updated_by  UUID REFERENCES users (id)
);

CREATE INDEX IF NOT EXISTS idx_templates_tenant_module ON templates (tenant_id, module_type);
CREATE INDEX IF NOT EXISTS idx_templates_hospital      ON templates (hospital_id);

CREATE TABLE IF NOT EXISTS invoices (
    id                   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id            UUID NOT NULL REFERENCES tenants (id) ON DELETE CASCADE,
    hospital_id          UUID NOT NULL REFERENCES hospitals (id) ON DELETE CASCADE,
    patient_id           UUID REFERENCES patients (id),
    invoice_number       TEXT NOT NULL,
    client_name          TEXT NOT NULL,
    client_address       TEXT,
    client_phone         TEXT,
    client_email         TEXT,
    line_items           JSONB NOT NULL DEFAULT '[]'::JSONB,
    subtotal             NUMERIC(12, 2) NOT NULL DEFAULT 0 CHECK (subtotal >= 0),
    tax_rate             NUMERIC(5, 2) NOT NULL DEFAULT 0 CHECK (tax_rate >= 0 AND tax_rate <= 100),
    tax_amount           NUMERIC(12, 2) NOT NULL DEFAULT 0 CHECK (tax_amount >= 0),
    discount_amount      NUMERIC(12, 2) NOT NULL DEFAULT 0 CHECK (discount_amount >= 0),
    total_amount         NUMERIC(12, 2) NOT NULL DEFAULT 0 CHECK (total_amount >= 0),
    paid_amount          NUMERIC(12, 2) NOT NULL DEFAULT 0 CHECK (paid_amount >= 0),
    due_amount           NUMERIC(12, 2) NOT NULL DEFAULT 0 CHECK (due_amount >= 0),
    payment_status       TEXT NOT NULL DEFAULT 'DUE'
                           CHECK (payment_status IN ('DUE', 'PARTIAL', 'PAID', 'VOID')),
    currency             TEXT NOT NULL DEFAULT 'BDT',
    due_date             DATE,
    template_id          UUID REFERENCES templates (id),
    qr_verification_hash TEXT NOT NULL,
    ai_generated         BOOLEAN NOT NULL DEFAULT false,
    notes                TEXT,
    is_deleted           BOOLEAN NOT NULL DEFAULT false,
    deleted_at           TIMESTAMPTZ,
    deleted_by           UUID REFERENCES users (id),
    created_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
    created_by           UUID REFERENCES users (id),
    updated_by           UUID REFERENCES users (id),
    CONSTRAINT uq_invoices_tenant_number UNIQUE (tenant_id, invoice_number)
);

CREATE INDEX IF NOT EXISTS idx_invoices_tenant   ON invoices (tenant_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_invoices_hospital ON invoices (hospital_id, payment_status);
CREATE INDEX IF NOT EXISTS idx_invoices_patient  ON invoices (patient_id);

CREATE TABLE IF NOT EXISTS reports (
    id                   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id            UUID NOT NULL REFERENCES tenants (id) ON DELETE CASCADE,
    hospital_id          UUID NOT NULL REFERENCES hospitals (id) ON DELETE CASCADE,
    patient_id           UUID REFERENCES patients (id),
    report_number        TEXT NOT NULL,
    report_type          TEXT NOT NULL
                           CHECK (report_type IN ('CLINICAL', 'OPERATIONAL', 'FINANCIAL', 'DONOR', 'DISEASE', 'CUSTOM')),
    title                TEXT NOT NULL,
    period_start         DATE,
    period_end           DATE,
    metrics_json         JSONB NOT NULL DEFAULT '{}'::JSONB,
    summary_markdown     TEXT NOT NULL DEFAULT '',
    template_id          UUID REFERENCES templates (id),
    qr_verification_hash TEXT NOT NULL,
    ai_generated         BOOLEAN NOT NULL DEFAULT false,
    status               TEXT NOT NULL DEFAULT 'DRAFT'
                           CHECK (status IN ('DRAFT', 'FINAL', 'ARCHIVED')),
    is_deleted           BOOLEAN NOT NULL DEFAULT false,
    deleted_at           TIMESTAMPTZ,
    deleted_by           UUID REFERENCES users (id),
    created_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
    created_by           UUID REFERENCES users (id),
    updated_by           UUID REFERENCES users (id),
    CONSTRAINT uq_reports_tenant_number UNIQUE (tenant_id, report_number)
);

CREATE INDEX IF NOT EXISTS idx_reports_tenant   ON reports (tenant_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_reports_hospital ON reports (hospital_id, report_type);
CREATE INDEX IF NOT EXISTS idx_reports_patient  ON reports (patient_id);

CREATE TABLE IF NOT EXISTS certificates (
    id                   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id            UUID NOT NULL REFERENCES tenants (id) ON DELETE CASCADE,
    hospital_id          UUID NOT NULL REFERENCES hospitals (id) ON DELETE CASCADE,
    patient_id           UUID REFERENCES patients (id),
    certificate_number   TEXT NOT NULL,
    certificate_type     TEXT NOT NULL
                           CHECK (certificate_type IN ('MEDICAL', 'FITNESS', 'DISCHARGE', 'CHARITY_GRANT', 'ATTENDANCE')),
    recipient_name       TEXT NOT NULL,
    title                TEXT NOT NULL,
    body_text            TEXT NOT NULL,
    issuer_name          TEXT NOT NULL,
    issuer_title         TEXT,
    issued_date          DATE NOT NULL DEFAULT CURRENT_DATE,
    template_id          UUID REFERENCES templates (id),
    qr_verification_hash TEXT NOT NULL,
    ai_generated         BOOLEAN NOT NULL DEFAULT false,
    is_verified          BOOLEAN NOT NULL DEFAULT false,
    verified_by          UUID REFERENCES users (id),
    is_deleted           BOOLEAN NOT NULL DEFAULT false,
    deleted_at           TIMESTAMPTZ,
    deleted_by           UUID REFERENCES users (id),
    created_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
    created_by           UUID REFERENCES users (id),
    updated_by           UUID REFERENCES users (id),
    CONSTRAINT uq_certificates_tenant_number UNIQUE (tenant_id, certificate_number)
);

CREATE INDEX IF NOT EXISTS idx_certificates_tenant   ON certificates (tenant_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_certificates_hospital ON certificates (hospital_id);
CREATE INDEX IF NOT EXISTS idx_certificates_patient  ON certificates (patient_id);

-- Extend existing prescriptions table for Bangladesh-aligned structured AI Rx + clinician gate.
ALTER TABLE prescriptions
    ADD COLUMN IF NOT EXISTS tenant_id              UUID REFERENCES tenants (id),
    ADD COLUMN IF NOT EXISTS hospital_id            UUID REFERENCES hospitals (id),
    ADD COLUMN IF NOT EXISTS rx_number              TEXT,
    ADD COLUMN IF NOT EXISTS probable_diagnosis     TEXT,
    ADD COLUMN IF NOT EXISTS differential_diagnosis JSONB NOT NULL DEFAULT '[]'::JSONB,
    ADD COLUMN IF NOT EXISTS investigation_plan     JSONB NOT NULL DEFAULT '[]'::JSONB,
    ADD COLUMN IF NOT EXISTS treatment_plan         JSONB NOT NULL DEFAULT '[]'::JSONB,
    ADD COLUMN IF NOT EXISTS red_flags              JSONB NOT NULL DEFAULT '[]'::JSONB,
    ADD COLUMN IF NOT EXISTS follow_up_advice       TEXT,
    ADD COLUMN IF NOT EXISTS template_id            UUID REFERENCES templates (id),
    ADD COLUMN IF NOT EXISTS qr_verification_hash   TEXT,
    ADD COLUMN IF NOT EXISTS ai_assisted            BOOLEAN NOT NULL DEFAULT false,
    ADD COLUMN IF NOT EXISTS clinician_verified     BOOLEAN NOT NULL DEFAULT false,
    ADD COLUMN IF NOT EXISTS verified_by            UUID REFERENCES users (id),
    ADD COLUMN IF NOT EXISTS verified_at            TIMESTAMPTZ,
    ADD COLUMN IF NOT EXISTS status                 TEXT NOT NULL DEFAULT 'DRAFT'
                               CHECK (status IN ('DRAFT', 'FINALIZED', 'CANCELLED'));

ALTER TABLE prescriptions
    DROP CONSTRAINT IF EXISTS chk_prescriptions_clinician_gate;
ALTER TABLE prescriptions
    ADD CONSTRAINT chk_prescriptions_clinician_gate
    CHECK (status <> 'FINALIZED' OR (clinician_verified = true AND verified_by IS NOT NULL));

CREATE INDEX IF NOT EXISTS idx_prescriptions_tenant   ON prescriptions (tenant_id);
CREATE INDEX IF NOT EXISTS idx_prescriptions_hospital ON prescriptions (hospital_id);

-- Bulk ZIP export jobs & cloud storage metadata tracking.
CREATE TABLE IF NOT EXISTS bulk_export_jobs (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id     UUID NOT NULL REFERENCES tenants (id) ON DELETE CASCADE,
    hospital_id   UUID REFERENCES hospitals (id),
    requested_by  UUID NOT NULL REFERENCES users (id),
    export_type   TEXT NOT NULL CHECK (export_type IN ('INVOICES', 'REPORTS', 'CERTIFICATES', 'PRESCRIPTIONS', 'PATIENT_BUNDLE')),
    format        TEXT NOT NULL DEFAULT 'ZIP' CHECK (format IN ('ZIP', 'PDF', 'DOCX', 'CSV')),
    document_ids  UUID[] NOT NULL DEFAULT '{}'::UUID[],
    item_count    INT NOT NULL DEFAULT 0 CHECK (item_count >= 0),
    status        TEXT NOT NULL DEFAULT 'QUEUED' CHECK (status IN ('QUEUED', 'PROCESSING', 'COMPLETED', 'FAILED')),
    storage_path  TEXT,
    error_message TEXT,
    completed_at  TIMESTAMPTZ,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_bulk_exports_tenant ON bulk_export_jobs (tenant_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_bulk_exports_user   ON bulk_export_jobs (requested_by);

CREATE TABLE IF NOT EXISTS storage_metadata (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       UUID NOT NULL REFERENCES tenants (id) ON DELETE CASCADE,
    hospital_id     UUID REFERENCES hospitals (id),
    bucket_name     TEXT NOT NULL CHECK (bucket_name IN ('patients', 'avatars', 'hospital_documents', 'reports', 'exports', 'system')),
    storage_path    TEXT NOT NULL UNIQUE,
    mime_type       TEXT NOT NULL,
    size_bytes      BIGINT NOT NULL CHECK (size_bytes >= 0),
    checksum_sha256 TEXT,
    uploaded_by     UUID NOT NULL REFERENCES users (id),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_storage_meta_tenant   ON storage_metadata (tenant_id, bucket_name);
CREATE INDEX IF NOT EXISTS idx_storage_meta_hospital ON storage_metadata (hospital_id);

-- ============================================================================
-- 3. BANGLADESH-READY PAYMENTS & TRANSACTIONAL EMAIL LOGS
-- ============================================================================

CREATE TABLE IF NOT EXISTS payments (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       UUID NOT NULL REFERENCES tenants (id) ON DELETE CASCADE,
    hospital_id     UUID NOT NULL REFERENCES hospitals (id) ON DELETE CASCADE,
    invoice_id      UUID NOT NULL REFERENCES invoices (id) ON DELETE RESTRICT,
    patient_id      UUID REFERENCES patients (id),
    receipt_number  TEXT NOT NULL,
    method          TEXT NOT NULL CHECK (method IN ('CASH', 'BKASH', 'NAGAD', 'CARD')),
    amount          NUMERIC(12, 2) NOT NULL CHECK (amount > 0),
    tendered_amount NUMERIC(12, 2) CHECK (tendered_amount IS NULL OR tendered_amount >= amount),
    change_amount   NUMERIC(12, 2) NOT NULL DEFAULT 0 CHECK (change_amount >= 0),
    transaction_ref TEXT,
    payer_phone     TEXT,
    status          TEXT NOT NULL DEFAULT 'COMPLETED'
                      CHECK (status IN ('COMPLETED', 'PENDING', 'FAILED', 'REFUNDED')),
    paid_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
    notes           TEXT,
    is_deleted      BOOLEAN NOT NULL DEFAULT false,
    deleted_at      TIMESTAMPTZ,
    deleted_by      UUID REFERENCES users (id),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    created_by      UUID REFERENCES users (id),
    updated_by      UUID REFERENCES users (id),
    CONSTRAINT uq_payments_tenant_receipt UNIQUE (tenant_id, receipt_number)
);

CREATE INDEX IF NOT EXISTS idx_payments_tenant   ON payments (tenant_id, paid_at DESC);
CREATE INDEX IF NOT EXISTS idx_payments_hospital ON payments (hospital_id, method);
CREATE INDEX IF NOT EXISTS idx_payments_invoice  ON payments (invoice_id);
CREATE INDEX IF NOT EXISTS idx_payments_patient  ON payments (patient_id);

-- Automatic invoice paid/due/status reconciliation trigger.
CREATE OR REPLACE FUNCTION reconcile_invoice_payment() RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY INVOKER
AS $$
DECLARE
    v_total_paid NUMERIC(12, 2);
    v_invoice_total NUMERIC(12, 2);
    v_new_due NUMERIC(12, 2);
    v_new_status TEXT;
BEGIN
    SELECT COALESCE(SUM(amount), 0)
      INTO v_total_paid
      FROM payments
     WHERE invoice_id = NEW.invoice_id
       AND status = 'COMPLETED'
       AND is_deleted = false;

    SELECT total_amount
      INTO v_invoice_total
      FROM invoices
     WHERE id = NEW.invoice_id;

    v_new_due := GREATEST(COALESCE(v_invoice_total, 0) - v_total_paid, 0);
    IF v_new_due = 0 AND COALESCE(v_invoice_total, 0) > 0 THEN
        v_new_status := 'PAID';
    ELSIF v_total_paid > 0 THEN
        v_new_status := 'PARTIAL';
    ELSE
        v_new_status := 'DUE';
    END IF;

    UPDATE invoices
       SET paid_amount = v_total_paid,
           due_amount = v_new_due,
           payment_status = CASE WHEN payment_status = 'VOID' THEN 'VOID' ELSE v_new_status END,
           updated_at = now()
     WHERE id = NEW.invoice_id;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_payments_reconcile_invoice ON payments;
CREATE TRIGGER trg_payments_reconcile_invoice
    AFTER INSERT OR UPDATE ON payments
    FOR EACH ROW
    EXECUTE FUNCTION reconcile_invoice_payment();

-- Transactional email audit log (SES / Resend ready).
CREATE TABLE IF NOT EXISTS email_logs (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id           UUID NOT NULL REFERENCES tenants (id) ON DELETE CASCADE,
    hospital_id         UUID REFERENCES hospitals (id),
    recipient_email     TEXT NOT NULL,
    subject             TEXT NOT NULL,
    template_type       TEXT NOT NULL,
    reference_entity    TEXT,
    reference_id        UUID,
    provider            TEXT NOT NULL DEFAULT 'RESEND' CHECK (provider IN ('SES', 'RESEND', 'SMTP')),
    provider_message_id TEXT,
    status              TEXT NOT NULL DEFAULT 'QUEUED' CHECK (status IN ('QUEUED', 'SENT', 'DELIVERED', 'FAILED')),
    error_message       TEXT,
    sent_by             UUID REFERENCES users (id),
    sent_at             TIMESTAMPTZ,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_email_logs_tenant   ON email_logs (tenant_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_email_logs_hospital ON email_logs (hospital_id);
CREATE INDEX IF NOT EXISTS idx_email_logs_ref      ON email_logs (reference_entity, reference_id);

-- ============================================================================
-- 4. HOSPITAL-SCOPED STAFF CHAT
-- ============================================================================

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

-- ============================================================================
-- 5. AI COPILOT REQUEST AUDIT LOGS & QUOTA TRACKING
-- ============================================================================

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

-- Attach set_updated_at() trigger to mutable v2 tables.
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

-- === DOWN ===================================================================
-- DROP TABLE IF EXISTS usage_tracking, ai_requests_log, chat_messages, chat_threads,
--     email_logs, payments, storage_metadata, bulk_export_jobs, certificates,
--     reports, invoices, templates, cases, doctors, branches, user_settings,
--     memberships, tenants CASCADE;
-- DROP FUNCTION IF EXISTS reconcile_invoice_payment();
-- DROP FUNCTION IF EXISTS next_patient_code();
-- DROP SEQUENCE IF EXISTS patient_code_seq;
