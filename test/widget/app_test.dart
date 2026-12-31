import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helpster_care/app/app.dart';
import 'package:helpster_care/shared/widgets/app_shell.dart';

void main() {
  testWidgets(
    'HelpsterCareApp builds shell, unclipped mobile AppBar, and offline-first Dashboard',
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
}
