import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/theme/app_colors.dart';
import 'package:popverse/core/theme/app_theme.dart';
import 'package:popverse/core/utils/rating_format.dart';
import 'package:popverse/core/widgets/rating_label.dart';

void main() {
  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    ThemeData? theme,
    double textScale = 1,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: theme ?? AppTheme.darkTheme(),
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Scaffold(
          body: Center(child: SizedBox(width: 300, child: child)),
        ),
      ),
    ),
  );

  testWidgets('small and poster forms show one decimal', (tester) async {
    for (final label in const [RatingLabel(8), RatingLabel.onPoster(8)]) {
      await pump(tester, label);
      expect(find.text('8.0'), findsOneWidget);
      expect(find.byIcon(Icons.star_rounded), findsOneWidget);
    }
  });

  testWidgets('screen readers hear what the number is', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, const RatingLabel(8.8));
    expect(find.bySemanticsLabel('Rated 8.8 out of 10'), findsOneWidget);
    await pump(tester, const RatingLabel.details(8.8, voteCount: 1234));
    expect(
      find.bySemanticsLabel('Rated 8.8 out of 10, 1.2K ratings'),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('details explain a score that is not shown', (tester) async {
    await pump(tester, const RatingLabel.details(10, voteCount: 2));
    expect(find.text('Not enough ratings yet'), findsOneWidget);
    expect(find.textContaining('10.0'), findsNothing);

    await pump(
      tester,
      const RatingLabel.details(
        8,
        voteCount: 5,
        minVotes: RatingFormat.minEpisodeVotes,
      ),
    );
    expect(find.text('8.0 / 10'), findsOneWidget);
    expect(find.text('(5 ratings)'), findsOneWidget);
  });

  testWidgets('star is visible on the page in both themes', (tester) async {
    for (final theme in [AppTheme.darkTheme(), AppTheme.lightTheme()]) {
      await pump(tester, const RatingLabel(8.8), theme: theme);
      await tester.pumpAndSettle();
      final star = tester.widget<Icon>(find.byIcon(Icons.star_rounded)).color!;
      expect(star, isNot(AppColors.gold));
      final a = star.computeLuminance() + 0.05;
      final b = theme.scaffoldBackgroundColor.computeLuminance() + 0.05;
      expect(a > b ? a / b : b / a, greaterThan(4.5));
    }
  });

  testWidgets('details fit with large text', (tester) async {
    await pump(
      tester,
      const RatingLabel.details(8.8, voteCount: 15000),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
  });
}
