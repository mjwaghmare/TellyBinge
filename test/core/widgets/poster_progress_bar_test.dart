import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/theme/app_theme.dart';
import 'package:popverse/core/widgets/poster_progress_bar.dart';

void main() {
  for (final (name, theme) in [
    ('light', AppTheme.lightTheme()),
    ('dark', AppTheme.darkTheme()),
  ]) {
    testWidgets('is white on a dark backing in $name mode', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const Center(
            child: SizedBox(width: 100, child: PosterProgressBar(value: 2)),
          ),
        ),
      );
      final bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(bar.value, 1.0);
      expect(bar.valueColor!.value, Colors.white);
      final backing = tester.widget<Container>(
        find.descendant(
          of: find.byType(PosterProgressBar),
          matching: find.byType(Container),
        ).first,
      );
      expect(
        (backing.decoration! as BoxDecoration).color!.computeLuminance(),
        lessThan(0.05),
      );
      expect(
        tester.getSize(find.byType(PosterProgressBar)).height,
        PosterProgressBar.height,
      );
    });
  }
}
