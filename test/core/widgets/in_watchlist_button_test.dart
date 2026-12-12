import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/theme/app_theme.dart';
import 'package:popverse/core/widgets/in_watchlist_button.dart';

void main() {
  Future<void> pump(WidgetTester tester, {required VoidCallback onPressed, String? label}) {
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme(),
        home: Scaffold(
          body: label == null
              ? InWatchlistButton(onPressed: onPressed)
              : InWatchlistButton(onPressed: onPressed, label: label),
        ),
      ),
    );
  }

  testWidgets('shows the in-list state with a check and opens options on tap', (
    tester,
  ) async {
    var taps = 0;
    await pump(tester, onPressed: () => taps++);

    expect(find.text('In watchlist'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);

    await tester.tap(find.byType(InWatchlistButton));
    expect(taps, 1);
  });

  testWidgets('announces state and what a tap does, with a 48 dp target', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester, onPressed: () {}, label: 'In watchlist · Paused');

    expect(
      find.bySemanticsLabel('In watchlist · Paused. Opens watchlist options'),
      findsOneWidget,
    );
    expect(tester.getSize(find.byType(OutlinedButton)).height, greaterThanOrEqualTo(48));
    handle.dispose();
  });
}
