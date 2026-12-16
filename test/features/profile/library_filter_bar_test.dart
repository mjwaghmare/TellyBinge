import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/theme/app_theme.dart';
import 'package:popverse/features/profile/presentation/widgets/library_filter_bar.dart';

void main() {
  late int opened;
  late int cleared;

  setUp(() => opened = cleared = 0);

  Future<void> pump(
    WidgetTester tester, {
    String progress = 'All',
    String sort = 'Last added',
    double textScale = 1,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme(),
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Scaffold(
          body: SizedBox(
            width: 320,
            child: LibraryFilterBar(
              progress: progress,
              sort: sort,
              onTap: () => opened++,
              onClear: () => cleared++,
            ),
          ),
        ),
      ),
    ),
  );

  testWidgets('shows the current choice and opens the sheet', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester);
    expect(find.text('All • Last added'), findsOneWidget);
    expect(find.byTooltip('Clear filters'), findsNothing);
    expect(
      find.bySemanticsLabel('Filter and sort: All, Last added'),
      findsOneWidget,
    );

    await tester.tap(find.byType(LibraryFilterBar));
    expect((opened, cleared), (1, 0));
    handle.dispose();
  });

  testWidgets('a changed filter or sort can be cleared', (tester) async {
    for (final (progress, sort) in [
      ('Finished', 'Last added'),
      ('All', 'Alphabetical'),
    ]) {
      await pump(tester, progress: progress, sort: sort);
      await tester.tap(find.byTooltip('Clear filters'));
    }
    expect((opened, cleared), (0, 2));
  });

  testWidgets('fits a small phone with large text', (tester) async {
    await pump(
      tester,
      progress: "Haven't started",
      sort: 'Last watched',
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
  });
}
