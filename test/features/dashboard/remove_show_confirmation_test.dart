import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/features/auth/domain/models/user_model.dart';
import 'package:popverse/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:popverse/features/auth/presentation/cubit/auth_state.dart';
import 'package:popverse/features/dashboard/presentation/cubit/tv_show_watchlist_cubit.dart';
import 'package:popverse/features/dashboard/presentation/cubit/tv_show_watchlist_state.dart';
import 'package:popverse/features/profile/presentation/pages/profile_page.dart';
import 'package:popverse/features/profile/presentation/widgets/profile_quick_actions_sheet.dart';
import 'package:popverse/features/search/presentation/widgets/explore_quick_actions_sheet.dart';

class _FakeAuthCubit extends Cubit<AuthState> implements AuthCubit {
  _FakeAuthCubit()
    : super(const Authenticated(UserModel(uid: 'user-1', email: '', displayName: 'Morgan', photoUrl: '')));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeTvCubit extends Cubit<TvShowWatchlistState>
    implements TvShowWatchlistCubit {
  _FakeTvCubit()
    : super(
        const TvShowWatchlistSuccess([
          {'id': 1399, 'name': 'Game of Thrones', 'watchedEpisodes': ['1-1']},
        ]),
      );

  final removed = <int>[];
  bool fail = false;

  @override
  Future<void> removeShow({required String uid, required int showId}) async {
    if (fail) throw Exception('offline');
    removed.add(showId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Every quick menu that can remove a show has to ask first: removing deletes
/// the show's episode progress.
void main() {
  late _FakeTvCubit tv;

  final menus = <String, Future<void> Function(BuildContext)>{
    'Profile': (context) => showProfileQuickActions(
      context,
      item: HorizontalItem(
        movieId: 1399,
        title: 'Game of Thrones',
        imageUrl: '',
        voteAverage: 8.5,
        releaseDate: '2011-04-17',
        isMovie: false,
        isWatched: true,
        isFavorite: false,
        watchedCount: 10,
        totalEpisodes: 73,
      ),
    ),
    'Explore': (context) => showExploreQuickActions(
      context,
      item: const {'id': 1399, 'name': 'Game of Thrones', 'media_type': 'tv'},
      defaultType: 'tv',
    ),
  };

  Future<void> openAndChooseRemove(
    WidgetTester tester,
    Future<void> Function(BuildContext) menu,
  ) async {
    tv = _FakeTvCubit();
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>(create: (_) => _FakeAuthCubit()),
          BlocProvider<TvShowWatchlistCubit>.value(value: tv),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => menu(context),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Remove from watchlist'));
    await tester.tap(find.text('Remove from watchlist'));
    await tester.pumpAndSettle();
  }

  for (final MapEntry(key: name, value: menu) in menus.entries) {
    testWidgets('$name asks before deleting progress; Cancel keeps it', (
      tester,
    ) async {
      await openAndChooseRemove(tester, menu);

      expect(find.text('Remove from watchlist?'), findsOneWidget);
      expect(find.textContaining('your episode progress'), findsOneWidget);
      expect(tv.removed, isEmpty);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(tv.removed, isEmpty);
    });

    testWidgets('$name removes the show once confirmed', (tester) async {
      await openAndChooseRemove(tester, menu);
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();

      expect(tv.removed, [1399]);
      expect(
        find.text('Removed "Game of Thrones" from watchlist'),
        findsOneWidget,
      );
    });
  }

  testWidgets('a failed removal says so', (tester) async {
    await openAndChooseRemove(tester, menus['Profile']!);
    tv.fail = true;
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Couldn\'t remove'), findsOneWidget);
    expect(find.textContaining('Removed "'), findsNothing);
  });
}
