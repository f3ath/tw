import 'package:app/app/create_conflict.dart';
import 'package:material_ui/material_ui.dart';

void showSaveError(
  BuildContext context,
  Exception error, {
  required Key key,
  required String conflictMessage,
  SnackBarAction? conflictAction,
}) {
  final conflict = error is CreateConflict;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        key: key,
        content: Text(conflict ? conflictMessage : 'Save failed. Please try again.'),
        action: conflict ? conflictAction : null,
      ),
    );
}
