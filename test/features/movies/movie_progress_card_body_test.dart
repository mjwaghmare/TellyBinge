import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/features/movies/presentation/widgets/movie_progress_card_body.dart';

void main() {
  testWidgets('poster fills the card when the text makes it taller', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: MovieProgressCardBody(
              title: 'Golmaal 5',
              posterAsset: 'assets/images/posters/dune.webp',
              voteAverage: 7.5,
              runtimeLabel: '2h 30m',
              releaseLabel: '8 Jan 2027',
              genres: 'Comedy, Adventure',
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    final card = tester.getSize(find.byType(MovieProgressCardBody));
    final poster = tester.getSize(find.byType(Image));
    expect(card.height, greaterThan(MovieProgressCardBody.height));
    expect(poster, Size(MovieProgressCardBody.posterWidth, card.height));
  });
}
