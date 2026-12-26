import 'package:app/app/app_dependencies.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:material_ui/material_ui.dart';

class const MarkdownText({
  super.key,
  required final String text,
  final Future<bool> Function(Uri)? openLink,
  final EdgeInsets padding = EdgeInsets.zero,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (text.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: padding,
      child: MarkdownBody(
        data: text,
        styleSheet: _styles(Theme.of(context)),
        fitContent: false,
        imageBuilder: (_, _, alt) => alt == null ? const SizedBox.shrink() : Text(alt),
        onTapLink: (_, href, _) => _openWebLink(context, href),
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

  Future<void> _openWebLink(BuildContext context, String? href) async {
    if (href == null) return;
    final uri = Uri.tryParse(href);
    if (uri == null || uri.host.isEmpty) return;
    if (uri.scheme != 'https' && uri.scheme != 'http') return;
    final open = openLink ?? AppDependencies.read(context).openLink;
    final opened = await open(uri);
    if (opened || !context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Could not open link.')));
  }
}
