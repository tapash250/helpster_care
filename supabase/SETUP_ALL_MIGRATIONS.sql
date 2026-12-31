-- ============================================================================
-- HELPSTER CARE v2.0.0 — Complete Idempotent Supabase Database Setup
-- Safe to run once or re-run; cleans up accidental public.example table.
-- ============================================================================
DROP TABLE IF EXISTS public.example;


-- >>> MIGRATION: 00000000000000_init.sql >>>
-- Migration: initial extensions and shared conventions.
-- One logical change per migration; never edit an applied migration (AGENTS.md §42).
-- Keywords UPPERCASE, identifiers snake_case, 4-space indent (§192).

-- Required extensions ------------------------------------------------------
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE EXTENSION IF NOT EXISTS "btree_gist";

-- Shared trigger: keep updated_at fresh on every UPDATE (§191).
CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- NOTE: Concrete tables (users, roles, patients, hospitals, treatments, …)
-- are introduced in subsequent chronological migrations. Every business table
-- MUST include: id UUID PK, created_at, updated_at, created_by, updated_by,
-- have RLS enabled, and expose SELECT/INSERT/UPDATE/DELETE policies (§40, §75).



-- >>> MIGRATION: 20260702000001_identity.sql >>>
-- Migration: identity
-- Purpose:   Identity & authorization tables (AGENTS.md §65–§86, §184, Appendix B)
-- Reversible: yes

-- === UP =====================================================================

-- Users synchronized from Supabase Auth.
CREATE TABLE IF NOT EXISTS users (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email         TEXT UNIQUE,
    phone         TEXT,
    full_name     TEXT NOT NULL,
    avatar_url    TEXT,
    is_active     BOOLEAN NOT NULL DEFAULT true,
    last_login    TIMESTAMPTZ,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    created_by    UUID REFERENCES users (id),
    updated_by    UUID REFERENCES users (id)
);

CREATE INDEX IF NOT EXISTS idx_users_email ON users (email);
CREATE INDEX IF NOT EXISTS idx_users_active ON users (is_active);

