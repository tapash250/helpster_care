-- Helpster Care v2.0.0 Supabase Setup — Part 5 of 9
INSERT INTO permissions (code, label, module) VALUES
    ('dashboard.view', 'View Dashboard', 'dashboard'),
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
    ('hospital.create', 'Create Hospital', 'hospital'),
    ('hospital.read', 'Read Hospital', 'hospital'),
    ('hospital.update', 'Update Hospital', 'hospital'),
    ('hospital.delete', 'Delete Hospital', 'hospital'),
    ('hospital.view', 'View Hospital', 'hospital'),
    ('hospital.assign', 'Assign to Hospital', 'hospital'),
    ('doctor.assign', 'Assign Doctor', 'doctor'),
    ('doctor.remove', 'Remove Doctor', 'doctor'),
    ('document.upload', 'Upload Document', 'document'),
    ('document.delete', 'Delete Document', 'document'),
    ('report.export', 'Export Reports', 'report'),
    ('notification.send', 'Send Notification', 'notification'),
    ('user.manage', 'Manage Users', 'admin'),
    ('settings.manage', 'Manage Settings', 'admin'),
    ('audit.view', 'View Audit Logs', 'audit'),
    ('analytics.view', 'View Analytics', 'analytics')
ON CONFLICT (code) DO NOTHING;

INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r, permissions p
WHERE r.code = 'SUPER_ADMIN'
AND NOT EXISTS (
    SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);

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

ALTER TABLE hospitals
    ADD COLUMN IF NOT EXISTS tenant_id UUID REFERENCES tenants (id);

CREATE INDEX IF NOT EXISTS idx_hospitals_tenant ON hospitals (tenant_id);

ALTER TABLE patients
    ADD COLUMN IF NOT EXISTS tenant_id UUID REFERENCES tenants (id);

CREATE INDEX IF NOT EXISTS idx_patients_tenant ON patients (tenant_id);

ALTER TABLE beds
    ADD COLUMN IF NOT EXISTS is_icu BOOLEAN NOT NULL DEFAULT false,
    ADD COLUMN IF NOT EXISTS lock_reason TEXT;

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
