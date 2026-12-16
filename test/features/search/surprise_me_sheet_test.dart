import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/widgets/app_nav_buttons.dart';
import 'package:popverse/core/network/tmdb_client.dart';
import 'package:popverse/features/dashboard/presentation/cubit/tv_show_watchlist_cubit.dart';
import 'package:popverse/features/dashboard/presentation/cubit/tv_show_watchlist_state.dart';
import 'package:popverse/features/movies/presentation/cubit/movie_watchlist_cubit.dart';
import 'package:popverse/features/movies/presentation/cubit/movie_watchlist_state.dart';
import 'package:popverse/features/search/presentation/widgets/surprise_me_sheet.dart';

import 'fake_explore_tmdb_client.dart';

/// Ten titles, odd ids with a 10.0 from two votes, even ids 7.6 from 800.
List<dynamic> ratedTitles(String language) => [
      for (final t in titles(1, 10, language: language))
        {
          ...t as Map<String, dynamic>,
          'title': t['name'],
          'vote_average': (t['id'] as int).isOdd ? 10.0 : 7.6,
          'vote_count': (t['id'] as int).isOdd ? 2 : 800,
        },
    ];

class FakeSurpriseTmdbClient extends FakeExploreTmdbClient {
  @override
  Future<Map<String, dynamic>> discoverTvShowsWithFiltersPaginated({
    int page = 1,
    String sortBy = 'first_air_date.desc',
    List<int>? genreIds,
    String? language,
    String? originCountry,
    String? firstAirDateGte,
    String? airDateGte,
    String? airDateLte,
    String? year,
    String? watchProviderId,
    int? minVoteCount,
    bool forceRefresh = false,
    bool throwOnError = false,
  }) async {
    return {
      'results': ratedTitles(language ?? 'en'),
      'total_pages': 5,
    };
  }

  @override
  Future<Map<String, dynamic>> discoverMoviesWithFiltersPaginated({
    int page = 1,
    String sortBy = 'primary_release_date.desc',
    List<int>? genreIds,
    String? language,
    String? originCountry,
    String? primaryReleaseDateGte,
    String? primaryReleaseDateLte,
    String? year,
    String? watchProviderId,
    int? minVoteCount,
    bool forceRefresh = false,
    bool throwOnError = false,
  }) async {
    return {
      'results': ratedTitles(language ?? 'en'),
      'total_pages': 5,
    };
  }

  @override
  Future<List<dynamic>> discoverTvShowsWithFilters({
    int page = 1,
    String sortBy = 'first_air_date.desc',
    List<int>? genreIds,
    String? language,
    String? originCountry,
    String? firstAirDateGte,
    String? airDateGte,
    String? airDateLte,
    String? year,
    String? watchProviderId,
    int? minVoteCount,
    bool forceRefresh = false,
    bool throwOnError = false,
  }) async {
    return ratedTitles(language ?? 'en');
  }

  @override
  Future<List<dynamic>> discoverMoviesWithFilters({
    int page = 1,
    String sortBy = 'primary_release_date.desc',
    List<int>? genreIds,
    String? language,
    String? originCountry,
    String? primaryReleaseDateGte,
    String? primaryReleaseDateLte,
    String? year,
    String? watchProviderId,
    int? minVoteCount,
    bool forceRefresh = false,
    bool throwOnError = false,
  }) async {
    return ratedTitles(language ?? 'en');
  }
}

