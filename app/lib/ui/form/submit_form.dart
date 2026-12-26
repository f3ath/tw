import 'package:app/app/create_conflict.dart';
import 'package:app/ui/form/form_submission_controller.dart';
import 'package:material_ui/material_ui.dart';

Future<void> submitForm<T>({
  required BuildContext context,
  required FormState form,
  required FormSubmissionController submission,
  required Future<T> Function() persist,
  required Key errorSnackBarKey,
  required String conflictMessage,
  SnackBarAction? conflictAction,
}) async {
  if (submission.isSubmitting || !form.validate()) return;
  form.save();

  final result = await submission.submit(persist);
  if (!context.mounted || ModalRoute.of(context)?.isCurrent != true) return;
  switch (result) {
    case SubmissionSuccess(:final value):
      Navigator.of(context).pop<T>(value);
    case SubmissionFailure(:final error):
      final conflict = error is CreateConflict;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            key: errorSnackBarKey,
            content: Text(conflict ? conflictMessage : 'Save failed. Please try again.'),
            action: conflict ? conflictAction : null,
          ),
        );
    case SubmissionIgnored():
      return;
  }
}
