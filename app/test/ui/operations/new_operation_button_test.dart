import 'package:app/testing/samples.dart' as samples;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'operation_screen_test.dart' show Harness;

void main() {
  testWidgets('New Operation appears as a plus and wrench in the app bar', (tester) async {
    final harness = Harness(vehicle: samples.santaFe, service: samples.santaFeOilService);
    await harness.pumpLoadedScreen(tester);

    final button = find.descendant(
      of: find.byType(AppBar),
      matching: find.byTooltip('New Operation'),
    );
    expect(button, findsOneWidget);
    for (final icon in [Icons.add, Icons.build_outlined]) {
      expect(find.descendant(of: button, matching: find.byIcon(icon)), findsOneWidget);
    }
  });
}
