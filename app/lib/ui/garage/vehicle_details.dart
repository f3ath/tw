import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:material_ui/material_ui.dart';

class const VehicleDetails({
  super.key,
  required final String details,
  required final ValueChanged<Uri> onOpenLink,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (details.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: MarkdownBody(
        data: details,
        styleSheet: _styles(Theme.of(context)),
        fitContent: false,
        imageBuilder: (_, _, alt) => alt == null ? const SizedBox.shrink() : Text(alt),
        onTapLink: (_, href, _) => _openWebLink(href),
      ),
    );
  }

  // The renderer reads Flutter's Material theme, while the app uses material_ui.
  static MarkdownStyleSheet _styles(ThemeData theme) {
    final text = theme.textTheme;
    return MarkdownStyleSheet(
      p: text.bodyMedium,
      listBullet: text.bodyMedium,
      h1: text.headlineSmall,
      h2: text.titleLarge,
      h3: text.titleMedium,
      h4: text.titleSmall,
      h5: text.titleSmall,
      h6: text.titleSmall,
      a: TextStyle(color: theme.colorScheme.primary, decoration: TextDecoration.underline),
    );
  }

  void _openWebLink(String? href) {
    if (href == null) return;
    final uri = Uri.tryParse(href);
    if (uri == null || uri.host.isEmpty) return;
    if (uri.scheme == 'https' || uri.scheme == 'http') onOpenLink(uri);
  }
}
