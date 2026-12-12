import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/theme/app_theme.dart';
import 'package:popverse/core/widgets/status_badge.dart';
import 'package:popverse/features/dashboard/presentation/widgets/episode_card_layout.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    String? badge,
    double textScale = 1.0,
    String? schedule,
    String title = 'The Remarkably Long Title of a Television Show',
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme(),
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(360, 780),
            textScaler: TextScaler.linear(textScale),
          ),
          child: Scaffold(
            body: ListView(
              children: [
                EpisodeCardLayout(
                  imageUrl: '',
                  imageWidth: 100,
                  showTitle: title,
                  episodeCode: 'S01 | E21',
                  extraCount: '+3',
                  episodeTitle: 'The One Where Everything Happens',
                  badgeLabel: badge,
                  scheduleLine: schedule,
                  trailing: const SizedBox(width: 48, height: 48),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'show title leads: as written, up to 2 lines, larger than the code',
    (tester) async {
      await pump(tester);

      final title = tester.widget<Text>(
        find.text('The Remarkably Long Title of a Television Show'),
      );
      expect(title.maxLines, 2);

      final meta = tester.widget<Text>(find.byType(Text).at(1));
      expect(
        meta.textSpan!.toPlainText(),
        'S01 | E21 +3  ·  The One Where Everything Happens',
      );
      expect(title.style!.fontSize, greaterThan(meta.style!.fontSize!));
    },
  );

  testWidgets('at most one badge, and none when no label is given', (
    tester,
  ) async {
    await pump(tester, badge: 'Premiere');
    expect(find.byType(StatusBadge), findsOneWidget);
    expect(find.text('PREMIERE'), findsOneWidget);

    await pump(tester);
    expect(find.byType(StatusBadge), findsNothing);
  });

  testWidgets('grows with 2x system font instead of overflowing', (
    tester,
  ) async {
    await pump(tester, badge: 'New', textScale: 2.0);
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(EpisodeCardLayout)).height,
      greaterThan(EpisodeCardLayout.minHeight),
    );
  });

  testWidgets('schedule line shows when given and is absent otherwise', (
    tester,
  ) async {
    await pump(tester, schedule: 'Fri 18 Dec  ·  Apple TV');
    expect(find.text('Fri 18 Dec  ·  Apple TV'), findsOneWidget);
    expect(find.byIcon(Icons.event_outlined), findsOneWidget);

    await pump(tester);
    expect(find.byIcon(Icons.event_outlined), findsNothing);
  });

  testWidgets('schedule line fits at 2x text scale', (tester) async {
    await pump(
      tester,
      schedule: 'Fri 18 Dec  ·  Apple TV',
      badge: 'Premiere',
      textScale: 2.0,
    );
    expect(tester.takeException(), isNull);
  });
}
