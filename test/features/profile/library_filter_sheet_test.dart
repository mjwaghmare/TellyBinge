import 'dart:ui' show CheckedState, Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/features/profile/presentation/widgets/library_filter_sheet.dart';

void main() {
  Map<String, String>? popped;

  Future<void> openSheet(
    WidgetTester tester,
    Widget Function() sheet, {
    Size size = const Size(390, 844),
    double textScale = 1.0,
  }) async {
    popped = null;
    tester.view.physicalSize = size * tester.view.devicePixelRatio;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                popped = await showModalBottomSheet<Map<String, String>>(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => sheet(),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  LibraryFilterSheet shows({String sort = 'Last added', String progress = 'All'}) =>
      LibraryFilterSheet.shows(initialSort: sort, initialProgress: progress);

  testWidgets('every show option is on screen without scrolling', (tester) async {
    await openSheet(tester, shows);

    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    final applyTop = tester.getTopLeft(find.text('APPLY')).dy;
    for (final option in LibraryFilterSheet.showProgressOptions) {
      final rect = tester.getRect(find.text(option));
      expect(rect.bottom, lessThan(applyTop), reason: '$option is under the buttons');
      expect(rect.bottom, lessThanOrEqualTo(screen.height));
    }
  });

  testWidgets('sheet is no taller than its content', (tester) async {
    await openSheet(tester, () => LibraryFilterSheet.movies(
          initialSort: 'Last added',
          initialProgress: 'All',
        ));

    final sheetHeight = tester.getSize(find.byType(LibraryFilterSheet)).height;
    expect(sheetHeight, lessThan(844 * 0.62),
        reason: 'the old movies sheet was a fixed 62% of the screen');
  });

  testWidgets('with huge fonts the list scrolls inside the max height', (tester) async {
    await openSheet(tester, shows, textScale: 2.0);

    expect(tester.takeException(), isNull);
    final sheetHeight = tester.getSize(find.byType(LibraryFilterSheet)).height;
    expect(sheetHeight, lessThanOrEqualTo(844 * LibraryFilterSheet.maxHeightFactor + 0.5));
    expect(find.text('APPLY'), findsOneWidget);

    // It does not all fit, so the list has to scroll to reach the last row.
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).last)
        .position;
    expect(position.maxScrollExtent, greaterThan(0));
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(find.text('Favorites').hitTestable(), findsOneWidget);
  });

  testWidgets('progress rows are a radio group with checked state', (tester) async {
    final handle = tester.ensureSemantics();
    await openSheet(tester, () => shows(progress: 'Stopped'));

    final stopped = tester.getSemantics(find.text('Stopped'));
    final data = stopped.getSemanticsData();
    expect(data.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
    expect(data.flagsCollection.isChecked, CheckedState.isTrue);
    expect(data.label, 'Stopped');

    final watching = tester.getSemantics(find.text('Watching')).getSemanticsData();
    expect(watching.flagsCollection.isChecked, CheckedState.isFalse);
    expect(watching.hasAction(SemanticsAction.tap), isTrue);
    handle.dispose();
  });

  testWidgets('sort chips read their label once, with selected state', (tester) async {
    final handle = tester.ensureSemantics();
    await openSheet(tester, () => shows(sort: 'LAST WATCHED'));

    expect(find.bySemanticsLabel('Last watched'), findsOneWidget);
    final data = tester
        .getSemantics(find.bySemanticsLabel('Last watched'))
        .getSemanticsData();
    expect(data.label, 'Last watched');
    expect(data.flagsCollection.isSelected, Tristate.isTrue);
    expect(data.hasAction(SemanticsAction.tap), isTrue);

    final alpha = tester
        .getSemantics(find.bySemanticsLabel('Alphabetical'))
        .getSemanticsData();
    expect(alpha.flagsCollection.isSelected, Tristate.isFalse);
    handle.dispose();
  });

  testWidgets('apply returns the picked values the profile page matches on', (tester) async {
    await openSheet(tester, shows);

    await tester.tap(find.text('Alphabetical'));
    await tester.tap(find.text("Haven't started"));
    await tester.pump();
    await tester.tap(find.text('APPLY'));
    await tester.pumpAndSettle();

    expect(popped, {'sort': 'Alphabetical', 'progress': "Haven't started"});
  });

  testWidgets('clear returns the defaults', (tester) async {
    await openSheet(tester, () => LibraryFilterSheet.movies(
          initialSort: 'Last Watched',
          initialProgress: 'Watched',
        ));

    await tester.tap(find.text('CLEAR'));
    await tester.pumpAndSettle();

    expect(popped, {'sort': 'Last added', 'progress': 'All'});
  });

  test('both libraries use one sentence-case sort list', () {
    for (final option in LibraryFilterSheet.librarySortOptions) {
      expect(option.substring(1), option.substring(1).toLowerCase());
    }
  });
}
