import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/network/tmdb_client.dart';
import 'package:popverse/core/theme/app_theme.dart';
import 'package:popverse/core/widgets/animated_check_button.dart';
import 'package:popverse/core/widgets/ticket_card.dart';
import 'package:popverse/features/auth/domain/models/user_model.dart';
import 'package:popverse/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:popverse/features/auth/presentation/cubit/auth_state.dart';
import 'package:popverse/features/dashboard/domain/repositories/tv_watchlist_repository.dart';
import 'package:popverse/features/dashboard/presentation/cubit/tv_show_watchlist_cubit.dart';
import 'package:popverse/features/dashboard/presentation/cubit/tv_show_watchlist_state.dart';
import 'package:popverse/features/dashboard/presentation/cubit/watchlist_enrichment_cubit.dart';
import 'package:popverse/features/dashboard/presentation/models/enriched_show.dart';
import 'package:popverse/features/dashboard/presentation/widgets/episode_progress_card.dart';

class _FakeAuthCubit extends Cubit<AuthState> implements AuthCubit {
  _FakeAuthCubit()
    : super(
        const Authenticated(
          UserModel(uid: 'u', email: '', displayName: '', photoUrl: ''),
        ),
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeRepository implements TvWatchlistRepository {
  _FakeRepository(this.show);

  final Map<String, dynamic> show;
  final saved = <(String, Map<String, dynamic>?)>[];

  @override
  Stream<List<Map<String, dynamic>>> watchWatchlist(String uid) =>
      Stream.value([show]);

  @override
  Future<void> toggleEpisodeWatched({
    required String uid,
    required int showId,
    required String episodeKey,
    required bool isWatched,
    String? showName,
    String? showPoster,
    String? episodeTitle,
    Map<String, dynamic>? nextEpisode,
  }) async => saved.add((episodeKey, nextEpisode));

  @override
  dynamic noSuchMethod(Invocation invocation) => const Stream<Never>.empty();
}

/// Two seasons of two episodes, all aired.
class _FakeTmdb implements TmdbClient {
  bool seasonsFail = false;

  @override
  Future<Map<String, dynamic>> getTvShowDetails(int tvId) async => {
    'status': 'Returning Series',
    'number_of_episodes': 4,
    'seasons': <dynamic>[
      <String, dynamic>{'season_number': 1, 'episode_count': 2},
      <String, dynamic>{'season_number': 2, 'episode_count': 2},
    ],
  };

  @override
  Future<Map<String, dynamic>> getTvSeasonDetails(int tvId, int season) async {
    if (seasonsFail) throw Exception('offline');
    return {
      'episodes': <dynamic>[
        for (final episode in [1, 2])
          <String, dynamic>{
            'episode_number': episode,
            'name': 'Name $season-$episode',
            'air_date': '2020-01-0$episode',
          },
      ],
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeRepository repository;
  late _FakeTmdb tmdb;

  final showCard = ValueNotifier(true);

  Future<void> pump(
    WidgetTester tester, {
    List<String> watched = const ['1-1'],
    int totalEpisodes = 4,
  }) async {
    showCard.value = true;
    tmdb = _FakeTmdb();
    // Season 1 is nearly done: the next one is S01 E02, then S02 E01.
    repository = _FakeRepository({
      'id': 7,
      'name': 'The Show',
      'watchedEpisodes': watched,
      'category': 'WATCH_NEXT',
      'nextEpisodeCode': 'S01 | E02',
      'nextEpisodeTitle': 'Name 1-2',
      'targetSeason': 1,
      'targetEpisode': 2,
      'extraCount': '+2',
      'totalEpisodes': totalEpisodes,
    });
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>(create: (_) => _FakeAuthCubit()),
          BlocProvider(
            create: (_) =>
                TvShowWatchlistCubit(tvWatchlistRepository: repository)
                  ..watchWatchlist('u'),
          ),
          BlocProvider(
            create: (_) => WatchlistEnrichmentCubit(
              tmdbClient: tmdb,
              repository: repository,
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme(),
          home: Scaffold(
            body: BlocBuilder<TvShowWatchlistCubit, TvShowWatchlistState>(
              builder: (context, state) => state is TvShowWatchlistSuccess
                  ? ValueListenableBuilder(
                      valueListenable: showCard,
                      builder: (context, visible, _) => Column(
                        children: [
                          for (final show in state.shows)
                            if (visible)
                              EpisodeProgressCard(
                                enrichedShow: EnrichedShow.fromShowData(show),
                              ),
                        ],
                      ),
                    )
                  : const SizedBox(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('E02'), findsOneWidget);
  }

  bool shimmering(WidgetTester tester) =>
      tester.widget<TicketCard>(find.byType(TicketCard)).isLoading;

  /// Shimmers first, then the next episode slides in and settles.
  Future<void> expectNextSlidesIn(WidgetTester tester) async {
    expect(shimmering(tester), isTrue);
    // The old and new look overlap while one fades into the other.
    await tester.pump(const Duration(milliseconds: 300));
    // The full ticket shimmers, with a plain circle where the check goes.
    expect(find.byType(TicketStubFact), findsOneWidget);
    expect(find.byType(AnimatedCheckButton), findsNothing);
    await tester.pump(const Duration(milliseconds: 200));
    expect(shimmering(tester), isTrue);
    await tester.pump(const Duration(milliseconds: 150));
    expect(shimmering(tester), isFalse);
    await tester.pump(const Duration(milliseconds: 16));
    final arriving = tester.getCenter(find.text('E01').last).dx;
    await tester.pumpAndSettle();
    expect(find.text('S02'), findsOneWidget);
    expect(find.text('E01'), findsOneWidget);
    expect(find.text('Name 2-1'), findsOneWidget);
    expect(find.text('+1 more to watch'), findsOneWidget);
    expect(find.byType(AnimatedCheckButton), findsOneWidget);
    expect(tester.getCenter(find.text('E01')).dx, lessThan(arriving));
  }

  testWidgets('tapping the check tears, then the next episode slides in', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byType(AnimatedCheckButton));
    await tester.pump();
    await tester.pump(TicketCard.tearDuration);
    await tester.pump(const Duration(milliseconds: 20));
    await expectNextSlidesIn(tester);
    expect(repository.saved.single.$1, '1-2');
    expect(repository.saved.single.$2?['nextEpisodeCode'], 'S02 | E01');
  });

  testWidgets('a swipe rips along, and only the rest of the tear is left', (
    tester,
  ) async {
    await pump(tester);
    final stub = tester.getCenter(find.text('E02')).dx;
    final title = tester.getCenter(find.text('The Show')).dx;
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('The Show')),
    );
    for (var i = 0; i < 15; i++) {
      await gesture.moveBy(const Offset(-20, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    // Still under the finger: ripped, but nothing is saved yet.
    final lean =
        (tester.getCenter(find.text('E02')).dx - stub) -
        (tester.getCenter(find.text('The Show')).dx - title);
    expect(lean, greaterThan(5));
    expect(repository.saved, isEmpty);

    await gesture.up();
    await tester.pump();
    await tester.pump(TicketCard.tearTimeFrom(1));
    await tester.pump(const Duration(milliseconds: 20));
    await expectNextSlidesIn(tester);
    expect(repository.saved, hasLength(1));
  });

  for (final (name, watched, total) in [
    ('the last episode out', ['1-1', '2-1', '2-2'], 4),
    ('the first episode of a show', <String>[], 4),
  ]) {
    testWidgets('$name shimmers in full before anything is saved', (
      tester,
    ) async {
      await pump(tester, watched: watched, totalEpisodes: total);
      await tester.tap(find.byType(AnimatedCheckButton));
      await tester.pump();
      await tester.pump(TicketCard.tearDuration);
      await tester.pump(const Duration(milliseconds: 20));
      expect(shimmering(tester), isTrue);
      await tester.pump(const Duration(milliseconds: 500));
      expect(shimmering(tester), isTrue);
      expect(repository.saved, isEmpty);
      await tester.pump(const Duration(milliseconds: 150));
      expect(repository.saved, hasLength(1));
      await tester.pumpAndSettle();
      expect(shimmering(tester), isFalse);
    });
  }

  testWidgets('a card that is gone mid-shimmer still saves the mark', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byType(AnimatedCheckButton));
    await tester.pump();
    await tester.pump(TicketCard.tearDuration);
    showCard.value = false;
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(TicketCard), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    expect(repository.saved.single.$1, '1-2');
  });

  testWidgets('letting go early closes the rip and marks nothing', (
    tester,
  ) async {
    await pump(tester);
    final before = tester.getRect(find.text('E02'));
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('The Show')),
    );
    for (var i = 0; i < 5; i++) {
      await gesture.moveBy(const Offset(-20, 0));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await gesture.up();
    await tester.pumpAndSettle(const Duration(milliseconds: 16));
    await tester.pump(const Duration(seconds: 2));
    expect(repository.saved, isEmpty);
    expect(tester.getRect(find.text('E02')), before);
  });

  testWidgets('a swipe to the right still asks to stop watching', (
    tester,
  ) async {
    await pump(tester);
    await tester.drag(find.text('The Show'), const Offset(600, 0));
    await tester.pumpAndSettle();
    expect(find.text('Stop watching?'), findsOneWidget);
    expect(repository.saved, isEmpty);
  });

  testWidgets('offline, the episode is saved without guessing the next', (
    tester,
  ) async {
    await pump(tester);
    tmdb.seasonsFail = true;
    await tester.tap(find.byType(AnimatedCheckButton));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    expect(repository.saved.single.$1, '1-2');
    expect(repository.saved.single.$2, isNull);
    await tester.pumpAndSettle();
  });
}
