import 'package:app/ui/form/form_submission_controller.dart';
import 'package:material_ui/material_ui.dart';

class const DeleteConfirmationDialog({
  super.key,
  required final String title,
  required final String message,
  required final Future<void> Function() delete,
}) extends StatefulWidget {
  static const confirmationKey = ValueKey('delete-confirmation');
  static const cancelButtonKey = ValueKey('delete-confirmation-cancel');
  static const deleteButtonKey = ValueKey('delete-confirmation-delete');

  @override
  State<DeleteConfirmationDialog> createState() => _DeleteConfirmationDialogState();
}

class _DeleteConfirmationDialogState extends State<DeleteConfirmationDialog> {
  final _submission = FormSubmissionController();

  @override
  void dispose() {
    _submission.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    final result = await _submission.submit<void>(widget.delete);
    if (!mounted || result is SubmissionIgnored<void>) return;
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _submission,
    builder: (context, _) {
      final busy = _submission.isSubmitting;
      return PopScope<SubmissionResult<void>>(
        canPop: !busy,
        child: AlertDialog(
          title: Text(widget.title),
          content: Text(widget.message),
          actions: [
            TextButton(
              key: DeleteConfirmationDialog.cancelButtonKey,
              onPressed: busy ? null : () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              key: DeleteConfirmationDialog.deleteButtonKey,
              onPressed: busy ? null : _delete,
              child: Semantics(liveRegion: busy, child: Text(busy ? 'Deleting…' : 'Delete')),
            ),
          ],
        ),
      );
    },
  );
}
