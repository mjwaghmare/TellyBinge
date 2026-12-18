import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/constants/app_storage_keys.dart';
import 'package:popverse/core/theme/app_theme.dart';
import 'package:popverse/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:popverse/features/auth/presentation/cubit/auth_state.dart';
import 'package:popverse/features/custom_lists/presentation/cubit/custom_lists_cubit.dart';
import 'package:popverse/features/custom_lists/presentation/cubit/custom_lists_state.dart';
import 'package:popverse/features/dashboard/presentation/cubit/tv_show_watchlist_cubit.dart';
import 'package:popverse/features/dashboard/presentation/cubit/tv_show_watchlist_state.dart';
import 'package:popverse/features/movies/presentation/cubit/movie_watchlist_cubit.dart';
import 'package:popverse/features/movies/presentation/cubit/movie_watchlist_state.dart';
import 'package:popverse/features/profile/presentation/pages/profile_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeMovies extends Cubit<MovieWatchlistState> implements MovieWatchlistCubit {
  _FakeMovies() : super(const MovieWatchlistSuccess([]));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeShows extends Cubit<TvShowWatchlistState> implements TvShowWatchlistCubit {
  _FakeShows(List<Map<String, dynamic>> shows) : super(TvShowWatchlistSuccess(shows));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeLists extends Cubit<CustomListsState> implements CustomListsCubit {
  _FakeLists() : super(const CustomListsSuccess([]));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuth extends Cubit<AuthState> implements AuthCubit {
  _FakeAuth() : super(Unauthenticated());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Map<String, dynamic> _show(int id, String name, String category) => {
  'id': id,
  'name': name,
  'category': category,
  'watchedEpisodes': category == 'HAVENT_STARTED' ? <String>[] : ['1-1', '1-2'],
  'totalEpisodes': category == 'WATCH_NEXT' ? 5 : 2,
  'nextEpisodeCode': category == 'WATCH_NEXT' ? 'S01 | E03' : null,
  'addedAt': '2026-12-0${id}T10:00:00Z',
};

void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  Future<void> pumpLibrary(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepositoryProvider<SharedPreferences>.value(
        value: prefs,
        child: MultiBlocProvider(
          providers: [
            BlocProvider<AuthCubit>(create: (_) => _FakeAuth()),
            BlocProvider<MovieWatchlistCubit>(create: (_) => _FakeMovies()),
            BlocProvider<TvShowWatchlistCubit>(
              create: (_) => _FakeShows([
                _show(1, 'Severance', 'WATCH_NEXT'),
                _show(2, 'Dark', 'FINISHED'),
              ]),
            ),
            BlocProvider<CustomListsCubit>(create: (_) => _FakeLists()),
          ],
          child: MaterialApp(theme: AppTheme.darkTheme(), home: const ProfilePage()),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('opens on the shows being watched, with the count on its chip', (tester) async {
    await pumpLibrary(tester);

    expect(find.text('Library'), findsOneWidget);
    expect(find.text('Watching 1'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Severance')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Dark')), findsNothing);
    // Every chip is one status; there is no "All".
    expect(find.text('All'), findsNothing);
  });

  testWidgets('remembers the chosen chip for the next visit', (tester) async {
    await pumpLibrary(tester);

    await tester.ensureVisible(find.text('Finished'));
    await tester.pump();
    await tester.tap(find.text('Finished'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Finished 1'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Dark')), findsOneWidget);
    expect(prefs.getString(AppStorageKeys.libraryShowProgress), 'Finished');

    // Simulate an app restart by reloading SharedPreferences from the backing
    // store before remounting the Library page.
    await tester.pumpWidget(const SizedBox());
    await prefs.reload();
    await pumpLibrary(tester);
    await tester.pump();
    // The remembered chip is scrolled into view, not left past the edge.
    final chip = tester.getRect(find.text('Finished 1'));
    expect(chip.left, greaterThanOrEqualTo(0));
    expect(chip.right, lessThanOrEqualTo(360));
  });
}