-- Role catalogue
CREATE TABLE IF NOT EXISTS roles (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code        TEXT NOT NULL UNIQUE,
    label       TEXT NOT NULL,
    description TEXT,
    is_active   BOOLEAN NOT NULL DEFAULT true,
    sort_order  INT NOT NULL DEFAULT 0,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_roles_code ON roles (code);

-- Permission catalogue
CREATE TABLE IF NOT EXISTS permissions (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code        TEXT NOT NULL UNIQUE,
    label       TEXT NOT NULL,
    module      TEXT NOT NULL,
    description TEXT,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_permissions_code   ON permissions (code);
CREATE INDEX IF NOT EXISTS idx_permissions_module ON permissions (module);

-- Role ↔ Permission (many-to-many)
CREATE TABLE IF NOT EXISTS role_permissions (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    role_id       UUID NOT NULL REFERENCES roles (id) ON DELETE CASCADE,
    permission_id UUID NOT NULL REFERENCES permissions (id) ON DELETE CASCADE,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uq_role_permission UNIQUE (role_id, permission_id)
);

CREATE INDEX IF NOT EXISTS idx_role_permissions_role       ON role_permissions (role_id);
CREATE INDEX IF NOT EXISTS idx_role_permissions_permission ON role_permissions (permission_id);

-- User ↔ Role (many-to-many)
CREATE TABLE IF NOT EXISTS user_roles (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id    UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    role_id    UUID NOT NULL REFERENCES roles (id) ON DELETE CASCADE,
    granted_by UUID REFERENCES users (id),
    granted_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    revoked_at TIMESTAMPTZ,
    is_active  BOOLEAN NOT NULL DEFAULT true,
    CONSTRAINT uq_user_role UNIQUE (user_id, role_id)
);

CREATE INDEX IF NOT EXISTS idx_user_roles_user ON user_roles (user_id);
CREATE INDEX IF NOT EXISTS idx_user_roles_role ON user_roles (role_id);

-- Auth sessions
CREATE TABLE IF NOT EXISTS sessions (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id       UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    token         TEXT NOT NULL UNIQUE,
    device_info   TEXT,
    ip_address    TEXT,
    is_active     BOOLEAN NOT NULL DEFAULT true,
    expires_at    TIMESTAMPTZ NOT NULL,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    last_accessed TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_sessions_user  ON sessions (user_id);
CREATE INDEX IF NOT EXISTS idx_sessions_token ON sessions (token);

-- === DOWN ===================================================================
-- DROP TABLE IF EXISTS sessions CASCADE;
-- DROP TABLE IF EXISTS user_roles CASCADE;
-- DROP TABLE IF EXISTS role_permissions CASCADE;
-- DROP TABLE IF EXISTS permissions CASCADE;
-- DROP TABLE IF EXISTS roles CASCADE;
-- DROP TABLE IF EXISTS users CASCADE;



-- >>> MIGRATION: 20260702000002_organizations.sql >>>
-- Migration: organizations
-- Purpose:   Hospital, department, ward, bed, OT, and assignment tables (AGENTS.md §70, §94–§96)
-- Reversible: yes

-- === UP =====================================================================

-- Hospital type lookup
CREATE TABLE IF NOT EXISTS hospital_type (
    code  TEXT PRIMARY KEY,
    label TEXT NOT NULL
);

-- Hospitals
CREATE TABLE IF NOT EXISTS hospitals (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name          TEXT NOT NULL,
    hospital_type TEXT REFERENCES hospital_type (code),
    address       TEXT,
    phone         TEXT,
    email         TEXT,
    website       TEXT,
    registration_no TEXT,
    is_active     BOOLEAN NOT NULL DEFAULT true,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    created_by    UUID REFERENCES users (id),
    updated_by    UUID REFERENCES users (id)
);

CREATE INDEX IF NOT EXISTS idx_hospitals_name ON hospitals (name);

-- Departments
CREATE TABLE IF NOT EXISTS departments (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    hospital_id UUID NOT NULL REFERENCES hospitals (id) ON DELETE CASCADE,
    name        TEXT NOT NULL,
    description TEXT,
    is_active   BOOLEAN NOT NULL DEFAULT true,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_departments_hospital ON departments (hospital_id);
CREATE UNIQUE INDEX IF NOT EXISTS idx_departments_hospital_name ON departments (hospital_id, name);

-- Wards
CREATE TABLE IF NOT EXISTS wards (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    hospital_id UUID NOT NULL REFERENCES hospitals (id) ON DELETE CASCADE,
    name        TEXT NOT NULL,
    description TEXT,
    capacity    INT NOT NULL DEFAULT 0,
    is_active   BOOLEAN NOT NULL DEFAULT true,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_wards_hospital ON wards (hospital_id);
CREATE UNIQUE INDEX IF NOT EXISTS idx_wards_hospital_name ON wards (hospital_id, name);

-- Beds
CREATE TABLE IF NOT EXISTS beds (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    ward_id       UUID NOT NULL REFERENCES wards (id) ON DELETE CASCADE,
    department_id UUID REFERENCES departments (id),
    bed_number    TEXT NOT NULL,
    patient_id    UUID, -- soft reference; FK is added in patients migration
    status        TEXT NOT NULL DEFAULT 'AVAILABLE'
                    CHECK (status IN ('AVAILABLE','OCCUPIED','RESERVED','CLEANING','MAINTENANCE')),
    last_updated  TIMESTAMPTZ NOT NULL DEFAULT now(),
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uq_beds_ward_number UNIQUE (ward_id, bed_number)
);

CREATE INDEX IF NOT EXISTS idx_beds_ward    ON beds (ward_id);
CREATE INDEX IF NOT EXISTS idx_beds_status  ON beds (status);

-- Operating theatres
CREATE TABLE IF NOT EXISTS operating_theatres (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    hospital_id UUID NOT NULL REFERENCES hospitals (id) ON DELETE CASCADE,
    ot_room     TEXT NOT NULL,
    floor       TEXT,
    is_active   BOOLEAN NOT NULL DEFAULT true,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uq_ot_hospital_room UNIQUE (hospital_id, ot_room)
);

CREATE INDEX IF NOT EXISTS idx_ot_hospital ON operating_theatres (hospital_id);

-- Hospital assignments (ReBAC)
CREATE TABLE IF NOT EXISTS hospital_assignments (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id     UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    hospital_id UUID NOT NULL REFERENCES hospitals (id) ON DELETE CASCADE,
    is_active   BOOLEAN NOT NULL DEFAULT true,
    assigned_by UUID REFERENCES users (id),
    assigned_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uq_hospital_assignment UNIQUE (user_id, hospital_id)
);

CREATE INDEX IF NOT EXISTS idx_hospital_assignments_user     ON hospital_assignments (user_id);
CREATE INDEX IF NOT EXISTS idx_hospital_assignments_hospital ON hospital_assignments (hospital_id);

-- === DOWN ===================================================================
-- DROP TABLE IF EXISTS hospital_assignments CASCADE;
-- DROP TABLE IF EXISTS operating_theatres CASCADE;
-- DROP TABLE IF EXISTS beds CASCADE;
-- DROP TABLE IF EXISTS wards CASCADE;
-- DROP TABLE IF EXISTS departments CASCADE;
-- DROP TABLE IF EXISTS hospitals CASCADE;
-- DROP TABLE IF EXISTS hospital_type CASCADE;



-- >>> MIGRATION: 20260702000003_patients.sql >>>
-- Migration: patients
-- Purpose:   Patient management tables (AGENTS.md §90–§93, §184, Appendix B)
-- Reversible: yes

-- === UP =====================================================================

-- Patient status lookup
CREATE TABLE IF NOT EXISTS patient_status (
    code       TEXT PRIMARY KEY,
    label      TEXT NOT NULL,
    sort_order INT NOT NULL DEFAULT 0
);

-- Canonical patient record
CREATE TABLE IF NOT EXISTS patients (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id    TEXT NOT NULL UNIQUE,          -- human-readable: PAT-2026-000001
    national_id   TEXT,
    full_name     TEXT NOT NULL,
    date_of_birth DATE,
    gender        TEXT CHECK (gender IN ('MALE', 'FEMALE', 'OTHER')),
    blood_group   TEXT,
    religion      TEXT,
    occupation    TEXT,
    photo_path    TEXT,                          -- Supabase Storage path
    status        TEXT NOT NULL DEFAULT 'DRAFT' REFERENCES patient_status (code),
    hospital_id   UUID REFERENCES hospitals (id),
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    created_by    UUID REFERENCES users (id),
    updated_by    UUID REFERENCES users (id),
    deleted_at    TIMESTAMPTZ,
    deleted_by    UUID REFERENCES users (id),
    is_deleted    BOOLEAN NOT NULL DEFAULT false
);

CREATE INDEX IF NOT EXISTS idx_patients_patient_id  ON patients (patient_id);
CREATE INDEX IF NOT EXISTS idx_patients_hospital_id ON patients (hospital_id);
CREATE INDEX IF NOT EXISTS idx_patients_status      ON patients (status);
CREATE INDEX IF NOT EXISTS idx_patients_created_at  ON patients (created_at);
CREATE INDEX IF NOT EXISTS idx_patients_full_name   ON patients (full_name);

-- Add FK from beds to patients (deferred)
ALTER TABLE beds DROP CONSTRAINT IF EXISTS fk_beds_patient;
ALTER TABLE beds ADD CONSTRAINT fk_beds_patient
    FOREIGN KEY (patient_id) REFERENCES patients (id) ON DELETE SET NULL;

-- Patient contacts
CREATE TABLE IF NOT EXISTS patient_contacts (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id   UUID NOT NULL REFERENCES patients (id) ON DELETE CASCADE,
    phone        TEXT,
    email        TEXT,
    is_emergency BOOLEAN NOT NULL DEFAULT false,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_patient_contacts_patient ON patient_contacts (patient_id);

-- Patient addresses
CREATE TABLE IF NOT EXISTS patient_addresses (
    id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id     UUID NOT NULL REFERENCES patients (id) ON DELETE CASCADE,
    address_type   TEXT NOT NULL DEFAULT 'PRESENT'
                     CHECK (address_type IN ('PRESENT','PERMANENT','WORK')),
    division       TEXT,
    district       TEXT,
    upazila        TEXT,
    union_or_city  TEXT,
    village_or_ward TEXT,
    street         TEXT,
    post_code      TEXT,
    country        TEXT NOT NULL DEFAULT 'Bangladesh',
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_patient_addresses_patient ON patient_addresses (patient_id);

-- Patient guardians
CREATE TABLE IF NOT EXISTS patient_guardians (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id   UUID NOT NULL REFERENCES patients (id) ON DELETE CASCADE,
    full_name    TEXT NOT NULL,
    relationship TEXT,
    phone        TEXT,
    email        TEXT,
    address      TEXT,
    is_minor     BOOLEAN NOT NULL DEFAULT false,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_patient_guardians_patient ON patient_guardians (patient_id);

-- Patient assignments (ReBAC)
CREATE TABLE IF NOT EXISTS patient_assignments (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id      UUID NOT NULL REFERENCES patients (id) ON DELETE CASCADE,
    user_id         UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    assignment_type TEXT NOT NULL
                      CHECK (assignment_type IN ('DOCTOR','VOLUNTEER','CASE_MANAGER','COORDINATOR')),
    is_active       BOOLEAN NOT NULL DEFAULT true,
    assigned_by     UUID REFERENCES users (id),
    assigned_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    unassigned_at   TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uq_patient_assignment UNIQUE (patient_id, user_id, assignment_type)
);

CREATE INDEX IF NOT EXISTS idx_patient_assignments_patient ON patient_assignments (patient_id);
CREATE INDEX IF NOT EXISTS idx_patient_assignments_user    ON patient_assignments (user_id);

-- Patient status history (immutable)
CREATE TABLE IF NOT EXISTS patient_status_history (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id  UUID NOT NULL REFERENCES patients (id) ON DELETE CASCADE,
    from_status TEXT,
    to_status   TEXT NOT NULL,
    changed_by  UUID REFERENCES users (id),
    reason      TEXT,
    changed_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_patient_status_history_patient ON patient_status_history (patient_id);

-- Patient notes
CREATE TABLE IF NOT EXISTS patient_notes (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id UUID NOT NULL REFERENCES patients (id) ON DELETE CASCADE,
    note       TEXT NOT NULL,
    note_type  TEXT DEFAULT 'GENERAL',
    author_id  UUID REFERENCES users (id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_patient_notes_patient ON patient_notes (patient_id);

-- === DOWN ===================================================================
-- DROP TABLE IF EXISTS patient_notes CASCADE;
-- DROP TABLE IF EXISTS patient_status_history CASCADE;
-- DROP TABLE IF EXISTS patient_assignments CASCADE;
-- DROP TABLE IF EXISTS patient_guardians CASCADE;
-- DROP TABLE IF EXISTS patient_addresses CASCADE;
-- DROP TABLE IF EXISTS patient_contacts CASCADE;
-- DROP TABLE IF EXISTS patients CASCADE;
-- DROP TABLE IF EXISTS patient_status CASCADE;
-- ALTER TABLE beds DROP CONSTRAINT IF EXISTS fk_beds_patient;



-- >>> MIGRATION: 20260702000004_clinical.sql >>>
-- Migration: clinical
-- Purpose:   Treatments, conservative/surgical, OT schedules, follow-ups (AGENTS.md §97–§103)
-- Reversible: yes

-- === UP =====================================================================

-- Treatment type lookup
CREATE TABLE IF NOT EXISTS treatment_type (
    code  TEXT PRIMARY KEY,   -- CONSERVATIVE | SURGICAL
    label TEXT NOT NULL
);

-- Abstract parent treatment
CREATE TABLE IF NOT EXISTS treatments (
    id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id       UUID NOT NULL REFERENCES patients (id) ON DELETE CASCADE,
    hospital_id      UUID REFERENCES hospitals (id),
    treatment_type   TEXT NOT NULL REFERENCES treatment_type (code),
    diagnosis        TEXT,
    consultant_id    UUID REFERENCES users (id),
    admission_date   DATE,
    expected_outcome TEXT,
    status           TEXT NOT NULL DEFAULT 'ACTIVE'
                       CHECK (status IN ('ACTIVE','COMPLETED','DISCHARGED','CANCELLED')),
    created_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    created_by       UUID REFERENCES users (id),
    updated_by       UUID REFERENCES users (id)
);

CREATE INDEX IF NOT EXISTS idx_treatments_patient ON treatments (patient_id);
CREATE INDEX IF NOT EXISTS idx_treatments_status  ON treatments (status);

-- Diagnoses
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

-- Prescriptions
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

-- Conservative treatment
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

-- Surgical treatment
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

-- Surgeries (individual procedures within a surgical treatment)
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

-- OT scheduling (double-booking guard via exclusion constraint)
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
    -- Prevent double-booking in the same theatre at the same time
    CONSTRAINT no_ot_double_booking
        EXCLUDE USING gist (
            operating_theatre_id WITH =,
            tstzrange(scheduled_start, scheduled_end) WITH &&
        )
);

CREATE INDEX IF NOT EXISTS idx_ot_schedules_theatre ON ot_schedules (operating_theatre_id);
CREATE INDEX IF NOT EXISTS idx_ot_schedules_patient ON ot_schedules (patient_id);
CREATE INDEX IF NOT EXISTS idx_ot_schedules_status  ON ot_schedules (status);

-- Follow-ups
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

-- === DOWN ===================================================================
-- DROP TABLE IF EXISTS followups CASCADE;
-- DROP TABLE IF EXISTS ot_schedules CASCADE;
-- DROP TABLE IF EXISTS surgeries CASCADE;
-- DROP TABLE IF EXISTS surgical_treatments CASCADE;
-- DROP TABLE IF EXISTS conservative_treatments CASCADE;
-- DROP TABLE IF EXISTS prescriptions CASCADE;
-- DROP TABLE IF EXISTS diagnoses CASCADE;
-- DROP TABLE IF EXISTS treatments CASCADE;
-- DROP TABLE IF EXISTS treatment_type CASCADE;



-- >>> MIGRATION: 20260702000005_documents_and_workflow.sql >>>
-- Migration: documents_and_workflow
-- Purpose:   Document management, workflow states, approvals (AGENTS.md §49–§51, §84, §101–§105)
-- Reversible: yes

-- === UP =====================================================================

-- Document category lookup
CREATE TABLE IF NOT EXISTS document_categories (
    code       TEXT PRIMARY KEY,
    label      TEXT NOT NULL,
    description TEXT,
    sort_order INT NOT NULL DEFAULT 0
);

-- Document metadata (binaries in Supabase Storage)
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

-- Document versions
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

-- Attachments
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

-- Workflow states (catalogue)
CREATE TABLE IF NOT EXISTS workflow_states (
    code       TEXT PRIMARY KEY,
    label      TEXT NOT NULL,
    sort_order INT NOT NULL DEFAULT 0
);

-- Workflow transitions (explicit; Flutter never decides validity)
CREATE TABLE IF NOT EXISTS workflow_transitions (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    from_state          TEXT NOT NULL REFERENCES workflow_states (code),
    to_state            TEXT NOT NULL REFERENCES workflow_states (code),
    required_permission TEXT NOT NULL REFERENCES permissions (code),
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uq_workflow_transition UNIQUE (from_state, to_state)
);

CREATE INDEX IF NOT EXISTS idx_workflow_transitions_from ON workflow_transitions (from_state);

-- Approval records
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

-- Approval history (immutable transition log)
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

-- === DOWN ===================================================================
-- DROP TABLE IF EXISTS approval_history CASCADE;
-- DROP TABLE IF EXISTS approvals CASCADE;
-- DROP TABLE IF EXISTS workflow_transitions CASCADE;
-- DROP TABLE IF EXISTS workflow_states CASCADE;
-- DROP TABLE IF EXISTS attachments CASCADE;
-- DROP TABLE IF EXISTS document_versions CASCADE;
-- DROP TABLE IF EXISTS documents CASCADE;
-- DROP TABLE IF EXISTS document_categories CASCADE;



-- >>> MIGRATION: 20260702000006_audit_notifications_analytics.sql >>>
-- Migration: audit_notifications_analytics
-- Purpose:   Audit logs, activity timeline, notifications, analytics (AGENTS.md §58–§61, §92, §107–§110)
-- Reversible: yes

-- === UP =====================================================================

-- Audit logs (immutable compliance record)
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

-- Activity timeline (operational history, user-facing)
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

-- System events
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

-- Notification templates
CREATE TABLE IF NOT EXISTS notification_templates (
    code       TEXT PRIMARY KEY,
    title      TEXT NOT NULL,
    body       TEXT NOT NULL,
    channels   TEXT[] NOT NULL DEFAULT '{PUSH,IN_APP}',
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Notifications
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

-- Emails log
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

-- Push notifications log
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

-- Dashboard cache (materialized)
CREATE TABLE IF NOT EXISTS dashboard_cache (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id     UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    cache_key   TEXT NOT NULL,
    cache_value JSONB NOT NULL,
    expires_at  TIMESTAMPTZ,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uq_dashboard_cache UNIQUE (user_id, cache_key)
);

CREATE INDEX IF NOT EXISTS idx_dashboard_cache_user ON dashboard_cache (user_id);

-- Analytics daily snapshots
CREATE TABLE IF NOT EXISTS analytics_daily (
    id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    hospital_id      UUID REFERENCES hospitals (id),
    snapshot_date    DATE NOT NULL,
    total_patients   INT NOT NULL DEFAULT 0,
    new_patients     INT NOT NULL DEFAULT 0,
    active_treatments INT NOT NULL DEFAULT 0,
    surgeries_today  INT NOT NULL DEFAULT 0,
    pending_approvals INT NOT NULL DEFAULT 0,
    discharges       INT NOT NULL DEFAULT 0,
    followups_today  INT NOT NULL DEFAULT 0,
    metadata         JSONB,
    created_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uq_analytics_daily UNIQUE (hospital_id, snapshot_date)
);

CREATE INDEX IF NOT EXISTS idx_analytics_daily_date ON analytics_daily (snapshot_date);

-- Analytics monthly aggregations
CREATE TABLE IF NOT EXISTS analytics_monthly (
    id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    hospital_id      UUID REFERENCES hospitals (id),
    snapshot_month   DATE NOT NULL,  -- first day of month
    total_patients   INT NOT NULL DEFAULT 0,
    new_patients     INT NOT NULL DEFAULT 0,
    total_surgeries  INT NOT NULL DEFAULT 0,
    avg_treatment_days NUMERIC(6,1),
    metadata         JSONB,
    created_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uq_analytics_monthly UNIQUE (hospital_id, snapshot_month)
);

CREATE INDEX IF NOT EXISTS idx_analytics_monthly_month ON analytics_monthly (snapshot_month);

-- Statistics (arbitrary key-value stats)
CREATE TABLE IF NOT EXISTS statistics (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    stat_key    TEXT NOT NULL UNIQUE,
    stat_value  JSONB NOT NULL,
    label       TEXT,
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- === DOWN ===================================================================
-- DROP TABLE IF EXISTS statistics CASCADE;
-- DROP TABLE IF EXISTS analytics_monthly CASCADE;
-- DROP TABLE IF EXISTS analytics_daily CASCADE;
-- DROP TABLE IF EXISTS dashboard_cache CASCADE;
-- DROP TABLE IF EXISTS push_notifications CASCADE;
-- DROP TABLE IF EXISTS emails CASCADE;
-- DROP TABLE IF EXISTS notifications CASCADE;
-- DROP TABLE IF EXISTS notification_templates CASCADE;
-- DROP TABLE IF EXISTS system_events CASCADE;
-- DROP TABLE IF EXISTS activity_timeline CASCADE;
-- DROP TABLE IF EXISTS audit_logs CASCADE;



-- >>> MIGRATION: 20260702000007_rls_policies.sql >>>
-- Migration: rls_policies
-- Purpose:   Row-Level Security policies for all business tables (AGENTS.md §63–§86)
--            Policies are mandatory — never disabled, even for admins.
-- Reversible: yes

-- === UP =====================================================================

-- ============================================================================
-- HELPER FUNCTIONS
-- ============================================================================

-- Current authenticated user id.
CREATE OR REPLACE FUNCTION current_user_id() RETURNS UUID
LANGUAGE sql STABLE AS $$
    SELECT auth.uid();
$$;

-- Does the current user hold a permission via any active role?
CREATE OR REPLACE FUNCTION has_permission(p_permission TEXT) RETURNS BOOLEAN
LANGUAGE sql STABLE AS $$
    SELECT EXISTS (
        SELECT 1
        FROM user_roles ur
        JOIN role_permissions rp ON rp.role_id = ur.role_id
        JOIN permissions p       ON p.id = rp.permission_id
        WHERE ur.user_id = auth.uid()
          AND ur.is_active
          AND p.code = p_permission
    );
$$;

-- Is the current user a Super Admin?
CREATE OR REPLACE FUNCTION is_super_admin() RETURNS BOOLEAN
LANGUAGE sql STABLE AS $$
    SELECT EXISTS (
        SELECT 1
        FROM user_roles ur
        JOIN roles r ON r.id = ur.role_id
        WHERE ur.user_id = auth.uid()
          AND ur.is_active
          AND r.code = 'SUPER_ADMIN'
    );
$$;

-- Is the current user an Admin (or Super Admin)?
CREATE OR REPLACE FUNCTION is_admin() RETURNS BOOLEAN
LANGUAGE sql STABLE AS $$
    SELECT EXISTS (
        SELECT 1
        FROM user_roles ur
        JOIN roles r ON r.id = ur.role_id
        WHERE ur.user_id = auth.uid()
          AND ur.is_active
          AND r.code IN ('ADMIN', 'SUPER_ADMIN')
    );
$$;

-- Can the current user access this hospital?
CREATE OR REPLACE FUNCTION can_access_hospital(p_hospital_id UUID) RETURNS BOOLEAN
LANGUAGE sql STABLE AS $$
    SELECT
        is_super_admin()
        OR EXISTS (
            SELECT 1
            FROM hospital_assignments ha
            WHERE ha.user_id = auth.uid()
              AND ha.hospital_id = p_hospital_id
              AND ha.is_active
        );
$$;

-- Can the current user access this patient?
CREATE OR REPLACE FUNCTION can_access_patient(p_patient_id UUID) RETURNS BOOLEAN
LANGUAGE sql STABLE AS $$
    SELECT
        is_super_admin()
        OR EXISTS (
            SELECT 1
            FROM patient_assignments pa
            WHERE pa.patient_id = p_patient_id
              AND pa.user_id = auth.uid()
              AND pa.is_active
        )
        OR EXISTS (
            SELECT 1
            FROM patients p
            JOIN hospital_assignments ha
              ON ha.hospital_id = p.hospital_id
            WHERE p.id = p_patient_id
              AND ha.user_id = auth.uid()
              AND ha.is_active
              AND is_admin()
        );
$$;

-- ============================================================================
-- USERS & AUTHORIZATION (identity)
-- ============================================================================

ALTER TABLE users            ENABLE ROW LEVEL SECURITY;
ALTER TABLE roles            ENABLE ROW LEVEL SECURITY;
ALTER TABLE permissions      ENABLE ROW LEVEL SECURITY;
ALTER TABLE role_permissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_roles       ENABLE ROW LEVEL SECURITY;
ALTER TABLE sessions         ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS rls_users_select ON users;
CREATE POLICY rls_users_select ON users
    FOR SELECT USING (id = auth.uid() OR has_permission('user.manage'));
DROP POLICY IF EXISTS rls_users_update ON users;
CREATE POLICY rls_users_update ON users
    FOR UPDATE USING (id = auth.uid() OR has_permission('user.manage'));
DROP POLICY IF EXISTS rls_users_insert ON users;
CREATE POLICY rls_users_insert ON users
    FOR INSERT WITH CHECK (has_permission('user.manage'));
DROP POLICY IF EXISTS rls_users_delete ON users;
CREATE POLICY rls_users_delete ON users
    FOR DELETE USING (is_super_admin());

DROP POLICY IF EXISTS rls_roles_select ON roles;
CREATE POLICY rls_roles_select ON roles
    FOR SELECT USING (auth.role() = 'authenticated');
DROP POLICY IF EXISTS rls_roles_write ON roles;
CREATE POLICY rls_roles_write ON roles
    FOR ALL USING (has_permission('user.manage'))
    WITH CHECK (has_permission('user.manage'));

DROP POLICY IF EXISTS rls_permissions_select ON permissions;
CREATE POLICY rls_permissions_select ON permissions
    FOR SELECT USING (auth.role() = 'authenticated');
DROP POLICY IF EXISTS rls_permissions_write ON permissions;
CREATE POLICY rls_permissions_write ON permissions
    FOR ALL USING (is_super_admin()) WITH CHECK (is_super_admin());

DROP POLICY IF EXISTS rls_role_permissions_select ON role_permissions;
CREATE POLICY rls_role_permissions_select ON role_permissions
    FOR SELECT USING (auth.role() = 'authenticated');
DROP POLICY IF EXISTS rls_role_permissions_write ON role_permissions;
CREATE POLICY rls_role_permissions_write ON role_permissions
    FOR ALL USING (has_permission('user.manage'))
    WITH CHECK (has_permission('user.manage'));

DROP POLICY IF EXISTS rls_user_roles_select ON user_roles;
CREATE POLICY rls_user_roles_select ON user_roles
    FOR SELECT USING (user_id = auth.uid() OR has_permission('user.manage'));
DROP POLICY IF EXISTS rls_user_roles_write ON user_roles;
CREATE POLICY rls_user_roles_write ON user_roles
    FOR ALL USING (has_permission('user.manage'))
    WITH CHECK (has_permission('user.manage'));

DROP POLICY IF EXISTS rls_sessions_select ON sessions;
CREATE POLICY rls_sessions_select ON sessions
    FOR SELECT USING (user_id = auth.uid());
DROP POLICY IF EXISTS rls_sessions_delete ON sessions;
CREATE POLICY rls_sessions_delete ON sessions
    FOR DELETE USING (user_id = auth.uid() OR is_super_admin());

-- ============================================================================
-- ORGANIZATIONS
-- ============================================================================

ALTER TABLE hospitals            ENABLE ROW LEVEL SECURITY;
ALTER TABLE hospital_assignments ENABLE ROW LEVEL SECURITY;
ALTER TABLE departments          ENABLE ROW LEVEL SECURITY;
ALTER TABLE wards                ENABLE ROW LEVEL SECURITY;
ALTER TABLE beds                 ENABLE ROW LEVEL SECURITY;
ALTER TABLE operating_theatres   ENABLE ROW LEVEL SECURITY;

-- hospital_type is public lookup, no RLS needed

DROP POLICY IF EXISTS rls_hospitals_select ON hospitals;
CREATE POLICY rls_hospitals_select ON hospitals
    FOR SELECT USING (has_permission('hospital.view') AND can_access_hospital(id));
DROP POLICY IF EXISTS rls_hospitals_insert ON hospitals;
CREATE POLICY rls_hospitals_insert ON hospitals
    FOR INSERT WITH CHECK (has_permission('hospital.create') AND is_admin());
DROP POLICY IF EXISTS rls_hospitals_update ON hospitals;
CREATE POLICY rls_hospitals_update ON hospitals
    FOR UPDATE USING (has_permission('hospital.update') AND is_admin());
DROP POLICY IF EXISTS rls_hospitals_delete ON hospitals;
CREATE POLICY rls_hospitals_delete ON hospitals
    FOR DELETE USING (is_super_admin());

DROP POLICY IF EXISTS rls_hospital_assignments_select ON hospital_assignments;
CREATE POLICY rls_hospital_assignments_select ON hospital_assignments
    FOR SELECT USING (user_id = auth.uid() OR is_admin());
DROP POLICY IF EXISTS rls_hospital_assignments_write ON hospital_assignments;
CREATE POLICY rls_hospital_assignments_write ON hospital_assignments
    FOR ALL USING (is_admin()) WITH CHECK (is_admin());

DROP POLICY IF EXISTS rls_departments_select ON departments;
CREATE POLICY rls_departments_select ON departments
    FOR SELECT USING (can_access_hospital(hospital_id));
DROP POLICY IF EXISTS rls_departments_write ON departments;
CREATE POLICY rls_departments_write ON departments
    FOR ALL USING (is_admin()) WITH CHECK (is_admin());

DROP POLICY IF EXISTS rls_wards_select ON wards;
CREATE POLICY rls_wards_select ON wards
    FOR SELECT USING (can_access_hospital(hospital_id));
DROP POLICY IF EXISTS rls_wards_write ON wards;
CREATE POLICY rls_wards_write ON wards
    FOR ALL USING (is_admin()) WITH CHECK (is_admin());

DROP POLICY IF EXISTS rls_beds_select ON beds;
CREATE POLICY rls_beds_select ON beds
    FOR SELECT USING (
        EXISTS (SELECT 1 FROM wards w WHERE w.id = beds.ward_id AND can_access_hospital(w.hospital_id))
    );
DROP POLICY IF EXISTS rls_beds_write ON beds;
CREATE POLICY rls_beds_write ON beds
    FOR ALL USING (is_admin()) WITH CHECK (is_admin());

DROP POLICY IF EXISTS rls_ot_select ON operating_theatres;
CREATE POLICY rls_ot_select ON operating_theatres
    FOR SELECT USING (can_access_hospital(hospital_id));
DROP POLICY IF EXISTS rls_ot_write ON operating_theatres;
CREATE POLICY rls_ot_write ON operating_theatres
    FOR ALL USING (is_admin()) WITH CHECK (is_admin());

-- ============================================================================
-- PATIENTS
-- ============================================================================

ALTER TABLE patients             ENABLE ROW LEVEL SECURITY;
ALTER TABLE patient_assignments  ENABLE ROW LEVEL SECURITY;
ALTER TABLE patient_contacts     ENABLE ROW LEVEL SECURITY;
ALTER TABLE patient_addresses    ENABLE ROW LEVEL SECURITY;
ALTER TABLE patient_guardians    ENABLE ROW LEVEL SECURITY;
ALTER TABLE patient_status_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE patient_notes        ENABLE ROW LEVEL SECURITY;
-- patient_status is lookup, readable by all authenticated

DROP POLICY IF EXISTS rls_patients_select ON patients;
CREATE POLICY rls_patients_select ON patients
    FOR SELECT USING (has_permission('patient.read') AND can_access_patient(id));
DROP POLICY IF EXISTS rls_patients_insert ON patients;
CREATE POLICY rls_patients_insert ON patients
    FOR INSERT WITH CHECK (has_permission('patient.create'));
DROP POLICY IF EXISTS rls_patients_update ON patients;
CREATE POLICY rls_patients_update ON patients
    FOR UPDATE USING (has_permission('patient.update') AND can_access_patient(id));
DROP POLICY IF EXISTS rls_patients_delete ON patients;
CREATE POLICY rls_patients_delete ON patients
    FOR DELETE USING (has_permission('patient.delete') AND is_super_admin());

DROP POLICY IF EXISTS rls_patient_assignments_select ON patient_assignments;
CREATE POLICY rls_patient_assignments_select ON patient_assignments
    FOR SELECT USING (can_access_patient(patient_id));
DROP POLICY IF EXISTS rls_patient_assignments_write ON patient_assignments;
CREATE POLICY rls_patient_assignments_write ON patient_assignments
    FOR ALL USING (has_permission('patient.assign'))
    WITH CHECK (has_permission('patient.assign'));

DROP POLICY IF EXISTS rls_patient_contacts_select ON patient_contacts;
CREATE POLICY rls_patient_contacts_select ON patient_contacts
    FOR SELECT USING (can_access_patient(patient_id));
DROP POLICY IF EXISTS rls_patient_contacts_write ON patient_contacts;
CREATE POLICY rls_patient_contacts_write ON patient_contacts
    FOR ALL USING (can_access_patient(patient_id))
    WITH CHECK (can_access_patient(patient_id));

DROP POLICY IF EXISTS rls_patient_addresses_select ON patient_addresses;
CREATE POLICY rls_patient_addresses_select ON patient_addresses
    FOR SELECT USING (can_access_patient(patient_id));
DROP POLICY IF EXISTS rls_patient_addresses_write ON patient_addresses;
CREATE POLICY rls_patient_addresses_write ON patient_addresses
    FOR ALL USING (can_access_patient(patient_id))
    WITH CHECK (can_access_patient(patient_id));

DROP POLICY IF EXISTS rls_patient_guardians_select ON patient_guardians;
CREATE POLICY rls_patient_guardians_select ON patient_guardians
    FOR SELECT USING (can_access_patient(patient_id));
DROP POLICY IF EXISTS rls_patient_guardians_write ON patient_guardians;
CREATE POLICY rls_patient_guardians_write ON patient_guardians
    FOR ALL USING (can_access_patient(patient_id))
    WITH CHECK (can_access_patient(patient_id));

DROP POLICY IF EXISTS rls_patient_status_history_select ON patient_status_history;
CREATE POLICY rls_patient_status_history_select ON patient_status_history
    FOR SELECT USING (can_access_patient(patient_id));
-- Inserts to status history come from Edge Functions
DROP POLICY IF EXISTS rls_patient_status_history_insert ON patient_status_history;
CREATE POLICY rls_patient_status_history_insert ON patient_status_history
    FOR INSERT WITH CHECK (has_permission('patient.update') AND can_access_patient(
        (SELECT patient_id FROM patient_status_history WHERE id = patient_status_history.id)
    ));

DROP POLICY IF EXISTS rls_patient_notes_select ON patient_notes;
CREATE POLICY rls_patient_notes_select ON patient_notes
    FOR SELECT USING (can_access_patient(patient_id));
DROP POLICY IF EXISTS rls_patient_notes_write ON patient_notes;
CREATE POLICY rls_patient_notes_write ON patient_notes
    FOR ALL USING (can_access_patient(patient_id))
    WITH CHECK (can_access_patient(patient_id));

-- ============================================================================
-- CLINICAL
-- ============================================================================

ALTER TABLE treatments              ENABLE ROW LEVEL SECURITY;
ALTER TABLE diagnoses               ENABLE ROW LEVEL SECURITY;
ALTER TABLE prescriptions           ENABLE ROW LEVEL SECURITY;
ALTER TABLE conservative_treatments ENABLE ROW LEVEL SECURITY;
ALTER TABLE surgical_treatments     ENABLE ROW LEVEL SECURITY;
ALTER TABLE surgeries               ENABLE ROW LEVEL SECURITY;
ALTER TABLE ot_schedules            ENABLE ROW LEVEL SECURITY;
ALTER TABLE followups               ENABLE ROW LEVEL SECURITY;

-- Treatment access follows patient access
DROP POLICY IF EXISTS rls_treatments_select ON treatments;
CREATE POLICY rls_treatments_select ON treatments
    FOR SELECT USING (has_permission('patient.read') AND can_access_patient(patient_id));
DROP POLICY IF EXISTS rls_treatments_insert ON treatments;
CREATE POLICY rls_treatments_insert ON treatments
    FOR INSERT WITH CHECK (has_permission('patient.update') AND can_access_patient(patient_id));
DROP POLICY IF EXISTS rls_treatments_update ON treatments;
CREATE POLICY rls_treatments_update ON treatments
    FOR UPDATE USING (has_permission('patient.update') AND can_access_patient(patient_id));
DROP POLICY IF EXISTS rls_treatments_delete ON treatments;
CREATE POLICY rls_treatments_delete ON treatments
    FOR DELETE USING (is_super_admin());

DROP POLICY IF EXISTS rls_diagnoses_select ON diagnoses;
CREATE POLICY rls_diagnoses_select ON diagnoses
    FOR SELECT USING (can_access_patient(patient_id));
DROP POLICY IF EXISTS rls_diagnoses_write ON diagnoses;
CREATE POLICY rls_diagnoses_write ON diagnoses
    FOR ALL USING (has_permission('patient.update') AND can_access_patient(patient_id))
    WITH CHECK (can_access_patient(patient_id));

DROP POLICY IF EXISTS rls_prescriptions_select ON prescriptions;
CREATE POLICY rls_prescriptions_select ON prescriptions
    FOR SELECT USING (can_access_patient(patient_id));
DROP POLICY IF EXISTS rls_prescriptions_write ON prescriptions;
CREATE POLICY rls_prescriptions_write ON prescriptions
    FOR ALL USING (has_permission('patient.update') AND can_access_patient(patient_id))
    WITH CHECK (can_access_patient(patient_id));

DROP POLICY IF EXISTS rls_conservative_tx_select ON conservative_treatments;
CREATE POLICY rls_conservative_tx_select ON conservative_treatments
    FOR SELECT USING (can_access_patient((SELECT patient_id FROM treatments WHERE id = treatment_id)));
DROP POLICY IF EXISTS rls_conservative_tx_write ON conservative_treatments;
CREATE POLICY rls_conservative_tx_write ON conservative_treatments
    FOR ALL USING (has_permission('patient.update') AND can_access_patient(
        (SELECT patient_id FROM treatments WHERE id = treatment_id)))
    WITH CHECK (true);

DROP POLICY IF EXISTS rls_surgical_tx_select ON surgical_treatments;
CREATE POLICY rls_surgical_tx_select ON surgical_treatments
    FOR SELECT USING (can_access_patient((SELECT patient_id FROM treatments WHERE id = treatment_id)));
DROP POLICY IF EXISTS rls_surgical_tx_write ON surgical_treatments;
CREATE POLICY rls_surgical_tx_write ON surgical_treatments
    FOR ALL USING (has_permission('patient.update') AND can_access_patient(
        (SELECT patient_id FROM treatments WHERE id = treatment_id)))
    WITH CHECK (true);

DROP POLICY IF EXISTS rls_surgeries_select ON surgeries;
CREATE POLICY rls_surgeries_select ON surgeries
    FOR SELECT USING (can_access_patient(patient_id));
DROP POLICY IF EXISTS rls_surgeries_write ON surgeries;
CREATE POLICY rls_surgeries_write ON surgeries
    FOR ALL USING (has_permission('patient.update') AND can_access_patient(patient_id))
    WITH CHECK (can_access_patient(patient_id));

DROP POLICY IF EXISTS rls_ot_schedules_select ON ot_schedules;
CREATE POLICY rls_ot_schedules_select ON ot_schedules
    FOR SELECT USING (can_access_patient(patient_id));
DROP POLICY IF EXISTS rls_ot_schedules_insert ON ot_schedules;
CREATE POLICY rls_ot_schedules_insert ON ot_schedules
    FOR INSERT WITH CHECK (has_permission('patient.update') AND can_access_patient(patient_id));
DROP POLICY IF EXISTS rls_ot_schedules_update ON ot_schedules;
CREATE POLICY rls_ot_schedules_update ON ot_schedules
    FOR UPDATE USING (has_permission('patient.update') AND can_access_patient(patient_id));
DROP POLICY IF EXISTS rls_ot_schedules_delete ON ot_schedules;
CREATE POLICY rls_ot_schedules_delete ON ot_schedules
    FOR DELETE USING (is_super_admin());

DROP POLICY IF EXISTS rls_followups_select ON followups;
CREATE POLICY rls_followups_select ON followups
    FOR SELECT USING (can_access_patient(patient_id));
DROP POLICY IF EXISTS rls_followups_write ON followups;
CREATE POLICY rls_followups_write ON followups
    FOR ALL USING (has_permission('patient.update') AND can_access_patient(patient_id))
    WITH CHECK (can_access_patient(patient_id));

-- ============================================================================
-- DOCUMENTS
-- ============================================================================

ALTER TABLE documents          ENABLE ROW LEVEL SECURITY;
ALTER TABLE document_versions  ENABLE ROW LEVEL SECURITY;
ALTER TABLE attachments        ENABLE ROW LEVEL SECURITY;
ALTER TABLE document_categories ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS rls_documents_select ON documents;
CREATE POLICY rls_documents_select ON documents
    FOR SELECT USING (has_permission('patient.read') AND can_access_patient(patient_id) AND NOT is_deleted);
DROP POLICY IF EXISTS rls_documents_insert ON documents;
CREATE POLICY rls_documents_insert ON documents
    FOR INSERT WITH CHECK (has_permission('document.upload') AND can_access_patient(patient_id));
DROP POLICY IF EXISTS rls_documents_update ON documents;
CREATE POLICY rls_documents_update ON documents
    FOR UPDATE USING (has_permission('document.upload') AND can_access_patient(patient_id));
DROP POLICY IF EXISTS rls_documents_delete ON documents;
CREATE POLICY rls_documents_delete ON documents
    FOR DELETE USING (has_permission('document.delete') AND is_super_admin());

DROP POLICY IF EXISTS rls_document_versions_select ON document_versions;
CREATE POLICY rls_document_versions_select ON document_versions
    FOR SELECT USING (
        EXISTS (SELECT 1 FROM documents d WHERE d.id = document_id AND can_access_patient(d.patient_id))
    );
DROP POLICY IF EXISTS rls_document_versions_insert ON document_versions;
CREATE POLICY rls_document_versions_insert ON document_versions
    FOR INSERT WITH CHECK (
        EXISTS (SELECT 1 FROM documents d WHERE d.id = document_id AND has_permission('document.upload') AND can_access_patient(d.patient_id))
    );

DROP POLICY IF EXISTS rls_attachments_select ON attachments;
CREATE POLICY rls_attachments_select ON attachments
    FOR SELECT USING (
        EXISTS (SELECT 1 FROM documents d WHERE d.id = document_id AND can_access_patient(d.patient_id))
    );
DROP POLICY IF EXISTS rls_attachments_insert ON attachments;
CREATE POLICY rls_attachments_insert ON attachments
    FOR INSERT WITH CHECK (
        EXISTS (SELECT 1 FROM documents d WHERE d.id = document_id AND has_permission('document.upload') AND can_access_patient(d.patient_id))
    );

DROP POLICY IF EXISTS rls_document_categories_select ON document_categories;
CREATE POLICY rls_document_categories_select ON document_categories
    FOR SELECT USING (auth.role() = 'authenticated');

-- ============================================================================
-- WORKFLOW / APPROVALS
-- ============================================================================

ALTER TABLE approvals            ENABLE ROW LEVEL SECURITY;
ALTER TABLE approval_history     ENABLE ROW LEVEL SECURITY;
ALTER TABLE workflow_states      ENABLE ROW LEVEL SECURITY;
ALTER TABLE workflow_transitions ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS rls_approvals_select ON approvals;
CREATE POLICY rls_approvals_select ON approvals
    FOR SELECT USING (can_access_patient(patient_id));
DROP POLICY IF EXISTS rls_approvals_insert ON approvals;
CREATE POLICY rls_approvals_insert ON approvals
    FOR INSERT WITH CHECK (has_permission('patient.update') AND can_access_patient(patient_id));
DROP POLICY IF EXISTS rls_approvals_update ON approvals;
CREATE POLICY rls_approvals_update ON approvals
    FOR UPDATE USING (
        (has_permission('patient.approve') OR has_permission('patient.reject'))
        AND can_access_patient(patient_id)
    );
-- No client DELETE on approvals (immutable once created)

DROP POLICY IF EXISTS rls_approval_history_select ON approval_history;
CREATE POLICY rls_approval_history_select ON approval_history
    FOR SELECT USING (
        EXISTS (SELECT 1 FROM approvals a WHERE a.id = approval_id AND can_access_patient(a.patient_id))
    );
DROP POLICY IF EXISTS rls_approval_history_insert ON approval_history;
CREATE POLICY rls_approval_history_insert ON approval_history
    FOR INSERT WITH CHECK (
        EXISTS (SELECT 1 FROM approvals a WHERE a.id = approval_id AND can_access_patient(a.patient_id))
    );

DROP POLICY IF EXISTS rls_workflow_states_select ON workflow_states;
CREATE POLICY rls_workflow_states_select ON workflow_states
    FOR SELECT USING (auth.role() = 'authenticated');
DROP POLICY IF EXISTS rls_workflow_transitions_select ON workflow_transitions;
CREATE POLICY rls_workflow_transitions_select ON workflow_transitions
    FOR SELECT USING (auth.role() = 'authenticated');

-- ============================================================================
-- AUDIT, NOTIFICATIONS, ANALYTICS
-- ============================================================================

ALTER TABLE audit_logs          ENABLE ROW LEVEL SECURITY;
ALTER TABLE activity_timeline   ENABLE ROW LEVEL SECURITY;
ALTER TABLE system_events       ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications       ENABLE ROW LEVEL SECURITY;
ALTER TABLE dashboard_cache     ENABLE ROW LEVEL SECURITY;

-- Audit/logs: insert-only for regular users; read for admins/auditors
DROP POLICY IF EXISTS rls_audit_logs_select ON audit_logs;
CREATE POLICY rls_audit_logs_select ON audit_logs
    FOR SELECT USING (has_permission('audit.view'));
DROP POLICY IF EXISTS rls_audit_logs_insert ON audit_logs;
CREATE POLICY rls_audit_logs_insert ON audit_logs
    FOR INSERT WITH CHECK (auth.role() = 'authenticated');

-- Activity timeline: readable by authorized patient viewers
DROP POLICY IF EXISTS rls_activity_timeline_select ON activity_timeline;
CREATE POLICY rls_activity_timeline_select ON activity_timeline
    FOR SELECT USING (
        patient_id IS NULL OR can_access_patient(patient_id)
    );
DROP POLICY IF EXISTS rls_activity_timeline_insert ON activity_timeline;
CREATE POLICY rls_activity_timeline_insert ON activity_timeline
    FOR INSERT WITH CHECK (auth.role() = 'authenticated');

-- System events: read for admins
DROP POLICY IF EXISTS rls_system_events_select ON system_events;
CREATE POLICY rls_system_events_select ON system_events
    FOR SELECT USING (is_admin());
DROP POLICY IF EXISTS rls_system_events_insert ON system_events;
CREATE POLICY rls_system_events_insert ON system_events
    FOR INSERT WITH CHECK (auth.role() = 'authenticated');

-- Notifications: own notifications only
DROP POLICY IF EXISTS rls_notifications_select ON notifications;
CREATE POLICY rls_notifications_select ON notifications
    FOR SELECT USING (recipient_id = auth.uid());
DROP POLICY IF EXISTS rls_notifications_update ON notifications;
CREATE POLICY rls_notifications_update ON notifications
    FOR UPDATE USING (recipient_id = auth.uid());
DROP POLICY IF EXISTS rls_notifications_insert ON notifications;
CREATE POLICY rls_notifications_insert ON notifications
    FOR INSERT WITH CHECK (has_permission('notification.send'));

-- Dashboard cache: own cache only
DROP POLICY IF EXISTS rls_dashboard_cache_select ON dashboard_cache;
CREATE POLICY rls_dashboard_cache_select ON dashboard_cache
    FOR SELECT USING (user_id = auth.uid());
DROP POLICY IF EXISTS rls_dashboard_cache_write ON dashboard_cache;
CREATE POLICY rls_dashboard_cache_write ON dashboard_cache
    FOR ALL USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());

-- ============================================================================
-- TRIGGERS (updated_at auto-maintenance)
-- ============================================================================

CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DO $$
DECLARE
    tbl TEXT;
BEGIN
    FOR tbl IN
        SELECT unnest(ARRAY[
            'users', 'roles', 'hospitals', 'departments', 'wards', 'beds',
            'operating_theatres', 'hospital_assignments', 'patients',
            'patient_assignments', 'patient_contacts', 'patient_addresses',
            'patient_guardians', 'patient_notes', 'treatments', 'diagnoses',
            'prescriptions', 'conservative_treatments', 'surgical_treatments',
            'surgeries', 'ot_schedules', 'followups', 'documents',
            'document_versions', 'approvals', 'notifications',
            'notification_templates', 'dashboard_cache'
        ])
    LOOP
        EXECUTE format(
            'DROP TRIGGER IF EXISTS trg_%s_set_updated_at ON %I; CREATE TRIGGER trg_%s_set_updated_at BEFORE UPDATE ON %I FOR EACH ROW EXECUTE FUNCTION set_updated_at()',
            tbl, tbl, tbl, tbl
        );
    END LOOP;
END;
$$;

-- === DOWN ===================================================================
-- This migration creates policies — dropping them is done per-table.
-- The reverse is: SELECT drop_policies_for_table(table_name) or manual DROP POLICY.



-- >>> MIGRATION: 20260702000008_seed_data.sql >>>
-- Migration: seed_data
-- Purpose:   Seed data for lookup tables and default roles/permissions (AGENTS.md Appendix H, Appendix B)
-- Reversible: yes

-- === UP =====================================================================

-- Hospital types
INSERT INTO hospital_type (code, label) VALUES
    ('GENERAL', 'General Hospital'),
    ('SPECIALIZED', 'Specialized Hospital'),
    ('CLINIC', 'Clinic'),
    ('MISSION', 'Mission Hospital'),
    ('FIELD', 'Field Hospital / Camp'),
    ('CHARITY', 'Charity Clinic')
ON CONFLICT (code) DO NOTHING;

-- Patient status
INSERT INTO patient_status (code, label, sort_order) VALUES
    ('DRAFT', 'Draft', 1),
    ('PENDING_DOCUMENTS', 'Pending Documents', 2),
    ('SUBMITTED', 'Submitted', 3),
    ('MEDICAL_REVIEW', 'Under Medical Review', 4),
    ('APPROVED', 'Approved', 5),
    ('ADMITTED', 'Admitted', 6),
    ('IN_TREATMENT', 'In Treatment', 7),
    ('DISCHARGED', 'Discharged', 8),
    ('FOLLOWUP', 'Follow-up', 9),
    ('CLOSED', 'Closed', 10),
    ('REJECTED', 'Rejected', 11)
ON CONFLICT (code) DO NOTHING;

-- Treatment type
INSERT INTO treatment_type (code, label) VALUES
    ('CONSERVATIVE', 'Conservative Treatment'),
    ('SURGICAL', 'Surgical Treatment')
ON CONFLICT (code) DO NOTHING;

-- Document categories
INSERT INTO document_categories (code, label, sort_order) VALUES
    ('PRESCRIPTION', 'Prescription', 1),
    ('LAB_REPORT', 'Lab Report', 2),
    ('RADIOLOGY', 'Radiology / Imaging', 3),
    ('SURGERY_NOTE', 'Surgery Note', 4),
    ('CONSENT', 'Consent Form', 5),
    ('DISCHARGE', 'Discharge Summary', 6),
    ('IDENTITY', 'Identity Document', 7),
    ('MEDICAL_CERT', 'Medical Certificate', 8),
    ('BILL', 'Bill / Receipt', 9),
    ('OTHER', 'Other', 10)
ON CONFLICT (code) DO NOTHING;

-- Workflow states
INSERT INTO workflow_states (code, label, sort_order) VALUES
    ('DRAFT', 'Draft', 1),
    ('PENDING_DOCUMENTS', 'Pending Documents', 2),
    ('SUBMITTED', 'Submitted', 3),
    ('MEDICAL_REVIEW', 'Under Medical Review', 4),
    ('APPROVED', 'Approved', 5),
    ('REJECTED', 'Rejected', 6),
    ('CLOSED', 'Closed', 7)
ON CONFLICT (code) DO NOTHING;

-- Roles
INSERT INTO roles (code, label, description, sort_order) VALUES
    ('SUPER_ADMIN', 'Super Admin', 'Full system access — all hospitals, all patients, all operations', 1),
    ('ADMIN', 'Admin', 'Hospital-level administrator — manages within assigned hospitals', 2),
    ('CASE_MANAGER', 'Case Manager', 'Manages patient cases, coordinates care across departments', 3),
    ('FIELD_OFFICER', 'Field Officer', 'Field-level patient registration and assessment', 4),
    ('DOCTOR', 'Doctor', 'Medical professional — diagnoses, treats, prescribes', 5),
    ('VOLUNTEER', 'Volunteer', 'Support role — assists with basic patient intake and logistics', 6),
    ('AUDITOR', 'Auditor', 'Read-only access for compliance and auditing', 7)
ON CONFLICT (code) DO NOTHING;

-- Permissions (core set)
INSERT INTO permissions (code, label, module) VALUES
    -- Dashboard
    ('dashboard.view', 'View Dashboard', 'dashboard'),
    -- Patient
    ('patient.create', 'Create Patient', 'patient'),
    ('patient.read', 'Read Patient', 'patient'),
    ('patient.update', 'Update Patient', 'patient'),
    ('patient.archive', 'Archive Patient', 'patient'),
    ('patient.delete', 'Delete Patient', 'patient'),
    ('patient.approve', 'Approve Patient Case', 'patient'),
    ('patient.reject', 'Reject Patient Case', 'patient'),
    ('patient.assign', 'Assign Staff to Patient', 'patient'),
    ('patient.transfer', 'Transfer Patient', 'patient'),
    ('patient.export', 'Export Patient Data', 'patient'),
    -- Hospital
    ('hospital.create', 'Create Hospital', 'hospital'),
    ('hospital.read', 'Read Hospital', 'hospital'),
    ('hospital.update', 'Update Hospital', 'hospital'),
    ('hospital.delete', 'Delete Hospital', 'hospital'),
    ('hospital.view', 'View Hospital', 'hospital'),
    ('hospital.assign', 'Assign to Hospital', 'hospital'),
    -- Doctor
    ('doctor.assign', 'Assign Doctor', 'doctor'),
    ('doctor.remove', 'Remove Doctor', 'doctor'),
    -- Document
    ('document.upload', 'Upload Document', 'document'),
    ('document.delete', 'Delete Document', 'document'),
    -- Report
    ('report.export', 'Export Reports', 'report'),
    -- Notification
    ('notification.send', 'Send Notification', 'notification'),
    -- User management
    ('user.manage', 'Manage Users', 'admin'),
    ('settings.manage', 'Manage Settings', 'admin'),
    -- Audit
    ('audit.view', 'View Audit Logs', 'audit'),
    -- Analytics
    ('analytics.view', 'View Analytics', 'analytics')
ON CONFLICT (code) DO NOTHING;

-- Role-Permission assignments (per role matrix)
-- SUPER_ADMIN gets everything
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r, permissions p
WHERE r.code = 'SUPER_ADMIN'
AND NOT EXISTS (
    SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);

-- ADMIN gets patient*, hospital*, dashboard, report, notification, audit, analytics, user.manage, settings.manage
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r, permissions p
WHERE r.code = 'ADMIN'
AND p.code IN (
    'dashboard.view',
    'patient.create', 'patient.read', 'patient.update', 'patient.archive',
    'patient.approve', 'patient.reject', 'patient.assign', 'patient.transfer', 'patient.export',
    'hospital.create', 'hospital.read', 'hospital.update', 'hospital.view', 'hospital.assign',
    'doctor.assign', 'doctor.remove',
    'document.upload',
    'report.export',
    'notification.send',
    'user.manage', 'settings.manage',
    'audit.view',
    'analytics.view'
)
AND NOT EXISTS (
    SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);

-- CASE_MANAGER gets patient, document, dashboard
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r, permissions p
WHERE r.code = 'CASE_MANAGER'
AND p.code IN (
    'dashboard.view',
    'patient.create', 'patient.read', 'patient.update',
    'patient.assign', 'patient.export',
    'hospital.view', 'hospital.assign',
    'doctor.assign',
    'document.upload',
    'report.export',
    'notification.send',
    'analytics.view'
)
AND NOT EXISTS (
    SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);

-- FIELD_OFFICER gets patient create/read/update, dashboard, document upload
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r, permissions p
WHERE r.code = 'FIELD_OFFICER'
AND p.code IN (
    'dashboard.view',
    'patient.create', 'patient.read', 'patient.update',
    'hospital.view',
    'document.upload'
)
AND NOT EXISTS (
    SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);

-- DOCTOR gets patient read/update, dashboard, document upload, analytics view
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r, permissions p
WHERE r.code = 'DOCTOR'
AND p.code IN (
    'dashboard.view',
    'patient.read', 'patient.update',
    'hospital.view',
    'document.upload',
    'analytics.view'
)
AND NOT EXISTS (
    SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);

-- VOLUNTEER gets patient create/read, dashboard, hospital view
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r, permissions p
WHERE r.code = 'VOLUNTEER'
AND p.code IN (
    'dashboard.view',
    'patient.create', 'patient.read',
    'hospital.view'
)
AND NOT EXISTS (
    SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);

-- AUDITOR gets dashboard, patient read, hospital read, audit view, analytics view, report export
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r, permissions p
WHERE r.code = 'AUDITOR'
AND p.code IN (
    'dashboard.view',
    'patient.read', 'patient.export',
    'hospital.view',
    'report.export',
    'audit.view',
    'analytics.view'
)
AND NOT EXISTS (
    SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);

-- Workflow transitions
INSERT INTO workflow_transitions (from_state, to_state, required_permission)
SELECT from_s, to_s, p.code
FROM (VALUES
    ('DRAFT', 'PENDING_DOCUMENTS', 'patient.update'),
    ('PENDING_DOCUMENTS', 'SUBMITTED', 'patient.update'),
    ('SUBMITTED', 'MEDICAL_REVIEW', 'patient.approve'),
    ('MEDICAL_REVIEW', 'APPROVED', 'patient.approve'),
    ('MEDICAL_REVIEW', 'REJECTED', 'patient.reject'),
    ('REJECTED', 'DRAFT', 'patient.update'),
    ('APPROVED', 'CLOSED', 'patient.update')
) AS t(from_s, to_s, perm)
CROSS JOIN permissions p
WHERE t.perm = p.code
AND NOT EXISTS (
    SELECT 1 FROM workflow_transitions wt
    WHERE wt.from_state = t.from_s AND wt.to_state = t.to_s
);

-- === DOWN ===================================================================
-- TRUNCATE role_permissions, permissions, roles, workflow_transitions, workflow_states,
--          document_categories, treatment_type, patient_status, hospital_type CASCADE;



-- >>> MIGRATION: 20260703000001_unified_v2_schema.sql >>>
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



-- >>> MIGRATION: 20260703000002_unified_v2_rls_and_seed.sql >>>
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

-- ============================================================================
-- 4. DOCUMENT STUDIO, TEMPLATES, EXPORTS & STORAGE POLICIES
-- ============================================================================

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

-- ============================================================================
-- 5. PAYMENTS & EMAIL LOGS POLICIES
-- ============================================================================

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

-- ============================================================================
-- 6. HOSPITAL-SCOPED STAFF CHAT POLICIES (STRICT ISOLATION)
-- ============================================================================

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

-- ============================================================================
-- 7. AI REQUESTS LOG (APPEND-ONLY) & USAGE TRACKING POLICIES
-- ============================================================================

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
