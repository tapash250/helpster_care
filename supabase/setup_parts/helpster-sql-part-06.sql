-- Helpster Care v2.0.0 Supabase Setup — Part 6 of 9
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
