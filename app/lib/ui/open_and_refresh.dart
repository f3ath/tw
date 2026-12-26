import 'package:material_ui/material_ui.dart';

Future<void> openAndRefresh({
  required BuildContext context,
  required WidgetBuilder builder,
  required Future<void> Function() refresh,
}) async {
  await Navigator.of(context).push<void>(MaterialPageRoute(builder: builder));
  if (context.mounted) await refresh();
}
