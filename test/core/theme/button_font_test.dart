import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/theme/app_text_styles.dart';
import 'package:popverse/core/theme/app_theme.dart';

void main() {
  for (final (name, theme) in [
    ('dark', AppTheme.darkTheme()),
    ('light', AppTheme.lightTheme()),
  ]) {
    testWidgets('plain button labels use the app font ($name)', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Column(
              children: [
                ElevatedButton(onPressed: () {}, child: const Text('Elevated')),
                TextButton(onPressed: () {}, child: const Text('Text')),
                OutlinedButton(onPressed: () {}, child: const Text('Outlined')),
              ],
            ),
          ),
        ),
      );

      for (final label in ['Elevated', 'Text', 'Outlined']) {
        final style = tester
            .widget<RichText>(
              find.descendant(
                of: find.text(label),
                matching: find.byType(RichText),
              ),
            )
            .text
            .style;
        expect(style?.fontFamily, AppTextStyles.fontFamily, reason: label);
      }
    });
  }
}
