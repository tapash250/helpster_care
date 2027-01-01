import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:helpster_care/core/services/auth_service.dart';
import 'package:helpster_care/features/ai_copilot/screens/ai_copilot_screen.dart';
import 'package:helpster_care/features/analytics/screens/analytics_screen.dart';
import 'package:helpster_care/features/approvals/screens/approval_detail_screen.dart';
import 'package:helpster_care/features/approvals/screens/approval_list_screen.dart';
import 'package:helpster_care/features/audit/screens/audit_log_screen.dart';
import 'package:helpster_care/features/authentication/routes/auth_routes.dart';
import 'package:helpster_care/features/clinical/screens/followup_list_screen.dart';
import 'package:helpster_care/features/clinical/screens/ot_schedule_screen.dart';
import 'package:helpster_care/features/clinical/screens/treatment_detail_screen.dart';
import 'package:helpster_care/features/clinical/screens/treatment_form_screen.dart';
import 'package:helpster_care/features/clinical/screens/treatment_list_screen.dart';
import 'package:helpster_care/features/dashboard/screens/dashboard_screen.dart';
import 'package:helpster_care/features/doctors/screens/doctors_screen.dart';
import 'package:helpster_care/features/document_studio/screens/document_studio_screen.dart';
import 'package:helpster_care/features/documents/screens/medical_documents_vault_screen.dart';
import 'package:helpster_care/features/hospitals/routes/hospital_routes.dart';
import 'package:helpster_care/features/notifications/screens/notification_list_screen.dart';
import 'package:helpster_care/features/onboarding/screens/onboarding_screen.dart';
import 'package:helpster_care/features/patient_timeline/screens/patient_timeline_screen.dart';
import 'package:helpster_care/features/patients/routes/patient_routes.dart';
import 'package:helpster_care/features/payments/screens/payments_screen.dart';
import 'package:helpster_care/features/reports/screens/reports_screen.dart';
import 'package:helpster_care/features/settings/screens/help_support_screen.dart';
import 'package:helpster_care/features/settings/screens/profile_screen.dart';
import 'package:helpster_care/features/settings/screens/settings_screen.dart';
import 'package:helpster_care/features/staff_chat/screens/staff_chat_screen.dart';
import 'package:helpster_care/shared/widgets/app_shell.dart';

/// Centralized GoRouter route path constants for all 18 Helpster Care v2.0.0 modules.
abstract final class AppRoutes {
  static const String dashboard = '/';
  static const String onboarding = '/onboarding';
  static const String patients = '/patients';
  static const String patientTimeline = '/patient-timeline';
  static const String treatments = '/treatments';
  static const String otSchedule = '/ot-schedule';
  static const String followups = '/followups';
  static const String hospitals = '/hospitals';
  static const String doctors = '/doctors';
  static const String approvals = '/approvals';
  static const String documents = '/documents';
  static const String documentStudio = '/document-studio';
  static const String payments = '/payments';
  static const String staffChat = '/staff-chat';
  static const String aiCopilot = '/ai-copilot';
  static const String notifications = '/notifications';
  static const String reports = '/reports';
  static const String analytics = '/analytics';
  static const String audit = '/audit';
  static const String settings = '/settings';
  static const String helpSupport = '/settings/help';
}

/// Test-only override hook for isolated widget tests; always `false` in production.
final authGuardBypassProvider = Provider<bool>((ref) => false);

/// Navigator key for full-screen routes that cover the bottom navigation shell.
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);

final GlobalKey<NavigatorState> _shellNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'shell',
);

