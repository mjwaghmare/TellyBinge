import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/theme/app_theme.dart';
import 'package:popverse/features/show_details/presentation/widgets/season_header_row.dart';

void main() {
  late int toggled;
  late int marked;

  setUp(() => toggled = marked = 0);

  Future<void> pump(
    WidgetTester tester, {
    bool tracked = true,
    bool expanded = false,
    bool complete = false,
    double width = 328,
    double textScale = 1,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme(),
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: width,
              child: SeasonHeaderRow(
                seasonNumber: 1,
                watchedCount: 2,
                episodeCount: 6,
                isExpanded: expanded,
                isComplete: complete,
                onToggle: () => toggled++,
                onMarkTap: tracked ? () => marked++ : null,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  const rowLabel = 'Season 1, 2 of 6 episodes watched';

  void doubleTap(WidgetTester tester, String label) {
    final node = tester.getSemantics(find.bySemanticsLabel(label));
    tester.binding.performSemanticsAction(
      SemanticsActionEvent(
        type: SemanticsAction.tap,
        viewId: tester.view.viewId,
        nodeId: node.id,
      ),
    );
  }

  testWidgets('a screen reader opens the season without marking it', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester);

    doubleTap(tester, rowLabel);
    expect((toggled, marked), (1, 0));

    doubleTap(tester, 'Mark season 1 as watched');
    expect((toggled, marked), (1, 1));
    handle.dispose();
  });

  testWidgets('the row and the tick take their own touches', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Season 1'));
    expect((toggled, marked), (1, 0));
    await tester.tap(find.byIcon(Icons.check_rounded));
    expect((toggled, marked), (1, 1));
    // The tick's touch area is 48 wide, so just outside the circle counts.
    await tester.tapAt(
      tester.getCenter(find.byIcon(Icons.check_rounded)) + const Offset(22, 0),
    );
    expect((toggled, marked), (1, 2));
  });

  testWidgets('a finished season offers to unmark it', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, complete: true, expanded: true);
    expect(
      find.bySemanticsLabel('Mark season 1 as unwatched'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.keyboard_arrow_up), findsOneWidget);
    handle.dispose();
  });

  testWidgets('no tick on an untracked show', (tester) async {
    await pump(tester, tracked: false);
    expect(find.byIcon(Icons.check_rounded), findsNothing);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    await pump(tester, width: 288, textScale: 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the count sits right beside the tick', (tester) async {
    await pump(tester);
    final count = tester.getRect(find.text('2/6'));
    final tick = tester.getCenter(find.byIcon(Icons.check_rounded));
    // 16 to the circle's edge, then a 12 gap.
    expect(tick.dx - count.right, moreOrLessEquals(28));
  });
}
