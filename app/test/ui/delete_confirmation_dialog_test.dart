import 'dart:async';

import 'package:app/ui/confirm_delete_and_refresh.dart';
import 'package:app/ui/delete_confirmation_dialog.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../robots.dart';

void main() {
  testWidgets('confirmed deletion blocks repeat taps and dismissal until it finishes', (
    tester,
  ) async {
    final pending = Completer<void>();
    var deletes = 0;
    var refreshes = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => confirmDeleteAndRefresh(
              context: context,
              title: 'Delete vehicle?',
              message: 'Delete "Truck"? This cannot be undone.',
              delete: () {
                deletes++;
                return pending.future;
              },
              refresh: () async {
                refreshes++;
              },
              errorSnackBarKey: const ValueKey('error'),
            ),
            child: const Text('Open dialog'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open dialog'));
    await tester.pumpAndSettle();
    final robot = TestRobot(tester);
    const delete = DeleteConfirmationDialog.deleteButtonKey;
    await robot.tapAlertDialogButton(delete, pump: .frame);
    expect(find.text('Deleting…'), findsOneWidget);
    await robot.tapAlertDialogButton(delete, pump: .frame);
    await robot.tapAlertDialogButton(DeleteConfirmationDialog.cancelButtonKey, pump: .frame);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    expect(find.text('Deleting…'), findsOneWidget);
    expect(deletes, 1);
    expect(refreshes, 0);
    pending.complete();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(refreshes, 1);
  });
}
