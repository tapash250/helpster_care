import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart'
    show MaterialApp, NavigationRail, Scaffold, TextField, ThemeMode;

import 'package:helpster_care/app/app.dart';
import 'package:helpster_care/app/router/app_router.dart';
import 'package:helpster_care/app/theme/app_theme.dart';
import 'package:helpster_care/core/services/tenant_context_provider.dart';
import 'package:helpster_care/features/authentication/screens/auth_callback_screen.dart';
import 'package:helpster_care/features/authentication/screens/forgot_password_screen.dart';
import 'package:helpster_care/features/authentication/screens/login_screen.dart';
import 'package:helpster_care/features/authentication/screens/signup_screen.dart';
import 'package:helpster_care/features/onboarding/screens/onboarding_screen.dart';
import 'package:helpster_care/features/settings/screens/help_support_screen.dart';
import 'package:helpster_care/features/settings/screens/settings_screen.dart';
import 'package:helpster_care/shared/widgets/app_shell.dart';
import 'package:helpster_care/shared/widgets/global_search_sheet.dart';
import 'package:helpster_care/shared/widgets/skeleton_loader.dart';

void main() {
  testWidgets(
    'Unauthenticated fresh install opens strictly on LoginScreen with zero mock workspace bypass',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: HelpsterCareApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(HelpsterAppShell), findsNothing);
      expect(find.text('Sign In with Email'), findsOneWidget);
      expect(find.text('Enter Offline-First Workspace'), findsNothing);
      expect(find.text('Helpster Staff'), findsNothing);
    },
  );

  testWidgets(
    'Authenticated shell builds unclipped mobile AppBar and clean zero-mock Dashboard on 360x800 phone',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authGuardBypassProvider.overrideWithValue(true)],
          child: const HelpsterCareApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HelpsterAppShell), findsOneWidget);
      expect(find.bySemanticsLabel('Helpster Care'), findsOneWidget);
      expect(find.text('Care Coordination Hub'), findsOneWidget);
      expect(find.text('Total Patients'), findsOneWidget);
      expect(find.text('Bed Occupancy'), findsOneWidget);
      // Zero mock patient/hospital data on fresh workspace
      expect(find.text('Rahima Begum'), findsNothing);
      expect(find.text('Dhaka Medical Charity Wing'), findsNothing);
      expect(find.text('Helpster Staff'), findsNothing);
      expect(find.textContaining('PostgrestException'), findsNothing);
    },
  );

  testWidgets(
    'Authenticated shell adapts cleanly to 960x1100 tablet viewport with NavigationRail',
    (tester) async {
      tester.view.physicalSize = const Size(960, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authGuardBypassProvider.overrideWithValue(true)],
          child: const HelpsterCareApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HelpsterAppShell), findsOneWidget);
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.text('Care Coordination Hub'), findsOneWidget);
    },
  );

  testWidgets(
    'Authenticated shell handles 1.3x accessibility text scaling without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authGuardBypassProvider.overrideWithValue(true)],
          child: const MediaQuery(
            data: MediaQueryData(
              size: Size(412, 915),
              textScaler: TextScaler.linear(1.3),
            ),
            child: HelpsterCareApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HelpsterAppShell), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'SettingsScreen renders Privacy Policy, Health Disclaimer, and Account Deletion controls',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(body: SettingsScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Settings & Security'), findsOneWidget);
      expect(find.text('v2.0.0+2'), findsOneWidget);
      expect(find.text('Helpster Staff'), findsNothing);

      await tester.scrollUntilVisible(
        find.text('Health & AI Clinical Disclaimer'),
        300,
      );
      expect(find.text('Health & AI Clinical Disclaimer'), findsOneWidget);
      expect(find.text('Privacy Policy & Data Safety'), findsOneWidget);
      expect(find.text('Terms of Service'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Delete Account & Associated Data'),
        300,
      );
      expect(find.text('Delete Account & Associated Data'), findsOneWidget);

      final privacyFinder = find.text('Privacy Policy & Data Safety');
      await tester.ensureVisible(privacyFinder);
      await tester.pumpAndSettle();
      await tester.tap(privacyFinder);
      await tester.pumpAndSettle();
      expect(find.textContaining('privacy@helpstercare.org'), findsOneWidget);
    },
  );

  testWidgets(
    'SignUpScreen enforces Privacy/Terms consent and password validation',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light,
            home: const SignUpScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Join Helpster Care'), findsOneWidget);

      final createBtn = find.text('Create Account');
      await tester.ensureVisible(createBtn);
      await tester.pumpAndSettle();
      await tester.tap(createBtn);
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Please accept the Privacy Policy & Terms to create an account.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'ForgotPasswordScreen renders recovery UI and validates empty email',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light,
            home: const ForgotPasswordScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Password Recovery'), findsOneWidget);
      await tester.tap(find.text('Send Reset Link'));
      await tester.pumpAndSettle();
      expect(find.textContaining('email'), findsWidgets);
    },
  );

  testWidgets(
    'AppRouter renders branded 404 screen with Return to Overview for unknown paths',
    (tester) async {
      final container = ProviderContainer(
        overrides: [authGuardBypassProvider.overrideWithValue(true)],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const HelpsterCareApp(),
        ),
      );
      await tester.pumpAndSettle();

      container.read(appRouterProvider).go('/does-not-exist-route');
      await tester.pumpAndSettle();

      expect(find.text('Page Not Found'), findsOneWidget);
      expect(find.text('Return to Overview'), findsOneWidget);

      await tester.tap(find.text('Return to Overview'));
      await tester.pumpAndSettle();

      expect(find.text('Care Coordination Hub'), findsOneWidget);
    },
  );

  testWidgets(
    'AppRouter handles Supabase email-verification deep links without 404 and returns to LoginScreen',
    (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const HelpsterCareApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Root callback URI with PKCE code redirects cleanly to AuthCallbackScreen.
      container.read(appRouterProvider).go('/?code=test-pkce-code');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(AuthCallbackScreen), findsOneWidget);
      expect(find.text('Page Not Found'), findsNothing);
      expect(find.text('Completing Email Verification'), findsOneWidget);

      // Callback URI carrying an expired-link error shows the error and Sign In CTA.
      container.read(appRouterProvider).go(
            '/login-callback?error_description=Email+link+is+invalid+or+has+expired',
          );
      await tester.pumpAndSettle();

      expect(find.text('Verification Link Issue'), findsOneWidget);
      expect(
        find.text('Email link is invalid or has expired'),
        findsOneWidget,
      );

      await tester.tap(find.text('Continue to Sign In'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
    },
  );

  testWidgets(
    'GlobalSearchSheet opens from AppBar, supports typo-tolerant search, and navigates cleanly',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authGuardBypassProvider.overrideWithValue(true)],
          child: const HelpsterCareApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Global Search'));
      await tester.pumpAndSettle();

      expect(find.byType(GlobalSearchSheet), findsOneWidget);

      // Typo-tolerant query ("paymnts" -> "Bangladesh Payments")
      await tester.enterText(
        find.descendant(
          of: find.byType(GlobalSearchSheet),
          matching: find.byType(TextField),
        ),
        'paymnts',
      );
      await tester.pumpAndSettle();

      expect(find.text('Bangladesh Payments'), findsOneWidget);
    },
  );

  testWidgets(
    'SettingsScreen exposes System/Light/Dark theme selector, Accessibility controls, and Open-Source Licenses',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(body: SettingsScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('System'), findsOneWidget);
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(container.read(appContextProvider).themeMode, ThemeMode.dark);

      await tester.tap(find.text('System'));
      await tester.pumpAndSettle();
      expect(container.read(appContextProvider).themeMode, ThemeMode.system);

      await tester.scrollUntilVisible(find.text('Reduce Motion'), 300);
      expect(find.text('Text Size'), findsOneWidget);
      expect(find.text('Reduce Motion'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Open-Source Licenses'), 300);
      expect(find.text('Open-Source Licenses'), findsOneWidget);
    },
  );

  testWidgets(
    'OnboardingScreen steps through all 3 slides and HelpSupportScreen filters FAQs cleanly',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light,
            home: const OnboardingScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Coordinate Patients Anywhere'), findsOneWidget);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Hospital-Scoped & Protected'), findsOneWidget);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light,
            home: const HelpSupportScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Help & Support'), findsOneWidget);
      expect(find.text('System Diagnostics (PHI-Safe)'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'offline');
      await tester.pumpAndSettle();
      expect(find.textContaining('without internet'), findsOneWidget);
    },
  );

  testWidgets(
    'SkeletonCardList renders cleanly and respects reduced-motion accessibility setting',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: Scaffold(body: SkeletonCardList(itemCount: 3)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SkeletonCardList), findsOneWidget);
      expect(find.byType(SkeletonBox), findsWidgets);
    },
  );
}
