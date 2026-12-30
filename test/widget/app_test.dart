import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helpster_care/app/app.dart';
import 'package:helpster_care/shared/widgets/app_shell.dart';

void main() {
  testWidgets('HelpsterCareApp builds shell and displays official brand logo', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: HelpsterCareApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(HelpsterAppShell), findsOneWidget);
    expect(find.bySemanticsLabel('Helpster Care'), findsOneWidget);
  });
}
