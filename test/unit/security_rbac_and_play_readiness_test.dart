import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;

import 'package:helpster_care/core/services/app_error_formatter.dart';
import 'package:helpster_care/core/services/auth_service.dart';
import 'package:helpster_care/core/services/supabase_service.dart';
import 'package:helpster_care/core/services/tenant_context_provider.dart';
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
          const PostgrestException(
            message: 'Could not find table public.patients',
            code: 'PGRST205',
          ),
        ),
        contains('offline-first local storage'),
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

  group('AppContextNotifier — 7-Role RBAC & Hospital Isolation', () {
    test('enforces exact per-role permissions and prevents cross-hospital switching for non-Super Admins', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(appContextProvider.notifier);

      // Default Super Admin sees all hospitals and can switch freely.
      expect(container.read(appContextProvider).isSuperAdmin, isTrue);
      expect(
        container.read(appContextProvider).scopedHospitals.length,
        greaterThan(1),
      );
      notifier.switchHospital('hosp-ctg-02');
      expect(
        container.read(appContextProvider).activeHospitalId,
        equals('hosp-ctg-02'),
      );

      // Switch to ADMIN: scoped strictly to active hospital, cannot switch away.
      notifier.setActiveRole('ADMIN');
      final adminState = container.read(appContextProvider);
      expect(adminState.isSuperAdmin, isFalse);
      expect(adminState.scopedHospitals.length, equals(1));
      expect(adminState.hasPermission('patient.approve'), isTrue);
      expect(adminState.hasPermission('hospital.create'), isFalse);

      notifier.switchHospital('hosp-dhaka-01');
      expect(
        container.read(appContextProvider).activeHospitalId,
        equals('hosp-ctg-02'),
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

    test('resetOnSignOut clears user profile and downgrades role permissions', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(appContextProvider.notifier);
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
      expect(cleared.profileEmail, isEmpty);
      expect(cleared.profilePhone, isEmpty);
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
