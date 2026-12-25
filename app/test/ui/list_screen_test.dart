import 'package:app/ui/delete_confirmation_dialog.dart';
import 'package:app/ui/list_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a rebuilt list deletes and reloads from its original data source', (tester) async {
    final original = ['A', 'B'];
    final replacement = ['A', 'C'];

    await tester.pumpWidget(_screen(original));
    await tester.pumpAndSettle();
    await tester.pumpWidget(_screen(replacement));
    await tester.pumpAndSettle();

    await tester.tap(find.text('A'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(DeleteConfirmationDialog.deleteButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('A'), findsNothing);
    expect(find.text('B'), findsOneWidget);
    expect(replacement, ['A', 'C']);
  });
}

Widget _screen(List<String> items) => MaterialApp(
  home: ListScreen<String>(
    appBar: AppBar(title: const Text('Items')),
    fetch: () async => items,
    delete: (id) async {
      items.remove(id);
    },
    loadingIndicatorKey: const ValueKey('loading'),
    errorTextKey: const ValueKey('error'),
    retryButtonKey: const ValueKey('retry'),
    emptyTextKey: const ValueKey('empty'),
    deleteErrorSnackBarKey: const ValueKey('delete-error'),
    addButtonKey: const ValueKey('add'),
    errorMessage: 'Could not load items',
    emptyMessage: 'No items yet',
    addLabel: 'Add item',
    addScreen: () => const SizedBox(),
    itemBuilder: (item, actions) => TextButton(
      onPressed: () => actions.confirmDelete(item, title: 'Delete item?', message: item),
      child: Text(item),
    ),
  ),
);
