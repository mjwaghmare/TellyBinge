import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/theme/app_theme.dart';
import 'package:popverse/features/movies/presentation/widgets/movie_progress_card_body.dart';
import 'package:popverse/features/profile/presentation/widgets/profile_stats_widgets.dart';

void main() {
  Widget host(Widget child) => MaterialApp(
        theme: AppTheme.darkTheme(),
        home: Scaffold(body: SingleChildScrollView(child: child)),
      );

  testWidgets('heatmap month lays out every day after the leading blanks', (tester) async {
    // 1 March 2026 is a Sunday, so no leading blanks; March has 31 days.
    final month = DateTime(2026, 3);
    expect(HeatmapMonthPage.leadingSlots(month), 0);
    expect(HeatmapMonthPage.totalSlots(month), 31);
    // 1 December 2026 is a Tuesday: two blanks (Sun, Mon).
    expect(HeatmapMonthPage.leadingSlots(DateTime(2026, 12)), 2);

    await tester.pumpWidget(host(HeatmapMonthPage(
      month: month,
      counts: {DateTime(2026, 3, 5): 3},
      isMovies: false,
    )));

    expect(find.text('EPISODES WATCHED'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('31'), findsOneWidget);
    expect(find.byType(Tooltip), findsNWidgets(31));
  });

  testWidgets('heatmap shows the loading widget instead of the grid', (tester) async {
    await tester.pumpWidget(host(HeatmapMonthPage(
      month: DateTime(2026, 3),
      counts: const {},
      isMovies: true,
      loading: const Text('loading'),
    )));

    expect(find.text('MOVIES WATCHED'), findsOneWidget);
    expect(find.text('loading'), findsOneWidget);
    expect(find.byType(Tooltip), findsNothing);
  });

  testWidgets('stat column shows count, label and time', (tester) async {
    await tester.pumpWidget(host(const ProfileStatColumn(
      icon: Icon(Icons.tv_rounded),
      count: '42',
      label: 'Episodes watched',
      timeSpent: '1d 4h',
    )));

    expect(find.text('Episodes watched'), findsOneWidget);
    expect(find.text('1d 4h'), findsOneWidget);
    expect(find.text('0m'), findsNothing);
  });

  testWidgets('movie card body shows the formatted details', (tester) async {
    await tester.pumpWidget(host(const SizedBox(
      width: 390,
      child: MovieProgressCardBody(
        title: 'Inception',
        voteAverage: 8.4,
        runtimeLabel: '2h 28m',
        releaseLabel: '16 Jul 2010',
        genres: 'Action, Sci-Fi',
      ),
    )));

    expect(find.text('Inception'), findsOneWidget);
    expect(find.text('8.4'), findsOneWidget);
    expect(find.text('2h 28m'), findsOneWidget);
    expect(find.text('16 Jul 2010'), findsOneWidget);
    expect(find.text('Action, Sci-Fi'), findsOneWidget);
    expect(find.byIcon(Icons.movie_outlined), findsOneWidget);
  });

  testWidgets('each day says its date and count', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(host(HeatmapMonthPage(
      month: DateTime(2026, 12),
      counts: {DateTime(2026, 12, 5): 3, DateTime(2026, 12, 16): 1},
      isMovies: false,
      today: DateTime(2026, 12, 16, 21, 30),
    )));

    expect(find.bySemanticsLabel('5 December 2026, 3 episodes watched'), findsOneWidget);
    expect(find.bySemanticsLabel('6 December 2026, no episodes watched'), findsOneWidget);
    expect(find.bySemanticsLabel('Today, 16 December 2026, 1 episode watched'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('days to come are only a number; today is outlined', (tester) async {
    await tester.pumpWidget(host(HeatmapMonthPage(
      month: DateTime(2026, 12),
      counts: const {},
      isMovies: true,
      today: DateTime(2026, 12, 16, 21, 30),
    )));

    expect(find.text('31'), findsOneWidget);
    expect(find.byType(Tooltip), findsNWidgets(16));
    expect(
      find.ancestor(of: find.text('17'), matching: find.byType(Tooltip)),
      findsNothing,
    );
    final outlined = tester
        .widgetList<Container>(find.byType(Container))
        .where((c) => c.foregroundDecoration != null);
    expect(outlined, hasLength(1));
    expect(find.descendant(of: find.byWidget(outlined.single), matching: find.text('16')), findsOneWidget);
  });

  testWidgets('activity shades and their numbers stand out', (tester) async {
    double ratio(Color a, Color b) {
      final x = a.computeLuminance() + 0.05, y = b.computeLuminance() + 0.05;
      return x > y ? x / y : y / x;
    }

    for (final theme in [AppTheme.darkTheme(), AppTheme.lightTheme()]) {
      await tester.pumpWidget(MaterialApp(
        theme: theme,
        home: Scaffold(
          body: HeatmapMonthPage(
            month: DateTime(2026, 3),
            counts: {for (int d = 2; d <= 5; d++) DateTime(2026, 3, d): d - 1},
            isMovies: false,
            today: DateTime(2026, 12),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      Color? previous;
      for (int day = 1; day <= 5; day++) {
        final cell = tester.widget<Container>(
          find.ancestor(of: find.text('$day'), matching: find.byType(Container)).first,
        );
        final color = (cell.decoration! as BoxDecoration).color!;
        final text = tester.widget<Text>(find.text('$day')).style!.color!;
        expect(ratio(color, text), greaterThan(4.5), reason: 'number on day $day');
        if (previous != null) {
          expect(ratio(color, previous), greaterThan(1.4), reason: 'day $day against the shade before');
        }
        previous = color;
      }
    }
  });

  testWidgets('calendar header fits narrow phones and large text', (tester) async {
    for (final (width, scale) in [(328.0, 1.0), (288.0, 1.0), (328.0, 1.3), (288.0, 2.0)]) {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme(),
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: Scaffold(
            body: Center(
              child: SizedBox(
                width: width,
                child: HeatmapMonthHeader(month: DateTime(2026, 9), hasPrevious: true, hasNext: true),
              ),
            ),
          ),
        ),
      ));
      expect(tester.takeException(), isNull, reason: '$width wide at $scale');
    }
  });

  testWidgets('stat column reads as one sentence', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(host(ProfileStatColumn(
      icon: const Icon(Icons.tv_rounded),
      count: '7529',
      label: 'Episodes watched',
      timeSpent: '235d 1h 45m',
      isExpanded: false,
      onTap: () {},
    )));

    expect(
      find.bySemanticsLabel('7529 episodes watched, 235 days 1 hour 45 minutes'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('7'), findsNothing);
    handle.dispose();
  });

  test('episode time is an estimate, not a minute count', () {
    expect(estimatedEpisodeTime(0), '0m');
    expect(estimatedEpisodeTime(1), '≈ 45 min');
    expect(estimatedEpisodeTime(4), '≈ 3 hours');
    expect(estimatedEpisodeTime(31), '≈ 23 hours');
    expect(estimatedEpisodeTime(32), '≈ 1 day');
    expect(estimatedEpisodeTime(7529), '≈ 235 days');
  });

  testWidgets('stat columns show where a tap leads', (tester) async {
    final handle = tester.ensureSemantics();
    Future<void> pump({bool? isExpanded, VoidCallback? onTap}) => tester.pumpWidget(host(SizedBox(
          width: 108,
          child: ProfileStatColumn(
            icon: const Icon(Icons.tv_rounded),
            count: '7529',
            label: 'Episodes watched',
            timeSpent: '≈ 235 days',
            isExpanded: isExpanded,
            onTap: onTap,
          ),
        )));

    await pump(isExpanded: false, onTap: () {});
    expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsOneWidget);
    expect(find.bySemanticsLabel('7529 episodes watched, about 235 days'), findsOneWidget);
    await pump(isExpanded: true, onTap: () {});
    expect(find.byIcon(Icons.keyboard_arrow_up_rounded), findsOneWidget);
    await pump(onTap: () {});
    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
    await pump();
    expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
    handle.dispose();
  });
}
