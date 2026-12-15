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
}
