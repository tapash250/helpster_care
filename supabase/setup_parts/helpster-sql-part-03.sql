-- Helpster Care v2.0.0 Supabase Setup — Part 3 of 9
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

CREATE TABLE IF NOT EXISTS statistics (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    stat_key    TEXT NOT NULL UNIQUE,
    stat_value  JSONB NOT NULL,
    label       TEXT,
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE OR REPLACE FUNCTION current_user_id() RETURNS UUID
LANGUAGE sql STABLE AS $$
    SELECT auth.uid();
$$;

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

ALTER TABLE hospitals            ENABLE ROW LEVEL SECURITY;

ALTER TABLE hospital_assignments ENABLE ROW LEVEL SECURITY;

ALTER TABLE departments          ENABLE ROW LEVEL SECURITY;

ALTER TABLE wards                ENABLE ROW LEVEL SECURITY;

ALTER TABLE beds                 ENABLE ROW LEVEL SECURITY;

ALTER TABLE operating_theatres   ENABLE ROW LEVEL SECURITY;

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

ALTER TABLE patients             ENABLE ROW LEVEL SECURITY;

ALTER TABLE patient_assignments  ENABLE ROW LEVEL SECURITY;

ALTER TABLE patient_contacts     ENABLE ROW LEVEL SECURITY;

ALTER TABLE patient_addresses    ENABLE ROW LEVEL SECURITY;

ALTER TABLE patient_guardians    ENABLE ROW LEVEL SECURITY;

ALTER TABLE patient_status_history ENABLE ROW LEVEL SECURITY;

ALTER TABLE patient_notes        ENABLE ROW LEVEL SECURITY;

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

ALTER TABLE treatments              ENABLE ROW LEVEL SECURITY;

ALTER TABLE diagnoses               ENABLE ROW LEVEL SECURITY;

ALTER TABLE prescriptions           ENABLE ROW LEVEL SECURITY;

ALTER TABLE conservative_treatments ENABLE ROW LEVEL SECURITY;

ALTER TABLE surgical_treatments     ENABLE ROW LEVEL SECURITY;

ALTER TABLE surgeries               ENABLE ROW LEVEL SECURITY;

ALTER TABLE ot_schedules            ENABLE ROW LEVEL SECURITY;

ALTER TABLE followups               ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS rls_treatments_select ON treatments;

CREATE POLICY rls_treatments_select ON treatments
    FOR SELECT USING (has_permission('patient.read') AND can_access_patient(patient_id));
