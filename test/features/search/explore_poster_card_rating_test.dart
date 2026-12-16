import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/features/search/presentation/widgets/explore_poster_card.dart';

void main() {
  Future<void> pumpCard(WidgetTester tester, Map<String, dynamic> item) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 140,
              height: 260,
              child: ExplorePosterCard(item: item, defaultType: 'movie'),
            ),
          ),
        ),
      ),
    );
  }

  Map<String, dynamic> movie({num? average, int? count}) => {
        'id': 7,
        'title': 'Sample Film',
        'release_date': '2024-05-03',
        'vote_average': ?average,
        'vote_count': ?count,
      };

  testWidgets('hides a 10.0 from two votes but keeps the date', (tester) async {
    await pumpCard(tester, movie(average: 10.0, count: 2));

    expect(find.text('10.0'), findsNothing);
    expect(find.byIcon(Icons.star_rounded), findsNothing);
    expect(find.textContaining('2024'), findsOneWidget);
  });

  testWidgets('shows a well-rated score', (tester) async {
    await pumpCard(tester, movie(average: 8.4, count: 500));

    expect(find.text('8.4'), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsOneWidget);
  });

  testWidgets('hides 0.0 on an unreleased title', (tester) async {
    await pumpCard(tester, movie(average: 0, count: 0));

    expect(find.text('0.0'), findsNothing);
  });
}
