import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/theme/app_theme.dart';
import 'package:popverse/core/widgets/cast_card.dart';

void main() {
  Future<void> pump(WidgetTester tester, {double textScale = 1.0, VoidCallback? onTap}) {
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme(),
        home: MediaQuery(
          data: MediaQueryData(size: const Size(360, 780), textScaler: TextScaler.linear(textScale)),
          child: Scaffold(
            body: Builder(
              builder: (context) => SizedBox(
                height: CastCard.rowHeight(context),
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    CastCard(
                      imageUrl: '',
                      name: 'Bryan Cranston',
                      role: 'Walter White',
                      onTap: onTap,
                    ),
                    const CastCard(imageUrl: '', name: 'Vince Gilligan', role: 'Director', isCrew: true),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('name and role sit under a 4:5 photo, role keeps its casing', (tester) async {
    await pump(tester);
    expect(find.text('Bryan Cranston'), findsOneWidget);
    expect(find.text('Walter White'), findsOneWidget);
    expect(tester.getSize(find.byType(CastCard).first).width, CastCard.width);
    expect(CastCard.photoHeight / CastCard.width, closeTo(1.25, 0.01));
    final photoBottom = tester.getBottomLeft(find.byIcon(Icons.person).first).dy;
    expect(tester.getTopLeft(find.text('Bryan Cranston')).dy, greaterThan(photoBottom));
  });

  testWidgets('one label for screen readers and tap opens the person', (tester) async {
    var taps = 0;
    await pump(tester, onTap: () => taps++);
    expect(find.bySemanticsLabel('Bryan Cranston, Walter White'), findsOneWidget);
    await tester.tap(find.text('Bryan Cranston'));
    expect(taps, 1);

    // A screen reader's double-tap reaches the same callback.
    final node = tester.getSemantics(
      find.bySemanticsLabel('Bryan Cranston, Walter White'),
    );
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    tester.binding.pipelineOwner.semanticsOwner!.performAction(
      node.id,
      SemanticsAction.tap,
    );
    expect(taps, 2);
  });

  testWidgets('row grows with 2x system font instead of overflowing', (tester) async {
    await pump(tester, textScale: 2.0);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'row measured above the Scaffold, as the detail pages do, still fits',
    (tester) async {
      Widget card(String name, String role) =>
          CastCard(imageUrl: '', name: name, role: role);
      for (final scale in [1.0, 1.3, 2.0]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme(),
            home: MediaQuery(
              data: MediaQueryData(
                size: const Size(360, 780),
                textScaler: TextScaler.linear(scale),
              ),
              // The pages size the row from a context outside the Scaffold,
              // whose inherited text style differs from the card's.
              child: Builder(
                builder: (outer) => Scaffold(
                  body: SizedBox(
                    height: CastCard.rowHeight(outer),
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        card('Bryan Cranston', 'Walter White'),
                        card('अमिताभ बच्चन', 'स्वयं'),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull, reason: 'text scale $scale');
      }
    },
  );
}
