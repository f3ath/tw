import 'package:app/ui/markdown_text.dart';
import 'package:app/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('details remain readable on a dark card', (tester) async {
    await pumpDetails(tester, '## Engine\n- Coolant\n\n[Manual](https://example.com)');

    await expectLater(tester, meetsGuideline(textContrastGuideline));
  });

  testWidgets('renders headings and list items without Markdown markers', (tester) async {
    await pumpDetails(tester, '## Engine\n- Oil\n- Coolant');

    expect(find.text('Engine', findRichText: true), findsOneWidget);
    expect(find.text('Oil', findRichText: true), findsOneWidget);
    expect(find.text('Coolant', findRichText: true), findsOneWidget);
  });

  testWidgets('blank details take up no space', (tester) async {
    for (final details in ['', '  \n  ']) {
      await pumpDetails(tester, details);
      expect(tester.getSize(find.byType(MarkdownText)).height, 0);
    }
  });

  testWidgets('forwards only web links on tap', (tester) async {
    final opened = <Uri>[];
    await pumpDetails(
      tester,
      '[Manual](https://example.com/manual)\n\n[Parts](http://example.com/parts)\n\n'
      '[Local](file:///notes)\n\n[Relative](/manual)',
      openLink: (uri) async {
        opened.add(uri);
        return true;
      },
    );

    expect(opened, isEmpty);
    for (final label in ['Manual', 'Parts', 'Local', 'Relative']) {
      await tester.tap(find.text(label, findRichText: true));
    }
    expect(opened, [
      Uri.parse('https://example.com/manual'),
      Uri.parse('http://example.com/parts'),
    ]);
  });

  testWidgets('shows image descriptions without loading images', (tester) async {
    await pumpDetails(tester, '![Diagram](https://example.com/diagram.png)');

    expect(find.text('Diagram'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });
}

Future<void> pumpDetails(
  WidgetTester tester,
  String details, {
  Future<bool> Function(Uri)? openLink,
}) {
  final widget = MarkdownText(text: details, openLink: openLink);
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: Center(child: Card(child: widget)),
      ),
    ),
  );
}
