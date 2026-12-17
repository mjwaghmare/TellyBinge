import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/theme/app_theme.dart';
import 'package:popverse/core/widgets/animated_check_button.dart';
import 'package:popverse/core/widgets/status_badge.dart';
import 'package:popverse/core/widgets/ticket_card.dart';

void main() {
  // The real font: whether text fits depends on its size.
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final loader = FontLoader('PlusJakartaSans');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      loader.addFont(
        rootBundle.load('assets/fonts/PlusJakartaSans-$weight.ttf'),
      );
    }
    await loader.load();
  });

  Future<void> pump(
    WidgetTester tester, {
    String? badge,
    double textScale = 1.0,
    bool light = false,
    bool tearing = false,
    bool reduced = false,
    Widget? stub,
    VoidCallback? onTap,
    VoidCallback? onCheck,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: light ? AppTheme.lightTheme() : AppTheme.darkTheme(),
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(360, 780),
            textScaler: TextScaler.linear(textScale),
            disableAnimations: reduced,
          ),
          child: Scaffold(
            body: Center(
              child: SizedBox(
                width: 360,
                child: TicketCard(
                  imageUrl: '',
                  title: 'The Remarkably Long Title of a Television Show',
                  badgeLabel: badge,
                  isTearing: tearing,
                  lines: const [
                    TicketLine('The One Where Everything Happens'),
                    TicketLine('+3 more to watch', strong: true),
                  ],
                  stub:
                      stub ??
                      TicketStubFact.episode(
                        'S01 | E21',
                        action: AnimatedCheckButton(
                          isWatched: false,
                          size: 36,
                          onTap: onCheck ?? () {},
                        ),
                      ),
                  onTap: onTap,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  double stubOpacity(WidgetTester tester) => tester
      .widgetList<Opacity>(
        find.ancestor(
          of: find.byType(TicketStubFact),
          matching: find.byType(Opacity),
        ),
      )
      .map((o) => o.opacity)
      .reduce(math.min);

  testWidgets('shows the title, its lines and the episode on the stub', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pump(tester);
    expect(find.text('S01'), findsOneWidget);
    expect(find.text('E21'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Season 1 episode 21')), findsWidgets);
    expect(find.text('+3 more to watch'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('at most one badge, and none when no label is given', (
    tester,
  ) async {
    await pump(tester, badge: 'Premiere');
    expect(find.byType(StatusBadge), findsOneWidget);
    await pump(tester);
    expect(find.byType(StatusBadge), findsNothing);
  });

  for (final light in [false, true]) {
    testWidgets(
      'grows with 2x system font instead of overflowing (light: $light)',
      (tester) async {
        await pump(tester, light: light);
        final normal = tester.getSize(find.byType(TicketCard)).height;
        await pump(tester, badge: 'Premiere', textScale: 2, light: light);
        expect(tester.takeException(), isNull);
        expect(
          tester.getSize(find.byType(TicketCard)).height,
          greaterThan(normal),
        );
      },
    );
  }

  testWidgets('the check and the card take separate taps', (tester) async {
    var opened = 0, checked = 0;
    await pump(tester, onTap: () => opened++, onCheck: () => checked++);
    await tester.tap(find.byType(AnimatedCheckButton));
    await tester.pumpAndSettle();
    expect((opened, checked), (0, 1));
    await tester.tap(find.text('+3 more to watch'));
    expect((opened, checked), (1, 1));
  });

  testWidgets('the stub tears off, ignores taps, then returns', (tester) async {
    var checked = 0;
    await pump(tester);
    expect(stubOpacity(tester), 1);

    await pump(tester, tearing: true, onCheck: () => checked++);
    await tester.tap(find.byType(AnimatedCheckButton), warnIfMissed: false);
    expect(checked, 0);
    await tester.pump(TicketCard.tearDuration);
    await tester.pump();
    expect(stubOpacity(tester), 0);

    await pump(tester);
    await tester.pumpAndSettle();
    expect(stubOpacity(tester), 1);
  });

  testWidgets('with reduced motion the stub fades without moving', (
    tester,
  ) async {
    await pump(tester, reduced: true);
    final before = tester.getCenter(find.byType(TicketStubFact));
    await pump(tester, reduced: true, tearing: true);
    await tester.pump(const Duration(milliseconds: 400));
    expect(stubOpacity(tester), lessThan(1));
    expect(tester.getCenter(find.byType(TicketStubFact)), before);
    await tester.pumpAndSettle();
  });

  for (final reduced in [false, true]) {
    testWidgets(
      'the tear is felt, ending in one bump (reduced motion: $reduced)',
      (tester) async {
        final felt = <Object?>[];
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async {
            if (call.method == 'HapticFeedback.vibrate') {
              felt.add(call.arguments);
            }
            return null;
          },
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null),
        );
        const tick = 'HapticFeedbackType.selectionClick';
        const bump = 'HapticFeedbackType.mediumImpact';
        final once = [
          if (!reduced) ...[tick, tick, tick],
          bump,
        ];

        // Twice: the next episode on the same card is felt again.
        for (var round = 0; round < 2; round++) {
          felt.clear();
          await pump(tester, reduced: reduced);
          await tester.pumpAndSettle();
          expect(felt, isEmpty);
          await pump(tester, reduced: reduced, tearing: true);
          await tester.pumpAndSettle(const Duration(milliseconds: 16));
          expect(felt, once);
        }
      },
    );
  }

  testWidgets('countdown says days, one day, and no date', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, stub: const TicketStubCountdown(daysLeft: 6));
    expect(find.text('DAYS'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Airs in 6 days')), findsWidgets);
    await pump(tester, stub: const TicketStubCountdown(daysLeft: 1));
    expect(find.text('DAY'), findsOneWidget);
    await pump(tester, stub: const TicketStubCountdown(daysLeft: null));
    expect(find.text('TBA'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Date not announced')), findsWidgets);
    semantics.dispose();
  });
}
