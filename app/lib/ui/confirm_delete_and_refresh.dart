import 'package:app/ui/delete_confirmation_dialog.dart';
import 'package:app/ui/form/form_submission_controller.dart';
import 'package:material_ui/material_ui.dart';

Future<void> confirmDeleteAndRefresh({
  required BuildContext context,
  required String title,
  required String message,
  required Future<void> Function() delete,
  required Future<void> Function() refresh,
  required Key errorSnackBarKey,
}) async {
  final result = await showDialog<SubmissionResult<void>>(
    context: context,
    builder: (_) => DeleteConfirmationDialog(
      key: DeleteConfirmationDialog.confirmationKey,
      title: title,
      message: message,
      delete: delete,
    ),
  );
  if (!context.mounted || result == null) return;
  if (result is SubmissionFailure<void>) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          key: errorSnackBarKey,
          content: const Text('Could not confirm deletion. Refreshing...'),
        ),
      );
  }
  await refresh();
}