class FakeMovieWatchlistCubit extends Cubit<MovieWatchlistState>
    implements MovieWatchlistCubit {
  FakeMovieWatchlistCubit() : super(const MovieWatchlistSuccess([]));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeTvShowWatchlistCubit extends Cubit<TvShowWatchlistState>
    implements TvShowWatchlistCubit {
  FakeTvShowWatchlistCubit() : super(const TvShowWatchlistSuccess([]));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeSurpriseTmdbClient client;
  late FakeMovieWatchlistCubit movieWatchlist;
  late FakeTvShowWatchlistCubit tvWatchlist;

  setUp(() async {
    await dotenv.load(mergeWith: {});
    client = FakeSurpriseTmdbClient();
    movieWatchlist = FakeMovieWatchlistCubit();
    tvWatchlist = FakeTvShowWatchlistCubit();
  });

  tearDown(() {
    movieWatchlist.close();
    tvWatchlist.close();
  });

  Widget createSubject({String? initialLanguage}) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<MovieWatchlistCubit>.value(value: movieWatchlist),
        BlocProvider<TvShowWatchlistCubit>.value(value: tvWatchlist),
      ],
      child: RepositoryProvider<TmdbClient>.value(
        value: client,
        child: MaterialApp(
          home: Scaffold(
            body: SurpriseMeSheet(initialLanguage: initialLanguage),
          ),
        ),
      ),
    );
  }

  testWidgets('renders SurpriseMeSheet with default All language button', (
    tester,
  ) async {
    await tester.pumpWidget(createSubject());
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Surprise Me 🎲'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);
    expect(find.byIcon(Icons.translate_rounded), findsOneWidget);
  });

  testWidgets('renders SurpriseMeSheet with initial language active', (
    tester,
  ) async {
    await tester.pumpWidget(createSubject(initialLanguage: 'ko'));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Surprise Me 🎲'), findsOneWidget);
    expect(find.text('Korean'), findsOneWidget);
  });

  testWidgets('the longest language name fits the header on a 320 dp phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(createSubject(initialLanguage: 'ml'));
    await tester.pump(const Duration(milliseconds: 350));

    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(find.text('Malayalam')).right,
      lessThan(tester.getRect(find.byType(AppCloseButton)).left),
    );
  });

  testWidgets('normalizes initialLanguage "all" to null unfiltered state', (
    tester,
  ) async {
    await tester.pumpWidget(createSubject(initialLanguage: 'all'));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Surprise Me 🎲'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);
    expect(find.byIcon(Icons.translate_rounded), findsOneWidget);
  });

  testWidgets('tapping language button opens bottom sheet with all options', (
    tester,
  ) async {
    await tester.pumpWidget(createSubject());
    await tester.pump(const Duration(milliseconds: 350));

    // Tap on the language filter button
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();

    // Verify title and subtitle of sheet
    expect(find.text('Filter by Language'), findsOneWidget);

    // Verify that explore languages are present
    expect(find.text('Hindi'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('Marathi'), findsOneWidget);
    expect(find.text('Tamil'), findsOneWidget);
    expect(find.text('Telugu'), findsOneWidget);
    expect(find.text('Malayalam'), findsOneWidget);
    expect(find.text('Korean'), findsOneWidget);
    expect(find.text('Japanese'), findsOneWidget);
    expect(find.text('Spanish'), findsOneWidget);
    expect(find.text('French'), findsOneWidget);

    // Verify native names
    expect(find.text('हिन्दी'), findsOneWidget);
    expect(find.text('मराठी'), findsOneWidget);
    expect(find.text('한국어'), findsOneWidget);
    expect(find.text('日本語'), findsOneWidget);
  });

  testWidgets('selecting a language updates the filter button', (tester) async {
    await tester.pumpWidget(createSubject());
    await tester.pump(const Duration(milliseconds: 350));

    // Tap on the language filter button
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();

    // Tap on Hindi
    await tester.tap(find.text('Hindi'));
    await tester.pumpAndSettle();

    // Filter button now reflects Hindi
    expect(find.text('Hindi'), findsOneWidget);
  });

  testWidgets('hides a score from too few votes on the results', (tester) async {
    await tester.pumpWidget(createSubject());
    // Each tab waits 300 ms before fetching, then the grid builds.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }

    final shown = tester
        .widgetList<Text>(find.textContaining('Title '))
        .map((t) => int.parse(t.data!.split(' ').last))
        .toList();
    expect(shown, isNotEmpty, reason: 'results are shown');

    // Every well-rated title keeps its score; no low-vote 10.0 appears.
    expect(find.text('10.0'), findsNothing);
    expect(find.text('7.6'), findsNWidgets(shown.where((id) => id.isEven).length));
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(shown.where((id) => id.isEven).length));
  });
}
