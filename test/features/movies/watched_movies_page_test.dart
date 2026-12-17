import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/theme/app_theme.dart';
import 'package:popverse/features/movies/domain/repositories/movie_watchlist_repository.dart';
import 'package:popverse/features/movies/presentation/cubit/movie_watchlist_cubit.dart';
import 'package:popverse/features/movies/presentation/cubit/movie_watchlist_state.dart';
import 'package:popverse/features/movies/presentation/pages/watched_movies_page.dart';

class _FakeRepository extends Fake implements MovieWatchlistRepository {}

class _FakeCubit extends MovieWatchlistCubit {
  _FakeCubit() : super(movieWatchlistRepository: _FakeRepository());

  void show(List<Map<String, dynamic>> movies) =>
      emit(MovieWatchlistSuccess(movies));
}

void main() {
  Map<String, dynamic> movie(int id, {required bool watched}) => {
    'id': id,
    'title': 'Movie $id',
    'releaseDate': '2020-01-0$id',
    'isWatched': watched,
    'watchedAt': watched ? '2026-12-0$id' : null,
  };

  testWidgets('lists watched movies only and follows the watchlist live', (
    tester,
  ) async {
    final cubit = _FakeCubit()
      ..show([
        movie(1, watched: true),
        movie(2, watched: false),
        movie(3, watched: true),
      ]);
    addTearDown(cubit.close);
    await tester.pumpWidget(
      BlocProvider<MovieWatchlistCubit>.value(
        value: cubit,
        child: MaterialApp(
          theme: AppTheme.darkTheme(),
          home: const WatchedMoviesPage(),
        ),
      ),
    );

    expect(find.text('Movie 2'), findsNothing);
    // Most recently watched first.
    expect(
      tester.getTopLeft(find.text('Movie 3')).dx,
      lessThan(tester.getTopLeft(find.text('Movie 1')).dx),
    );

    cubit.show([movie(1, watched: true), movie(3, watched: false)]);
    await tester.pump();
    expect(find.text('Movie 3'), findsNothing);
    expect(find.text('Movie 1'), findsOneWidget);
  });
}
