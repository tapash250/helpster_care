-- Helpster Care v2.0.0 Supabase Setup — Part 4 of 9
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

ALTER TABLE audit_logs          ENABLE ROW LEVEL SECURITY;

ALTER TABLE activity_timeline   ENABLE ROW LEVEL SECURITY;

ALTER TABLE system_events       ENABLE ROW LEVEL SECURITY;

ALTER TABLE notifications       ENABLE ROW LEVEL SECURITY;

ALTER TABLE dashboard_cache     ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS rls_audit_logs_select ON audit_logs;

CREATE POLICY rls_audit_logs_select ON audit_logs
    FOR SELECT USING (has_permission('audit.view'));

DROP POLICY IF EXISTS rls_audit_logs_insert ON audit_logs;

CREATE POLICY rls_audit_logs_insert ON audit_logs
    FOR INSERT WITH CHECK (auth.role() = 'authenticated');

DROP POLICY IF EXISTS rls_activity_timeline_select ON activity_timeline;

CREATE POLICY rls_activity_timeline_select ON activity_timeline
    FOR SELECT USING (
        patient_id IS NULL OR can_access_patient(patient_id)
    );

DROP POLICY IF EXISTS rls_activity_timeline_insert ON activity_timeline;

CREATE POLICY rls_activity_timeline_insert ON activity_timeline
    FOR INSERT WITH CHECK (auth.role() = 'authenticated');

DROP POLICY IF EXISTS rls_system_events_select ON system_events;

CREATE POLICY rls_system_events_select ON system_events
    FOR SELECT USING (is_admin());

DROP POLICY IF EXISTS rls_system_events_insert ON system_events;

CREATE POLICY rls_system_events_insert ON system_events
    FOR INSERT WITH CHECK (auth.role() = 'authenticated');

DROP POLICY IF EXISTS rls_notifications_select ON notifications;

CREATE POLICY rls_notifications_select ON notifications
    FOR SELECT USING (recipient_id = auth.uid());

DROP POLICY IF EXISTS rls_notifications_update ON notifications;

CREATE POLICY rls_notifications_update ON notifications
    FOR UPDATE USING (recipient_id = auth.uid());

DROP POLICY IF EXISTS rls_notifications_insert ON notifications;

CREATE POLICY rls_notifications_insert ON notifications
    FOR INSERT WITH CHECK (has_permission('notification.send'));

DROP POLICY IF EXISTS rls_dashboard_cache_select ON dashboard_cache;

CREATE POLICY rls_dashboard_cache_select ON dashboard_cache
    FOR SELECT USING (user_id = auth.uid());

DROP POLICY IF EXISTS rls_dashboard_cache_write ON dashboard_cache;

CREATE POLICY rls_dashboard_cache_write ON dashboard_cache
    FOR ALL USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());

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

INSERT INTO hospital_type (code, label) VALUES
    ('GENERAL', 'General Hospital'),
    ('SPECIALIZED', 'Specialized Hospital'),
    ('CLINIC', 'Clinic'),
    ('MISSION', 'Mission Hospital'),
    ('FIELD', 'Field Hospital / Camp'),
    ('CHARITY', 'Charity Clinic')
ON CONFLICT (code) DO NOTHING;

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

INSERT INTO treatment_type (code, label) VALUES
    ('CONSERVATIVE', 'Conservative Treatment'),
    ('SURGICAL', 'Surgical Treatment')
ON CONFLICT (code) DO NOTHING;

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

INSERT INTO workflow_states (code, label, sort_order) VALUES
    ('DRAFT', 'Draft', 1),
    ('PENDING_DOCUMENTS', 'Pending Documents', 2),
    ('SUBMITTED', 'Submitted', 3),
    ('MEDICAL_REVIEW', 'Under Medical Review', 4),
    ('APPROVED', 'Approved', 5),
    ('REJECTED', 'Rejected', 6),
    ('CLOSED', 'Closed', 7)
ON CONFLICT (code) DO NOTHING;

INSERT INTO roles (code, label, description, sort_order) VALUES
    ('SUPER_ADMIN', 'Super Admin', 'Full system access — all hospitals, all patients, all operations', 1),
    ('ADMIN', 'Admin', 'Hospital-level administrator — manages within assigned hospitals', 2),
    ('CASE_MANAGER', 'Case Manager', 'Manages patient cases, coordinates care across departments', 3),
    ('FIELD_OFFICER', 'Field Officer', 'Field-level patient registration and assessment', 4),
    ('DOCTOR', 'Doctor', 'Medical professional — diagnoses, treats, prescribes', 5),
    ('VOLUNTEER', 'Volunteer', 'Support role — assists with basic patient intake and logistics', 6),
    ('AUDITOR', 'Auditor', 'Read-only access for compliance and auditing', 7)
ON CONFLICT (code) DO NOTHING;