/// Provides the unified 18-module [GoRouter] instance with strict authentication
/// route guards (AGENTS.md §4, §5 & §8).
final appRouterProvider = Provider<GoRouter>((ref) {
  final authService = ref.read(authServiceProvider);
  final refreshNotifier = ref.watch(authRouterRefreshProvider);
  final bypassGuard = ref.watch(authGuardBypassProvider);

  bool isAuthPath(String path) =>
      path == loginRoutePath ||
      path == signUpRoutePath ||
      path == forgotPasswordRoutePath ||
      path == authCallbackRoutePath;

  bool isAuthCallbackUri(Uri uri) =>
      uri.path == authCallbackRoutePath ||
      uri.host == 'login-callback' ||
      uri.queryParameters.containsKey('code') ||
      uri.queryParameters.containsKey('token_hash') ||
      uri.queryParameters.containsKey('error_description');

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: bypassGuard
        ? AppRoutes.dashboard
        : (authService.isAuthenticated ? AppRoutes.dashboard : loginRoutePath),
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      if (bypassGuard) return null;
      final loggedIn = authService.isAuthenticated;
      final onAuthRoute = isAuthPath(state.uri.path);
      final isOnboarding = state.uri.path == AppRoutes.onboarding;

      if (!loggedIn && !onAuthRoute && !isOnboarding) {
        if (isAuthCallbackUri(state.uri)) {
          return Uri(
            path: authCallbackRoutePath,
            queryParameters: state.uri.queryParameters.isEmpty
                ? null
                : state.uri.queryParameters,
          ).toString();
        }
        return loginRoutePath;
      }
      if (loggedIn && onAuthRoute) {
        return AppRoutes.dashboard;
      }
      return null;
    },
    routes: <RouteBase>[
      // === Authentication & Onboarding (unwrapped full-screen flows) ===
      ...authRoutes,
      GoRoute(
        path: AppRoutes.onboarding,
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),

      // === Unified Adaptive Shell wrapping all 18 authenticated modules ===
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) {
          return HelpsterAppShell(currentPath: state.uri.path, child: child);
        },
        routes: <RouteBase>[
          GoRoute(
            path: AppRoutes.dashboard,
            name: 'dashboard',
            builder: (context, state) => const DashboardScreen(),
          ),
          ...buildPatientGoRoutes(rootNavigatorKey: rootNavigatorKey),
          GoRoute(
            path: AppRoutes.patientTimeline,
            name: 'patient-timeline',
            builder: (context, state) => const PatientTimelineScreen(),
          ),
          GoRoute(
            path: AppRoutes.treatments,
            name: 'treatment-list',
            builder: (context, state) => const TreatmentListScreen(),
            routes: <RouteBase>[
              GoRoute(
                path: 'create',
                name: 'treatment-create',
                parentNavigatorKey: rootNavigatorKey,
                builder: (context, state) {
                  final patientId = state.uri.queryParameters['patientId'];
                  return TreatmentFormScreen(patientId: patientId);
                },
              ),
              GoRoute(
                path: ':id',
                name: 'treatment-detail',
                parentNavigatorKey: rootNavigatorKey,
                builder: (context, state) {
                  final id = state.pathParameters['id']!;
                  return TreatmentDetailScreen(id: id);
                },
              ),
            ],
          ),
          GoRoute(
            path: AppRoutes.otSchedule,
            name: 'ot-schedule',
            builder: (context, state) => const OTScheduleScreen(),
          ),
          GoRoute(
            path: AppRoutes.followups,
            name: 'followup-list',
            builder: (context, state) {
              final patientId = state.uri.queryParameters['patientId'];
              return FollowupListScreen(patientId: patientId);
            },
          ),
          ...buildHospitalGoRoutes(rootNavigatorKey: rootNavigatorKey),
          GoRoute(
            path: AppRoutes.doctors,
            name: 'doctors',
            builder: (context, state) => const DoctorsScreen(),
          ),
          GoRoute(
            path: AppRoutes.approvals,
            name: 'approval-list',
            builder: (context, state) => const ApprovalListScreen(),
            routes: <RouteBase>[
              GoRoute(
                path: ':id',
                name: 'approval-detail',
                parentNavigatorKey: rootNavigatorKey,
                builder: (context, state) {
                  final id = state.pathParameters['id']!;
                  return ApprovalDetailScreen(id: id);
                },
              ),
            ],
          ),
          GoRoute(
            path: AppRoutes.documents,
            name: 'medical-documents',
            builder: (context, state) => const MedicalDocumentsVaultScreen(),
          ),
          GoRoute(
            path: AppRoutes.documentStudio,
            name: 'document-studio',
            builder: (context, state) => const DocumentStudioScreen(),
          ),
          GoRoute(
            path: AppRoutes.payments,
            name: 'payments',
            builder: (context, state) => const PaymentsScreen(),
          ),
          GoRoute(
            path: AppRoutes.staffChat,
            name: 'staff-chat',
            builder: (context, state) => const StaffChatScreen(),
          ),
          GoRoute(
            path: AppRoutes.aiCopilot,
            name: 'ai-copilot',
            builder: (context, state) => const AiCopilotScreen(),
          ),
          GoRoute(
            path: AppRoutes.notifications,
            name: 'notification-list',
            builder: (context, state) => const NotificationListScreen(),
          ),
          GoRoute(
            path: AppRoutes.reports,
            name: 'reports',
            builder: (context, state) => const ReportsScreen(),
          ),
          GoRoute(
            path: AppRoutes.analytics,
            name: 'analytics',
            builder: (context, state) => const AnalyticsScreen(),
          ),
          GoRoute(
            path: AppRoutes.audit,
            name: 'audit-log',
            builder: (context, state) => const AuditLogScreen(),
          ),
          GoRoute(
            path: AppRoutes.settings,
            name: 'settings',
            builder: (context, state) => const SettingsScreen(),
            routes: <RouteBase>[
              GoRoute(
                path: 'profile',
                name: 'settings-profile',
                parentNavigatorKey: rootNavigatorKey,
                builder: (context, state) => const ProfileScreen(),
              ),
              GoRoute(
                path: 'help',
                name: 'settings-help',
                parentNavigatorKey: rootNavigatorKey,
                builder: (context, state) => const HelpSupportScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) {
      final theme = Theme.of(context);
      return Scaffold(
        appBar: AppBar(title: const Text('Page Not Found')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.explore_off_rounded,
                  size: 56,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  'We could not find that screen.',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'The requested path may have moved or is unavailable for your current scope.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () => context.go(AppRoutes.dashboard),
                  icon: const Icon(Icons.dashboard_rounded),
                  label: const Text('Return to Overview'),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
});
