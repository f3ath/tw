import 'package:material_ui/material_ui.dart';

class AddIconButton extends StatelessWidget {
  const new operation({super.key, required this.onPressed})
    : _icon = Icons.build_outlined,
      _tooltip = 'New Operation';

  const new schedule({super.key, required this.onPressed})
    : _icon = Icons.event_repeat,
      _tooltip = 'New Schedule';

  const new service({super.key, required this.onPressed})
    : _icon = Icons.build_outlined,
      _tooltip = 'Log Service';

  final VoidCallback onPressed;
  final IconData _icon;
  final String _tooltip;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: _tooltip,
    onPressed: onPressed,
    icon: Row(
      mainAxisSize: MainAxisSize.min,
      children: [const Icon(Icons.add, size: 18), Icon(_icon, size: 22)],
    ),
  );
}
