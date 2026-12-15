import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/tmdb_client.dart';
import '../../domain/known_for_ranking.dart';
import 'person_details_state.dart';

class PersonDetailsCubit extends Cubit<PersonDetailsState> {
  final TmdbClient tmdbClient;
  int _currentRequestId = 0;

  static const notFound = ServerFailure(
    "We couldn't find this person.",
    code: '404',
  );
  static const unexpected = UnexpectedFailure(
    'Something went wrong loading this person. Please try again.',
  );

  PersonDetailsCubit({required this.tmdbClient})
      : super(const PersonDetailsInitial());

  Future<void> loadPersonDetails(int personId) async {
    final requestId = ++_currentRequestId;
    emit(const PersonDetailsLoading());

    try {
      final personData = await tmdbClient.getPersonDetails(personId);
      if (isClosed || requestId != _currentRequestId) return;

      if (personData.isEmpty || personData['id'] == null) {
        emit(const PersonDetailsError(notFound));
        return;
      }

      final combinedCredits =
          personData['combined_credits'] as Map<String, dynamic>? ?? {};
      final rawCast =
          combinedCredits['cast'] as List<dynamic>? ?? const [];
      final rawCrew =
          combinedCredits['crew'] as List<dynamic>? ?? const [];

      // Deduplicate works by media_type and id
      final Map<String, Map<String, dynamic>> deduplicated = {};

      for (final item in rawCast) {
        if (item is Map<String, dynamic>) {
          final id = item['id'];
          final mediaType = item['media_type'] as String? ?? 'movie';
          if (id != null) {
            final key = '${mediaType}_$id';
            final credit = Map<String, dynamic>.from(item);
            final existing = deduplicated[key];
            // A title listed twice keeps the bigger role, so a guest
            // spot never hides a real part in the same show.
            deduplicated[key] = existing == null
                ? credit
                : KnownForRanking.stronger(existing, credit);
          }
        }
      }

      // Also include prominent directing/writing credits if not already present
      for (final item in rawCrew) {
        if (item is Map<String, dynamic>) {
          final id = item['id'];
          final mediaType = item['media_type'] as String? ?? 'movie';
          final job = item['job'] as String? ?? '';
          if (id != null && (job == 'Director' || job == 'Creator')) {
            final key = '${mediaType}_$id';
            if (!deduplicated.containsKey(key)) {
              final copy = Map<String, dynamic>.from(item);
              copy['character'] = job;
              deduplicated[key] = copy;
            }
          }
        }
      }

      // Signature roles first; guest appearances and cameos last.
      final allWorks = KnownForRanking.rank(deduplicated.values.toList());

      emit(
        PersonDetailsSuccess(
          person: personData,
          allWorks: allWorks,
          displayedWorks: allWorks,
          selectedFilter: 'all',
        ),
      );
    } catch (e, stack) {
      if (isClosed || requestId != _currentRequestId) return;
      debugPrint('[PersonDetails] person $personId failed: $e\n$stack');
      emit(PersonDetailsError(failureFor(e)));
    }
  }

  /// Keeps offline and rate-limit messages, and never shows raw exception
  /// text (a parsing bug would read "type 'String' is not a subtype...").
  @visibleForTesting
  static Failure failureFor(Object error) {
    final failure = Failure.fromException(error);
    if (failure is NetworkFailure) return failure;
    if (failure is ServerFailure) {
      if (failure.code == '404') return notFound;
      if (failure.code == '429') return failure;
    }
    return unexpected;
  }

  void setFilter(String filter) {
    final currentState = state;
    if (currentState is! PersonDetailsSuccess) return;
    if (currentState.selectedFilter == filter) return;

    final List<Map<String, dynamic>> filtered;
    if (filter == 'movie') {
      filtered = currentState.allWorks
          .where((w) => w['media_type'] == 'movie')
          .toList();
    } else if (filter == 'tv') {
      filtered = currentState.allWorks
          .where((w) => w['media_type'] == 'tv')
          .toList();
    } else {
      filtered = currentState.allWorks;
    }

    emit(
      currentState.copyWith(
        selectedFilter: filter,
        displayedWorks: filtered,
      ),
    );
  }
}
