import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;

import 'package:helpster_care/core/services/app_error_formatter.dart';
import 'package:helpster_care/core/services/auth_service.dart';
import 'package:helpster_care/core/services/supabase_service.dart';
import 'package:helpster_care/core/services/tenant_context_provider.dart';
import 'package:helpster_care/features/approvals/repositories/approval_repository.dart';
import 'package:helpster_care/features/clinical/repositories/treatment_repository.dart';
import 'package:helpster_care/features/dashboard/repositories/dashboard_repository.dart';
import 'package:helpster_care/features/doctors/repositories/doctor_repository.dart';
import 'package:helpster_care/features/hospitals/datasources/local/hospital_local_datasource.dart';
import 'package:helpster_care/features/notifications/repositories/notification_repository.dart';
import 'package:helpster_care/features/patients/datasources/local/offline_patient_local_datasource.dart';
import 'package:helpster_care/features/settings/providers/settings_providers.dart';

void main() {
  group('AppErrorFormatter — PHI redaction & safe messaging', () {
    test('redacts JWTs, emails, and patient IDs from diagnostic logs', () {
      const raw =
          'Error for user doctor@hospital.org on PAT-2026-000142 '
          'token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiIxMjMifQ.sig_value';
      final redacted = AppErrorFormatter.redact(raw);

      expect(redacted, isNot(contains('doctor@hospital.org')));
      expect(redacted, isNot(contains('PAT-2026-000142')));
      expect(redacted, isNot(contains('eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9')));
      expect(redacted, contains('[REDACTED_EMAIL]'));
      expect(redacted, contains('[REDACTED_PATIENT_ID]'));
      expect(redacted, contains('[REDACTED_TOKEN]'));
    });

    test('maps AuthException and PostgrestException to friendly messages', () {
      expect(
        AppErrorFormatter.toUserMessage(
          const AuthException('Invalid login credentials'),
        ),
        contains('Incorrect email or password'),
      );
      expect(
        AppErrorFormatter.toUserMessage(
          const AuthException('Invalid API key'),
        ),
        contains('Invalid API Key'),
      );
      expect(
        AppErrorFormatter.toUserMessage(
          const AuthException('Email not confirmed'),
        ),
        contains('not verified yet'),
      );
      expect(
        AppErrorFormatter.toUserMessage(
          const PostgrestException(
            message: 'Could not find table public.patients',
            code: 'PGRST205',
          ),
        ),
        contains('schema is still initializing'),
      );
      expect(
        AppErrorFormatter.toUserMessage(
          const PostgrestException(
            message: 'permission denied for table patients',
            code: '42501',
          ),
        ),
        contains('permission'),
      );
    });
  });

  group('Zero Mock Data Guarantee on Fresh Install', () {
    test('all repositories and context providers start completely empty', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final ctx = container.read(appContextProvider);
      expect(ctx.tenants, isEmpty);
      expect(ctx.hospitals, isEmpty);
      expect(ctx.profileFullName, isEmpty);
      expect(ctx.profileEmail, isEmpty);
      expect(ctx.activeRoleCode, isEmpty);
      expect(ctx.grantedPermissions, isEmpty);

      final patients = await OfflinePatientLocalDatasource().getPatients();
      expect(patients, isEmpty);

      final hospitals = await HospitalLocalDataSource().getCachedHospitals();
      expect(hospitals, isEmpty);

      final doctors = DoctorRepository().getScopedDoctors(
        hospitalId: '',
        isSuperAdmin: true,
      );
      expect(doctors, isEmpty);

      final approvals = await ApprovalRepository().listApprovals();
      expect(approvals, isEmpty);

      final treatments = await TreatmentRepository().listTreatments();
      expect(treatments, isEmpty);

      final notifications = await NotificationRepository().listNotifications();
      expect(notifications, isEmpty);

      final metrics = await DashboardRepository().fetchMetrics();
      expect(metrics.totalPatients, 0);
      expect(metrics.activeTreatments, 0);
      expect(metrics.pendingApprovals, 0);
      expect(metrics.hospitalCount, 0);
      expect(metrics.recentActivities, isEmpty);
      expect(metrics.surgeriesByDay, isEmpty);
    });
  });

  group('AppContextNotifier — 7-Role RBAC & Hospital Isolation', () {
    test('enforces exact per-role permissions and prevents cross-hospital switching for non-Super Admins', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(appContextProvider.notifier);
      notifier.setHospitals(const <HospitalOption>[
        HospitalOption(
          id: 'hosp-a',
          tenantId: 'tenant-1',
          code: 'HOSP-A',
          name: 'Test Hospital A',
          division: 'Dhaka',
          totalBeds: 20,
          occupiedBeds: 10,
          openIcuBeds: 2,
        ),
        HospitalOption(
          id: 'hosp-b',
          tenantId: 'tenant-1',
          code: 'HOSP-B',
          name: 'Test Hospital B',
          division: 'Chattogram',
          totalBeds: 15,
          occupiedBeds: 5,
          openIcuBeds: 1,
        ),
      ]);
      notifier.setActiveRole('SUPER_ADMIN');

      // Super Admin sees all hospitals and can switch freely.
      expect(container.read(appContextProvider).isSuperAdmin, isTrue);
      expect(
        container.read(appContextProvider).scopedHospitals.length,
        equals(2),
      );
      notifier.switchHospital('hosp-b');
      expect(
        container.read(appContextProvider).activeHospitalId,
        equals('hosp-b'),
      );

      // Switch to ADMIN: scoped strictly to active hospital, cannot switch away.
      notifier.setActiveRole('ADMIN');
      final adminState = container.read(appContextProvider);
      expect(adminState.isSuperAdmin, isFalse);
      expect(adminState.scopedHospitals.length, equals(1));
      expect(adminState.hasPermission('patient.approve'), isTrue);
      expect(adminState.hasPermission('hospital.create'), isTrue);

      notifier.switchHospital('hosp-a');
      expect(
        container.read(appContextProvider).activeHospitalId,
        equals('hosp-b'),
      );

      // Switch to DOCTOR: can verify prescriptions & commit AI notes, cannot approve charity funds.
      notifier.setActiveRole('DOCTOR');
      final doctorState = container.read(appContextProvider);
      expect(doctorState.hasPermission('prescription.verify'), isTrue);
      expect(doctorState.hasPermission('ai.commit_note'), isTrue);
      expect(doctorState.hasPermission('patient.approve'), isFalse);

      // Switch to AUDITOR: strictly read-only.
      notifier.setActiveRole('AUDITOR');
      final auditorState = container.read(appContextProvider);
      expect(auditorState.hasPermission('audit.view'), isTrue);
      expect(auditorState.hasPermission('patient.read'), isTrue);
      expect(auditorState.hasPermission('patient.create'), isFalse);
      expect(auditorState.hasPermission('patient.delete'), isFalse);
      expect(auditorState.hasPermission('payment.record'), isFalse);
      expect(auditorState.hasPermission('chat.send'), isFalse);
    });

    test('resetOnSignOut clears user profile completely and never falls back to Helpster Staff', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(appContextProvider.notifier);
      notifier.setActiveRole('SUPER_ADMIN');
      notifier.updateProfile(
        fullName: 'Dr. Sensitive User',
        email: 'sensitive@hospital.org',
        phone: '+8801700000000',
        localAvatarPath: '/tmp/avatar.png',
      );
      notifier.setBiometricEnabled(true);

      notifier.resetOnSignOut();
      final cleared = container.read(appContextProvider);

      expect(cleared.isSuperAdmin, isFalse);
      expect(cleared.profileFullName, isEmpty);
      expect(cleared.profileFullName, isNot(contains('Helpster Staff')));
      expect(cleared.profileEmail, isEmpty);
      expect(cleared.profilePhone, isEmpty);
      expect(cleared.activeRoleCode, isEmpty);
      expect(cleared.grantedPermissions, isEmpty);
      expect(cleared.tenants, isEmpty);
      expect(cleared.hospitals, isEmpty);
      expect(cleared.localAvatarPath, isNull);
      expect(cleared.biometricEnabled, isFalse);
      expect(cleared.hasPermission('patient.approve'), isFalse);
    });
  });

  group('AuthService & SettingsNotifier — Offline-safe lifecycle', () {
    test('AuthService operates safely without initialized Supabase backend', () async {
      final authService = AuthService(supabase: SupabaseService.instance);

      expect(authService.currentUser, isNull);
      expect(authService.currentSession, isNull);
      expect(authService.isAuthenticated, isFalse);
      expect(authService.isSessionExpired, isFalse);

      final firstState = await authService.authStateChanges.first;
      expect(firstState, isA<AuthState>());

      final deletion = await authService.requestAccountDeletion(
        reason: 'Unit test verification',
      );
      expect(deletion.success, isTrue);
      expect(deletion.message, isNotEmpty);
    });

    test('SettingsNotifier uses Riverpod 3 Notifier and reflects v2.0.0+2', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final initial = container.read(settingsProvider);
      expect(initial.appVersion, equals('2.0.0+2'));
      expect(initial.pushEnabled, isTrue);

      container.read(settingsProvider.notifier).togglePushEnabled();
      expect(container.read(settingsProvider).pushEnabled, isFalse);

      container.read(settingsProvider.notifier).resetDefaults();
      expect(container.read(settingsProvider).pushEnabled, isTrue);
    });
  });
}
