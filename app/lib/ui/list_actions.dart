import 'package:app/ui/delete_confirmation_dialog.dart';
import 'package:material_ui/material_ui.dart';

class const ListActions({
  required final BuildContext context,
  required final Future<void> Function(String) _delete,
  required final Future<void> Function() reload,
  required final Key _errorSnackBarKey,
}) {
  Future<void> open(Widget screen) async {
    await Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => screen));
    if (context.mounted) await reload();
  }

  Future<void> confirmDelete(String id, {required String title, required String message}) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => DeleteConfirmationDialog(
        key: DeleteConfirmationDialog.confirmationKey,
        title: title,
        message: message,
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await _delete(id);
    } on Exception {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              key: _errorSnackBarKey,
              content: const Text('Could not confirm deletion. Refreshing...'),
            ),
          );
      }
    }
    if (context.mounted) await reload();
  }
}
