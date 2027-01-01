-- Helpster Care v2.0.0 Supabase Setup — Part 2 of 9
CREATE TABLE IF NOT EXISTS diagnoses (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id  UUID NOT NULL REFERENCES patients (id) ON DELETE CASCADE,
    treatment_id UUID REFERENCES treatments (id),
    diagnosis   TEXT NOT NULL,
    diagnosis_type TEXT DEFAULT 'PRIMARY',
    diagnosed_by UUID REFERENCES users (id),
    diagnosed_at DATE NOT NULL DEFAULT CURRENT_DATE,
    notes       TEXT,
    is_active   BOOLEAN NOT NULL DEFAULT true,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_diagnoses_patient ON diagnoses (patient_id);

CREATE TABLE IF NOT EXISTS prescriptions (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id   UUID NOT NULL REFERENCES patients (id) ON DELETE CASCADE,
    treatment_id UUID REFERENCES treatments (id),
    prescribed_by UUID REFERENCES users (id),
    medication   TEXT NOT NULL,
    dosage       TEXT,
    frequency    TEXT,
    duration     TEXT,
    route        TEXT,
    notes        TEXT,
    is_active    BOOLEAN NOT NULL DEFAULT true,
    prescribed_at DATE NOT NULL DEFAULT CURRENT_DATE,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_prescriptions_patient ON prescriptions (patient_id);

CREATE TABLE IF NOT EXISTS conservative_treatments (
    id                 UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    treatment_id       UUID NOT NULL REFERENCES treatments (id) ON DELETE CASCADE,
    ward_id            UUID REFERENCES wards (id),
    bed_id             UUID REFERENCES beds (id),
    medication         TEXT,
    investigations     TEXT,
    expected_discharge DATE,
    discharge_summary  TEXT,
    created_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at         TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_conservative_tx_treatment ON conservative_treatments (treatment_id);

CREATE TABLE IF NOT EXISTS surgical_treatments (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    treatment_id        UUID NOT NULL REFERENCES treatments (id) ON DELETE CASCADE,
    procedure           TEXT,
    surgeon_id          UUID REFERENCES users (id),
    assistant_surgeon_id UUID REFERENCES users (id),
    anaesthetist_id     UUID REFERENCES users (id),
    implants            TEXT,
    operation_notes     TEXT,
    icu_transfer        BOOLEAN NOT NULL DEFAULT false,
    post_op_notes       TEXT,
    discharge_summary   TEXT,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_surgical_tx_treatment ON surgical_treatments (treatment_id);

CREATE TABLE IF NOT EXISTS surgeries (
    id                    UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    surgical_treatment_id UUID NOT NULL REFERENCES surgical_treatments (id) ON DELETE CASCADE,
    patient_id            UUID NOT NULL REFERENCES patients (id) ON DELETE CASCADE,
    procedure_name        TEXT,
    performed_at          TIMESTAMPTZ,
    duration_minutes      INT,
    outcome               TEXT,
    notes                 TEXT,
    created_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at            TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_surgeries_surgical_tx  ON surgeries (surgical_treatment_id);

CREATE INDEX IF NOT EXISTS idx_surgeries_patient       ON surgeries (patient_id);

CREATE TABLE IF NOT EXISTS ot_schedules (
    id                   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    operating_theatre_id UUID NOT NULL REFERENCES operating_theatres (id),
    surgery_id           UUID REFERENCES surgeries (id),
    patient_id           UUID NOT NULL REFERENCES patients (id),
    procedure            TEXT,
    primary_surgeon_id   UUID REFERENCES users (id),
    assistant_surgeon_id UUID REFERENCES users (id),
    anaesthetist_id      UUID REFERENCES users (id),
    anaesthesia_type     TEXT,
    scheduled_start      TIMESTAMPTZ NOT NULL,
    scheduled_end        TIMESTAMPTZ NOT NULL,
    actual_start         TIMESTAMPTZ,
    actual_end           TIMESTAMPTZ,
    status               TEXT NOT NULL DEFAULT 'SCHEDULED'
                           CHECK (status IN ('SCHEDULED','CONFIRMED','IN_PROGRESS','COMPLETED','CANCELLED')),
    notes                TEXT,
    created_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT no_ot_double_booking
        EXCLUDE USING gist (
            operating_theatre_id WITH =,
            tstzrange(scheduled_start, scheduled_end) WITH &&
        )
);

CREATE INDEX IF NOT EXISTS idx_ot_schedules_theatre ON ot_schedules (operating_theatre_id);

CREATE INDEX IF NOT EXISTS idx_ot_schedules_patient ON ot_schedules (patient_id);

CREATE INDEX IF NOT EXISTS idx_ot_schedules_status  ON ot_schedules (status);

CREATE TABLE IF NOT EXISTS followups (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id    UUID NOT NULL REFERENCES patients (id) ON DELETE CASCADE,
    hospital_id   UUID REFERENCES hospitals (id),
    doctor_id     UUID REFERENCES users (id),
    treatment_id  UUID REFERENCES treatments (id),
    followup_date DATE NOT NULL,
    instructions  TEXT,
    outcome       TEXT,
    next_visit    DATE,
    status        TEXT NOT NULL DEFAULT 'SCHEDULED'
                    CHECK (status IN ('SCHEDULED','COMPLETED','MISSED','CANCELLED')),
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_followups_patient ON followups (patient_id);

CREATE INDEX IF NOT EXISTS idx_followups_date    ON followups (followup_date);

CREATE TABLE IF NOT EXISTS document_categories (
    code       TEXT PRIMARY KEY,
    label      TEXT NOT NULL,
    description TEXT,
    sort_order INT NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS documents (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id    UUID NOT NULL REFERENCES patients (id) ON DELETE CASCADE,
    category_id   TEXT REFERENCES document_categories (code),
    title         TEXT NOT NULL,
    description   TEXT,
    storage_path  TEXT NOT NULL,
    checksum      TEXT,
    size_bytes    BIGINT NOT NULL DEFAULT 0,
    mime_type     TEXT,
    is_verified   BOOLEAN NOT NULL DEFAULT false,
    verified_by   UUID REFERENCES users (id),
    verified_at   TIMESTAMPTZ,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    created_by    UUID REFERENCES users (id),
    updated_by    UUID REFERENCES users (id),
    deleted_at    TIMESTAMPTZ,
    deleted_by    UUID REFERENCES users (id),
    is_deleted    BOOLEAN NOT NULL DEFAULT false
);

CREATE INDEX IF NOT EXISTS idx_documents_patient   ON documents (patient_id);

CREATE INDEX IF NOT EXISTS idx_documents_category  ON documents (category_id);

CREATE TABLE IF NOT EXISTS document_versions (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    document_id  UUID NOT NULL REFERENCES documents (id) ON DELETE CASCADE,
    version_num  INT NOT NULL,
    storage_path TEXT NOT NULL,
    checksum     TEXT,
    size_bytes   BIGINT NOT NULL DEFAULT 0,
    uploaded_by  UUID REFERENCES users (id),
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uq_document_version UNIQUE (document_id, version_num)
);

CREATE INDEX IF NOT EXISTS idx_document_versions_document ON document_versions (document_id);

CREATE TABLE IF NOT EXISTS attachments (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    document_id  UUID NOT NULL REFERENCES documents (id) ON DELETE CASCADE,
    file_name    TEXT NOT NULL,
    storage_path TEXT NOT NULL,
    size_bytes   BIGINT NOT NULL DEFAULT 0,
    mime_type    TEXT,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
    created_by   UUID REFERENCES users (id)
);

CREATE INDEX IF NOT EXISTS idx_attachments_document ON attachments (document_id);

CREATE TABLE IF NOT EXISTS workflow_states (
    code       TEXT PRIMARY KEY,
    label      TEXT NOT NULL,
    sort_order INT NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS workflow_transitions (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    from_state          TEXT NOT NULL REFERENCES workflow_states (code),
    to_state            TEXT NOT NULL REFERENCES workflow_states (code),
    required_permission TEXT NOT NULL REFERENCES permissions (code),
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uq_workflow_transition UNIQUE (from_state, to_state)
);

CREATE INDEX IF NOT EXISTS idx_workflow_transitions_from ON workflow_transitions (from_state);

CREATE TABLE IF NOT EXISTS approvals (
    id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id     UUID NOT NULL REFERENCES patients (id) ON DELETE CASCADE,
    current_state  TEXT NOT NULL REFERENCES workflow_states (code) DEFAULT 'DRAFT',
    priority       TEXT NOT NULL DEFAULT 'NORMAL'
                     CHECK (priority IN ('LOW','NORMAL','HIGH','URGENT')),
    submitted_by   UUID REFERENCES users (id),
    reviewed_by    UUID REFERENCES users (id),
    review_notes   TEXT,
    decided_at     TIMESTAMPTZ,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    created_by     UUID REFERENCES users (id),
    updated_by     UUID REFERENCES users (id)
);

CREATE INDEX IF NOT EXISTS idx_approvals_patient ON approvals (patient_id);

CREATE INDEX IF NOT EXISTS idx_approvals_state   ON approvals (current_state);

CREATE TABLE IF NOT EXISTS approval_history (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    approval_id  UUID NOT NULL REFERENCES approvals (id) ON DELETE CASCADE,
    from_state   TEXT REFERENCES workflow_states (code),
    to_state     TEXT NOT NULL REFERENCES workflow_states (code),
    actor_id     UUID REFERENCES users (id),
    reason       TEXT,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_approval_history_approval ON approval_history (approval_id);

CREATE TABLE IF NOT EXISTS audit_logs (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id      UUID REFERENCES users (id),
    action       TEXT NOT NULL,
    entity_type  TEXT NOT NULL,
    entity_id    UUID,
    details      JSONB,
    ip_address   TEXT,
    user_agent   TEXT,
    performed_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_audit_logs_user       ON audit_logs (user_id);

CREATE INDEX IF NOT EXISTS idx_audit_logs_entity     ON audit_logs (entity_type, entity_id);

CREATE INDEX IF NOT EXISTS idx_audit_logs_performed  ON audit_logs (performed_at);

CREATE INDEX IF NOT EXISTS idx_audit_logs_action     ON audit_logs (action);

CREATE TABLE IF NOT EXISTS activity_timeline (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id   UUID REFERENCES patients (id) ON DELETE CASCADE,
    user_id      UUID REFERENCES users (id),
    activity_type TEXT NOT NULL,
    description  TEXT NOT NULL,
    metadata     JSONB,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_activity_timeline_patient  ON activity_timeline (patient_id);

CREATE INDEX IF NOT EXISTS idx_activity_timeline_user     ON activity_timeline (user_id);

CREATE INDEX IF NOT EXISTS idx_activity_timeline_created  ON activity_timeline (created_at);

CREATE TABLE IF NOT EXISTS system_events (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    event_type   TEXT NOT NULL,
    severity     TEXT NOT NULL DEFAULT 'INFO'
                   CHECK (severity IN ('DEBUG','INFO','WARNING','ERROR','CRITICAL')),
    source       TEXT,
    message      TEXT NOT NULL,
    details      JSONB,
    acknowledged BOOLEAN NOT NULL DEFAULT false,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_system_events_type ON system_events (event_type);

CREATE INDEX IF NOT EXISTS idx_system_events_severity ON system_events (severity);

CREATE TABLE IF NOT EXISTS notification_templates (
    code       TEXT PRIMARY KEY,
    title      TEXT NOT NULL,
    body       TEXT NOT NULL,
    channels   TEXT[] NOT NULL DEFAULT '{PUSH,IN_APP}',
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS notifications (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    recipient_id UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    template_code TEXT REFERENCES notification_templates (code),
    title        TEXT NOT NULL,
    body         TEXT NOT NULL,
    channel      TEXT NOT NULL DEFAULT 'IN_APP'
                   CHECK (channel IN ('IN_APP','PUSH','EMAIL','SMS')),
    reference_type TEXT,
    reference_id   UUID,
    is_read      BOOLEAN NOT NULL DEFAULT false,
    read_at      TIMESTAMPTZ,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_notifications_recipient ON notifications (recipient_id);

CREATE INDEX IF NOT EXISTS idx_notifications_read      ON notifications (recipient_id, is_read);

CREATE INDEX IF NOT EXISTS idx_notifications_created   ON notifications (created_at);

CREATE TABLE IF NOT EXISTS emails (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    recipient   TEXT NOT NULL,
    subject     TEXT NOT NULL,
    body        TEXT NOT NULL,
    status      TEXT NOT NULL DEFAULT 'PENDING'
                  CHECK (status IN ('PENDING','SENT','DELIVERED','BOUNCED','FAILED')),
    sent_at     TIMESTAMPTZ,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_emails_status ON emails (status);

CREATE TABLE IF NOT EXISTS push_notifications (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id       UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    device_token  TEXT NOT NULL,
    title         TEXT NOT NULL,
    body          TEXT NOT NULL,
    status        TEXT NOT NULL DEFAULT 'PENDING'
                    CHECK (status IN ('PENDING','SENT','DELIVERED','FAILED')),
    sent_at       TIMESTAMPTZ,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_push_notifications_user ON push_notifications (user_id);
