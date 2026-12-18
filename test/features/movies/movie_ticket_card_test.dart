import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/theme/app_theme.dart';
import 'package:popverse/core/widgets/animated_check_button.dart';
import 'package:popverse/core/widgets/ticket_card.dart';
import 'package:popverse/features/movies/presentation/widgets/movie_ticket_card.dart';

void main() {
  Widget host(Widget card) => MaterialApp(
    theme: AppTheme.darkTheme(),
    home: Scaffold(body: ListView(children: [card])),
  );

  testWidgets('poster fills the card when the text makes it taller', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      host(
        const MovieTicketCard(
          title: 'Golmaal 5',
          poster: 'assets/images/posters/avatar.webp',
          voteAverage: 7.5,
          runtimeLabel: '2h 30m',
          releaseLabel: '2027',
          genres: 'Comedy, Adventure',
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    final card = tester.getSize(find.byType(IntrinsicHeight));
    expect(card.height, greaterThan(TicketCard.minHeight));
    expect(
      tester.getSize(find.byType(Image)),
      Size(TicketCard.largeTextPosterWidth, card.height),
    );
  });

  testWidgets('an unknown running time leaves only the check', (tester) async {
    await tester.pumpWidget(host(const MovieTicketCard(title: 'Dune')));
    expect(find.text('RUNTIME'), findsNothing);
    expect(find.byType(AnimatedCheckButton), findsOneWidget);
  });

  testWidgets('an upcoming movie counts down and has no check', (tester) async {
    await tester.pumpWidget(
      host(const MovieTicketCard.upcoming(title: 'Dune', daysLeft: 6)),
    );
    expect(find.text('6'), findsOneWidget);
    expect(find.byType(AnimatedCheckButton), findsNothing);
  });
}
