import 'dart:ui' show CheckedState;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/features/profile/presentation/widgets/library_sort_sheet.dart';
import 'package:popverse/features/profile/presentation/widgets/library_status_chips.dart';

void main() {
  ({String sort, String progress})? picked;

  Future<void> openSheet(
    WidgetTester tester, {
    String selectedSort = 'Last added',
    String selectedProgress = 'Watching',
  }) async {
    picked = null;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                picked = await LibrarySortSheet.show(
                  context,
                  selectedSort: selectedSort,
                  selectedProgress: selectedProgress,
                  defaultProgress: 'Watching',
                  progressOptions: libraryShowStatuses,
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

  testWidgets('renders Sort and filter, sort chips, progress options, and actions', (tester) async {
    await openSheet(tester);

    expect(find.text('Sort and filter'), findsOneWidget);
    expect(find.text('Sort by'), findsOneWidget);
    expect(find.text('Last added'), findsOneWidget);
    expect(find.text('A to Z'), findsOneWidget);
    expect(find.text('Last watched'), findsOneWidget);
    expect(find.text('Progress'), findsOneWidget);
    for (final status in libraryShowStatuses) {
      expect(find.text(status), findsOneWidget);
    }
    expect(find.text('Reset'), findsOneWidget);
    expect(find.text('Apply'), findsOneWidget);
  });

  testWidgets('selecting sort and progress and tapping Apply returns both', (tester) async {
    await openSheet(tester);

    await tester.tap(find.text('A to Z'));
    await tester.ensureVisible(find.text('Finished'));
    await tester.tap(find.text('Finished'));
    await tester.pump();
    await tester.ensureVisible(find.text('Apply'));
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    expect(picked, (sort: 'Alphabetical', progress: 'Finished'));
    expect(find.byType(LibrarySortSheet), findsNothing);
  });

  testWidgets('Reset restores defaults before Apply', (tester) async {
    await openSheet(tester, selectedSort: 'Last watched', selectedProgress: 'Finished');

    await tester.ensureVisible(find.text('Reset'));
    await tester.tap(find.text('Reset'));
    await tester.pump();
    await tester.ensureVisible(find.text('Apply'));
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    expect(picked, (sort: 'Last added', progress: 'Watching'));
  });

  testWidgets('progress options are a radio group; the current one is checked', (tester) async {
    final handle = tester.ensureSemantics();
    await openSheet(tester, selectedProgress: 'Up to date');

    final current = tester.getSemantics(find.text('Up to date')).getSemanticsData();
    expect(current.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
    expect(current.flagsCollection.isChecked, CheckedState.isTrue);
    final other = tester.getSemantics(find.text('Finished')).getSemanticsData();
    expect(other.flagsCollection.isChecked, CheckedState.isFalse);
    handle.dispose();
  });
}
