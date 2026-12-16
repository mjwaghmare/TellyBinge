import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/theme/app_theme.dart';
import 'package:popverse/core/widgets/app_nav_buttons.dart';
import 'package:popverse/core/widgets/selection_mark.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child, {ThemeData? theme}) =>
      tester.pumpWidget(
        MaterialApp(
          theme: theme ?? AppTheme.darkTheme(),
          home: Scaffold(body: Center(child: child)),
        ),
      );

  testWidgets('back and close are labelled and at least 48 dp', (tester) async {
    for (final (button, label) in const [
      (AppBackButton(), 'Back'),
      (AppBackButton.onImage(), 'Back'),
      (AppCloseButton(), 'Close'),
      (AppCloseButton.onImage(), 'Close'),
      (AppCloseButton(tooltip: 'Dismiss'), 'Dismiss'),
    ]) {
      await pump(tester, button);
      expect(find.byTooltip(label), findsOneWidget);
      final size = tester.getSize(find.byType(IconButton));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
  });

  testWidgets('back pops the route by default', (tester) async {
    await pump(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => const Scaffold(body: AppBackButton()),
            ),
          ),
          child: const Text('open'),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('a disabled close button does nothing', (tester) async {
    var taps = 0;
    await pump(tester, AppCloseButton(enabled: false, onPressed: () => taps++));
    await tester.tap(find.byType(AppCloseButton), warnIfMissed: false);
    expect(taps, 0);
  });

  testWidgets('an AppBar without a leading widget uses the app back icon', (
    tester,
  ) async {
    await pump(tester, const BackButton());
    expect(find.byIcon(AppBackButton.icon), findsOneWidget);
  });

  testWidgets('the selected tick stands out from its fill in both themes', (
    tester,
  ) async {
    for (final theme in [AppTheme.darkTheme(), AppTheme.lightTheme()]) {
      await pump(tester, const SelectionMark(selected: true), theme: theme);
      await tester.pumpAndSettle();

      final tick = tester.widget<Icon>(find.byIcon(Icons.check_rounded)).color!;
      final box = tester.widget<AnimatedContainer>(
        find.byType(AnimatedContainer),
      );
      final fill = (box.decoration! as BoxDecoration).color!;
      final a = tick.computeLuminance() + 0.05;
      final b = fill.computeLuminance() + 0.05;
      expect(a > b ? a / b : b / a, greaterThan(4.5));
    }
  });

  testWidgets('an unselected mark has no tick and keeps its size', (
    tester,
  ) async {
    await pump(
      tester,
      const SelectionMark(selected: false, showUnselected: false),
    );
    expect(find.byIcon(Icons.check_rounded), findsNothing);
    expect(
      tester.getSize(find.byType(SelectionMark)),
      const Size.square(SelectionMark.defaultSize),
    );
  });
}
