import 'package:material_ui/material_ui.dart';

Future<void> openAndRefresh({
  required BuildContext context,
  required Widget screen,
  required Future<void> Function() refresh,
}) async {
  await Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => screen));
  if (context.mounted) await refresh();
}
