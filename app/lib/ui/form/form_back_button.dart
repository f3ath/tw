import 'package:app/ui/form/form_submission_controller.dart';
import 'package:material_ui/material_ui.dart';

class const FormBackButton({super.key, required final FormSubmissionController submission})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BackButton(
    onPressed: () {
      // Save and Back can both arrive before Form.canPop rebuilds.
      if (!submission.isSubmitting) Navigator.of(context).maybePop();
    },
  );
}
