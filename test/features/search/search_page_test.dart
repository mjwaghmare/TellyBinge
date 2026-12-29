import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/network/tmdb_client.dart';
import 'package:popverse/core/theme/app_theme.dart';
import 'package:popverse/features/dashboard/presentation/cubit/tv_show_watchlist_cubit.dart';
import 'package:popverse/features/dashboard/presentation/cubit/tv_show_watchlist_state.dart';
import 'package:popverse/features/movies/presentation/cubit/movie_watchlist_cubit.dart';
import 'package:popverse/features/movies/presentation/cubit/movie_watchlist_state.dart';
import 'package:popverse/features/profile/presentation/cubit/settings_cubit.dart';
import 'package:popverse/features/search/data/explore_sources.dart';
import 'package:popverse/features/search/presentation/cubit/explore_feed_cubit.dart';
import 'package:popverse/features/search/presentation/cubit/tv_status_cubit.dart';
import 'package:popverse/features/search/presentation/pages/search_page.dart';
import 'package:popverse/features/search/presentation/widgets/explore_poster_grid.dart';
import 'package:popverse/features/search/presentation/widgets/surprise_me_card.dart';
import 'package:popverse/features/search/presentation/widgets/surprise_me_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_explore_tmdb_client.dart';

class _FakeMovies extends Cubit<MovieWatchlistState>
    implements MovieWatchlistCubit {
  _FakeMovies() : super(const MovieWatchlistSuccess([]));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeShows extends Cubit<TvShowWatchlistState>
    implements TvShowWatchlistCubit {
  _FakeShows() : super(const TvShowWatchlistSuccess([]));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeExploreTmdbClient client;
  late ExploreFeedCubit feed;

  setUp(() async {
    await dotenv.load(mergeWith: {});
    SharedPreferences.setMockInitialValues({});
    client = FakeExploreTmdbClient();
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pumpPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final prefs = await SharedPreferences.getInstance();
    feed = ExploreFeedCubit(tmdbClient: client);
    await tester.pumpWidget(
      RepositoryProvider<TmdbClient>.value(
        value: client,
        child: MultiBlocProvider(
          providers: [
            BlocProvider<MovieWatchlistCubit>(create: (_) => _FakeMovies()),
            BlocProvider<TvShowWatchlistCubit>(create: (_) => _FakeShows()),
            BlocProvider<SettingsCubit>(
              create: (_) => SettingsCubit(prefs: prefs),
            ),
            BlocProvider<ExploreFeedCubit>.value(value: feed),
            BlocProvider<TvStatusCubit>(
              create: (_) => TvStatusCubit(tmdbClient: client),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme(),
            home: const SearchPage(),
          ),
        ),
      ),
    );
    await settle(tester);
  }

  Future<void> search(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField).first, text);
    await settle(tester);
  }

  double feedOffset(WidgetTester tester) =>
      tester.widget<ListView>(
        find.byWidgetPredicate(
          (w) => w is ListView && w.scrollDirection == Axis.vertical,
        ),
      ).controller!.offset;

  testWidgets('results open at the top, and the feed keeps its place', (
    tester,
  ) async {
    client.respond = (call) async => titles(1, 20);
    await pumpPage(tester);
    await tester.dragFrom(const Offset(340, 600), const Offset(0, -500));
    await settle(tester);
    final before = feedOffset(tester);
    expect(before, greaterThan(200));

    await search(tester, 'batman');
    final results = tester
        .widget<ExplorePosterGrid>(find.byType(ExplorePosterGrid))
        .controller!;
    expect(results.offset, 0);

    // A second search starts at the top again.
    results.jumpTo(300);
    await search(tester, 'superman');
    expect(
      tester
          .widget<ExplorePosterGrid>(find.byType(ExplorePosterGrid))
          .controller!
          .offset,
      0,
    );

    await tester.tap(find.byTooltip('Clear search'));
    await settle(tester);
    expect(feedOffset(tester), before);
  });

  testWidgets('no results names the search and can try the other tab', (
    tester,
  ) async {
    client.respond = (call) async => switch (call.method) {
      'searchTv' => const [],
      _ => titles(1, 20),
    };
    await pumpPage(tester);
    await search(tester, 'oppenheimer');

    expect(tester.takeException(), isNull);
    expect(
      find.text('No shows for “oppenheimer”').hitTestable(),
      findsOneWidget,
    );

    await tester.tap(find.text('Search movies'));
    await settle(tester);
    expect(client.calls.where((c) => c.method == 'searchMovie'), hasLength(1));
    expect(find.byType(ExplorePosterGrid).hitTestable(), findsOneWidget);
    expect(find.text('oppenheimer').hitTestable(), findsOneWidget);
  });

  testWidgets('the dice card opens Surprise Me on the tab and language shown', (
    tester,
  ) async {
    client.respond = (call) async => titles(1, 20);
    await pumpPage(tester);
    final card = find.byType(SurpriseMeCard).hitTestable();
    await tester.tap(card);
    await settle(tester);
    var sheet = tester.widget<SurpriseMeSheet>(find.byType(SurpriseMeSheet));
    expect(sheet.startOnMovies, isFalse);
    expect(sheet.initialLanguage, isNull);
    Navigator.of(tester.element(find.byType(SurpriseMeSheet))).pop();
    await settle(tester);

    await tester.tap(find.text('MOVIES').first);
    await settle(tester);
    feed.setLanguage(ExploreMediaType.movie, 'hi');
    await settle(tester);
    await tester.tap(card);
    await settle(tester);
    sheet = tester.widget<SurpriseMeSheet>(find.byType(SurpriseMeSheet));
    expect(sheet.startOnMovies, isTrue);
    expect(sheet.initialLanguage, 'hi');
    expect(tester.takeException(), isNull);
  });

  testWidgets('a language filter is named and can be dropped', (tester) async {
    client.respond = (call) async =>
        call.method == 'searchTv' && call.page > 1 ? const [] : titles(1, 20);
    await pumpPage(tester);
    await tester.tap(find.textContaining('All').first);
    await settle(tester);
    await tester.tap(find.text('Hindi').last);
    await settle(tester);
    expect(feed.state.feedFor(ExploreMediaType.tv).language, 'hi');

    await search(tester, 'batman');
    expect(find.text('No Hindi shows for “batman”'), findsOneWidget);

    await tester.tap(find.text('Search all languages'));
    await settle(tester);
    expect(feed.state.feedFor(ExploreMediaType.tv).language, isNull);
    expect(find.byType(ExplorePosterGrid), findsOneWidget);
  });

  testWidgets('supports two-character auto search and one-character submit', (
    tester,
  ) async {
    client.respond = (call) async => titles(1, 4);
    await pumpPage(tester);

    await search(tester, 'up');
    expect(client.calls.where((c) => c.method == 'searchTv'), hasLength(1));
    expect(find.byType(ExplorePosterGrid).hitTestable(), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'v');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await settle(tester);
    expect(client.calls.where((c) => c.method == 'searchTv'), hasLength(2));
    expect(find.byType(ExplorePosterGrid).hitTestable(), findsOneWidget);
  });
}
