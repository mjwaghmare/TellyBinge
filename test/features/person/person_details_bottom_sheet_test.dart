import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/network/tmdb_client.dart';
import 'package:popverse/core/theme/app_theme.dart';
import 'package:popverse/core/widgets/app_error_view.dart';
import 'package:popverse/features/person/presentation/widgets/person_details_bottom_sheet.dart';

class FakeTmdbClient extends TmdbClient {
  final Map<String, dynamic> Function(int personId)? onGetPersonDetails;

  FakeTmdbClient({this.onGetPersonDetails});

  @override
  Future<Map<String, dynamic>> getPersonDetails(int personId) async {
    if (onGetPersonDetails != null) {
      return onGetPersonDetails!(personId);
    }
    return {};
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await dotenv.load(mergeWith: {});
  });

  final samplePersonData = {
    'id': 1234,
    'name': 'Cillian Murphy',
    'known_for_department': 'Acting',
    'biography': 'Acclaimed Irish film and theatre actor.',
    'birthday': '1976-05-25',
    'place_of_birth': 'Douglas, Cork, Ireland',
    'combined_credits': {
      'cast': [
        {
          'id': 101,
          'media_type': 'movie',
          'title': 'Oppenheimer',
          'character': 'J. Robert Oppenheimer',
          'vote_count': 12000,
          'popularity': 95.5,
          'vote_average': 8.9,
          'release_date': '2023-07-21',
        },
        {
          'id': 202,
          'media_type': 'tv',
          'name': 'Peaky Blinders',
          'character': 'Thomas Shelby',
          'vote_count': 9500,
          'popularity': 88.0,
          'vote_average': 8.6,
          'first_air_date': '2013-09-12',
        },
      ],
      'crew': [],
    },
  };

  Widget buildTestApp({required TmdbClient tmdbClient}) {
    return MaterialApp(
      theme: AppTheme.darkTheme(),
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              PersonDetailsBottomSheet.show(
                context,
                personId: 1234,
                initialName: 'Cillian Murphy',
                tmdbClient: tmdbClient,
              );
            },
            child: const Text('Open Sheet'),
          ),
        ),
      ),
    );
  }

  testWidgets('renders actor header, bio, and works list', (tester) async {
    final fakeClient = FakeTmdbClient(
      onGetPersonDetails: (id) => samplePersonData,
    );

    await tester.pumpWidget(buildTestApp(tmdbClient: fakeClient));

    // Tap to open sheet
    await tester.tap(find.text('Open Sheet'));
    await tester.pumpAndSettle();

    // Verify actor name and department badge are rendered
    expect(find.text('Cillian Murphy'), findsOneWidget);
    expect(find.text('ACTING'), findsOneWidget);
    expect(find.text('Acclaimed Irish film and theatre actor.'), findsOneWidget);

    // Verify filter chips with counts are present
    expect(find.text('All (2)'), findsOneWidget);
    expect(find.text('Movies (1)'), findsOneWidget);
    expect(find.text('TV Shows (1)'), findsOneWidget);

    // Verify both works are rendered in the grid
    expect(find.text('Oppenheimer'), findsOneWidget);
    expect(find.text('Peaky Blinders'), findsOneWidget);
  });

  testWidgets('switches filter and dismisses on close button tap',
      (tester) async {
    final fakeClient = FakeTmdbClient(
      onGetPersonDetails: (id) => samplePersonData,
    );

    await tester.pumpWidget(buildTestApp(tmdbClient: fakeClient));

    // Tap to open sheet
    await tester.tap(find.text('Open Sheet'));
    await tester.pumpAndSettle();

    // Filter to Movies only
    await tester.tap(find.text('Movies (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Oppenheimer'), findsOneWidget);
    expect(find.text('Peaky Blinders'), findsNothing);

    // Filter to TV Shows only
    await tester.tap(find.text('TV Shows (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Oppenheimer'), findsNothing);
    expect(find.text('Peaky Blinders'), findsOneWidget);

    // Tap close button to dismiss sheet
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    // Sheet dismissed, only initial trigger remains
    expect(find.text('Cillian Murphy'), findsNothing);
    expect(find.text('Open Sheet'), findsOneWidget);
  });

  testWidgets('builds only the credits on screen for a long filmography', (
    tester,
  ) async {
    const creditCount = 240;
    final fakeClient = FakeTmdbClient(
      onGetPersonDetails: (id) => {
        ...samplePersonData,
        'combined_credits': {
          'cast': [
            for (var i = 0; i < creditCount; i++)
              {
                'id': 5000 + i,
                'media_type': 'movie',
                'title': 'Credit $i',
                'character': 'Role $i',
                'vote_count': 10000 - i,
                'popularity': 50.0,
                'vote_average': 7.0,
                'release_date': '2010-01-01',
                'order': 0,
              },
          ],
          'crew': [],
        },
      },
    );

    await tester.pumpWidget(buildTestApp(tmdbClient: fakeClient));
    await tester.tap(find.text('Open Sheet'));
    await tester.pumpAndSettle();

    expect(find.text('All ($creditCount)'), findsOneWidget);
    expect(find.text('Credit 0'), findsOneWidget);
    // A lazy grid builds a few screens' worth, never the whole list.
    final built = find.textContaining(RegExp(r'^Credit \d+$'));
    expect(built.evaluate().length, lessThan(60));

    // The last credit is still reachable by scrolling.
    await tester.scrollUntilVisible(
      find.text('Credit ${creditCount - 1}'),
      600,
      maxScrolls: 200,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Credit ${creditCount - 1}'), findsOneWidget);
  });

  testWidgets('offline shows the shared error view and retries', (
    tester,
  ) async {
    var calls = 0;
    final fakeClient = FakeTmdbClient(
      onGetPersonDetails: (id) {
        calls++;
        if (calls == 1) throw const SocketException('Failed host lookup');
        return samplePersonData;
      },
    );

    await tester.pumpWidget(buildTestApp(tmdbClient: fakeClient));
    await tester.tap(find.text('Open Sheet'));
    await tester.pumpAndSettle();

    expect(find.byType(AppErrorView), findsOneWidget);
    expect(find.text('You seem to be offline'), findsOneWidget);
    expect(find.textContaining('SocketException'), findsNothing);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(calls, 2);
    expect(find.byType(AppErrorView), findsNothing);
    expect(find.text('Oppenheimer'), findsOneWidget);
  });

  testWidgets('a parsing bug shows friendly copy, not the exception', (
    tester,
  ) async {
    final fakeClient = FakeTmdbClient(
      onGetPersonDetails: (id) => {'id': 1, 'combined_credits': 'oops'},
    );

    await tester.pumpWidget(buildTestApp(tmdbClient: fakeClient));
    await tester.tap(find.text('Open Sheet'));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't load this"), findsOneWidget);
    expect(
      find.text('Something went wrong loading this person. Please try again.'),
      findsOneWidget,
    );
    expect(find.textContaining('subtype'), findsNothing);
  });
}
