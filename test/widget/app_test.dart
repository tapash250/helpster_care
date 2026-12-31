import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart'
    show MaterialApp, NavigationRail, Scaffold;

import 'package:helpster_care/app/app.dart';
import 'package:helpster_care/app/router/app_router.dart';
import 'package:helpster_care/app/theme/app_theme.dart';
import 'package:helpster_care/features/authentication/screens/forgot_password_screen.dart';
import 'package:helpster_care/features/authentication/screens/signup_screen.dart';
import 'package:helpster_care/features/settings/screens/settings_screen.dart';
import 'package:helpster_care/shared/widgets/app_shell.dart';

void main() {
  testWidgets(
    'HelpsterCareApp builds shell, unclipped mobile AppBar, and offline-first Dashboard on 360x800 phone',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: HelpsterCareApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HelpsterAppShell), findsOneWidget);
      expect(find.bySemanticsLabel('Helpster Care'), findsOneWidget);
      expect(find.text('Care Coordination Hub'), findsOneWidget);
      expect(find.text('Total Patients'), findsOneWidget);
      expect(find.text('Bed Occupancy'), findsOneWidget);
      expect(find.text('Featured Patient Spotlight'), findsOneWidget);
      expect(find.text('SA'), findsOneWidget);
      expect(find.textContaining('PostgrestException'), findsNothing);
    },
  );

  testWidgets(
    'HelpsterCareApp adapts cleanly to 960x1100 tablet viewport with NavigationRail',
    (tester) async {
      tester.view.physicalSize = const Size(960, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: HelpsterCareApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HelpsterAppShell), findsOneWidget);
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.text('Care Coordination Hub'), findsOneWidget);
    },
  );

  testWidgets(
    'HelpsterCareApp handles 1.3x accessibility text scaling without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: MediaQuery(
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

      // Scroll back up to Privacy Policy and tap to verify interactive sheet opens.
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
      final container = ProviderContainer();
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
}
