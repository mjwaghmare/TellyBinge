import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/theme/app_theme.dart';
import 'package:popverse/core/widgets/animated_check_button.dart';
import 'package:popverse/core/widgets/tab_bar_with_trailing.dart';
import 'package:popverse/core/widgets/ticket_card.dart';
import 'package:popverse/features/auth/domain/models/user_model.dart';
import 'package:popverse/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:popverse/features/auth/presentation/cubit/auth_state.dart';
import 'package:popverse/features/movies/domain/repositories/movie_watchlist_repository.dart';
import 'package:popverse/features/movies/presentation/cubit/movie_watchlist_cubit.dart';
import 'package:popverse/features/movies/presentation/cubit/movie_watchlist_state.dart';
import 'package:popverse/features/movies/presentation/pages/movies_page.dart';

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

class _FakeRepository extends Fake implements MovieWatchlistRepository {
  final watched = <int>[];

  @override
  Future<void> toggleWatched({
    required String uid,
    required int movieId,
    required bool isWatched,
  }) async => watched.add(movieId);
}

class _FakeCubit extends MovieWatchlistCubit {
  _FakeCubit(_FakeRepository repository)
    : super(movieWatchlistRepository: repository);

  void show(List<Map<String, dynamic>> movies) =>
      emit(MovieWatchlistSuccess(movies));
}

void main() {
  testWidgets('a movie tears, shimmers in full, then moves to the history', (
    tester,
  ) async {
    Map<String, dynamic> movie(double rating) => {
      'id': 1,
      'title': 'The Movie',
      'releaseDate': '2020-01-01',
      'runtime': 100,
      'voteAverage': rating,
      'isWatched': false,
    };
    final repository = _FakeRepository();
    final cubit = _FakeCubit(repository)..show([movie(7)]);
    addTearDown(cubit.close);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>(create: (_) => _FakeAuthCubit()),
          BlocProvider<MovieWatchlistCubit>.value(value: cubit),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme(),
          home: const MoviesPage(),
        ),
      ),
    );
    await tester.tap(find.byType(GridListToggleButton));
    await tester.pumpAndSettle();
    TicketCard card() => tester.widget<TicketCard>(find.byType(TicketCard));

    await tester.tap(find.byType(AnimatedCheckButton));
    await tester.pump(const Duration(milliseconds: 100));
    // The list updating in the middle doesn't cut it short.
    cubit.show([movie(8)]);
    await tester.pump(const Duration(milliseconds: 100));
    expect(card().isTearing, isTrue);

    await tester.pump(const Duration(milliseconds: 620));
    expect(card().isLoading, isTrue);
    await tester.pump(const Duration(milliseconds: 500));
    expect(card().isLoading, isTrue);
    expect(repository.watched, isEmpty);

    await tester.pump(const Duration(milliseconds: 150));
    expect(repository.watched, [1]);
    await tester.pump(const Duration(seconds: 1));
    expect(card().isLoading, isFalse);
    expect(card().dimPoster, isTrue);
    expect(find.text('Watched "The Movie"'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });
}
