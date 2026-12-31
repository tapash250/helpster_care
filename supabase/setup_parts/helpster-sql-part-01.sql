-- Helpster Care v2.0.0 Supabase Setup — Part 1 of 9
DROP TABLE IF EXISTS public.example;

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

CREATE EXTENSION IF NOT EXISTS "btree_gist";

CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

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

CREATE TABLE IF NOT EXISTS role_permissions (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    role_id       UUID NOT NULL REFERENCES roles (id) ON DELETE CASCADE,
    permission_id UUID NOT NULL REFERENCES permissions (id) ON DELETE CASCADE,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uq_role_permission UNIQUE (role_id, permission_id)
);

CREATE INDEX IF NOT EXISTS idx_role_permissions_role       ON role_permissions (role_id);

CREATE INDEX IF NOT EXISTS idx_role_permissions_permission ON role_permissions (permission_id);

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

CREATE TABLE IF NOT EXISTS hospital_type (
    code  TEXT PRIMARY KEY,
    label TEXT NOT NULL
);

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

CREATE TABLE IF NOT EXISTS patient_status (
    code       TEXT PRIMARY KEY,
    label      TEXT NOT NULL,
    sort_order INT NOT NULL DEFAULT 0
);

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

ALTER TABLE beds DROP CONSTRAINT IF EXISTS fk_beds_patient;

ALTER TABLE beds ADD CONSTRAINT fk_beds_patient
    FOREIGN KEY (patient_id) REFERENCES patients (id) ON DELETE SET NULL;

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

CREATE TABLE IF NOT EXISTS treatment_type (
    code  TEXT PRIMARY KEY,   -- CONSERVATIVE | SURGICAL
    label TEXT NOT NULL
);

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
