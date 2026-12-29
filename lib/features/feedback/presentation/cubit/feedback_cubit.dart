import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/models/feedback_item.dart';
import '../../domain/repositories/feedback_repository.dart';
import 'feedback_state.dart';

class FeedbackCubit extends Cubit<FeedbackState> {
  static const Duration defaultLoadTimeout = Duration(seconds: 15);

  final FeedbackRepository feedbackRepository;
  StreamSubscription<List<FeedbackItem>>? _feedbackSubscription;
  Timer? _loadTimer;

  FeedbackCubit({required this.feedbackRepository}) : super(FeedbackInitial());

  void loadFeedbacks({
    String? currentUserId,
    Completer<void>? refreshCompleter,
    Duration loadTimeout = defaultLoadTimeout,
  }) {
    final current = state;
    final hasLoadedItems = current is FeedbackLoaded && current.items.isNotEmpty;
    if (!hasLoadedItems) {
      emit(FeedbackLoading());
    }

    _feedbackSubscription?.cancel();
    _loadTimer?.cancel();

    void completeRefresh() {
      if (refreshCompleter != null && !refreshCompleter.isCompleted) {
        refreshCompleter.complete();
      }
    }

    // "No feedback yet" may only be shown once the server has said so. With no
    // answer at all, stop the spinner and offer a retry instead while keeping
    // the stream open so a late answer still populates the board.
    _loadTimer = Timer(loadTimeout, () {
      if (isClosed) {
        completeRefresh();
        return;
      }
      if (state is FeedbackLoading) {
        emit(const FeedbackError('Check your connection, then try again.'));
      }
      completeRefresh();
    });

    _feedbackSubscription = feedbackRepository
        .getFeedbacksStream(currentUserId: currentUserId)
        .listen(
          (items) {
            _loadTimer?.cancel();
            if (!isClosed) {
              final existingPending = state is FeedbackLoaded
                  ? (state as FeedbackLoaded).pendingVoteIds
                  : const <String>{};
              emit(
                FeedbackLoaded(
                  items: items,
                  pendingVoteIds: existingPending,
                ),
              );
            }
            completeRefresh();
          },
          onError: (Object error) {
            _loadTimer?.cancel();
            if (!isClosed &&
                !(state is FeedbackLoaded &&
                    (state as FeedbackLoaded).items.isNotEmpty)) {
              emit(FeedbackError(error.toString()));
            }
            completeRefresh();
          },
        );
  }

  void clear() {
    _feedbackSubscription?.cancel();
    _loadTimer?.cancel();
    if (state is! FeedbackInitial) {
      emit(FeedbackInitial());
    }
  }

  void replaceItem(FeedbackItem updated) {
    final current = state;
    if (current is! FeedbackLoaded) return;
    final idx = current.items.indexWhere((i) => i.id == updated.id);
    if (idx == -1) return;
    final nextItems = List<FeedbackItem>.from(current.items);
    nextItems[idx] = updated;
    emit(current.copyWith(items: nextItems));
  }

  Future<bool> submitFeedback({
    required String title,
    required String description,
    required FeedbackCategory category,
    required String? severity,
    required List<String> localMediaPaths,
    required String userId,
    required String userName,
    required String userAvatar,
    required String appVersion,
  }) async {
    final currentState = state;
    if (currentState is FeedbackLoaded) {
      emit(currentState.copyWith(isSubmitting: true, submitError: null));
    }

    try {
      await feedbackRepository.submitFeedback(
        title: title,
        description: description,
        category: category,
        severity: severity,
        localMediaPaths: localMediaPaths,
        userId: userId,
        userName: userName,
        userAvatar: userAvatar,
        appVersion: appVersion,
      );

      if (state is FeedbackLoaded) {
        emit((state as FeedbackLoaded).copyWith(isSubmitting: false));
      }
      return true;
    } catch (e) {
      if (state is FeedbackLoaded) {
        emit(
          (state as FeedbackLoaded).copyWith(
            isSubmitting: false,
            submitError: e.toString(),
          ),
        );
      }
      return false;
    }
  }

  Future<void> toggleVote({
    required FeedbackItem item,
    required String userId,
  }) async {
    if (userId.isEmpty) return;
    if (item.userId == userId && item.isUpvoted) return;

    FeedbackLoaded? previousState;
    // Optimistic UI update
    if (state is FeedbackLoaded) {
      final currentLoaded = state as FeedbackLoaded;
      if (currentLoaded.pendingVoteIds.contains(item.id)) return;
      previousState = currentLoaded;
      final updatedList = currentLoaded.items.map((i) {
        if (i.id == item.id) {
          return i.upvoted(userId);
        }
        return i;
      }).toList();

      emit(
        currentLoaded.copyWith(
          items: updatedList,
          pendingVoteIds: {...currentLoaded.pendingVoteIds, item.id},
        ),
      );
    }

    try {
      await feedbackRepository.toggleVote(feedbackId: item.id, userId: userId);
      if (!isClosed && state is FeedbackLoaded) {
        final currentLoaded = state as FeedbackLoaded;
        final nextPending = Set<String>.from(currentLoaded.pendingVoteIds)
          ..remove(item.id);
        emit(currentLoaded.copyWith(pendingVoteIds: nextPending));
      }
    } catch (e) {
      if (!isClosed && previousState != null && state is FeedbackLoaded) {
        final nextPending = Set<String>.from(previousState.pendingVoteIds)
          ..remove(item.id);
        emit(previousState.copyWith(pendingVoteIds: nextPending));
      }
      throw Failure.fromException(e);
    }
  }

  Future<void> addComment({
    required String feedbackId,
    required String userId,
    required String userName,
    required String userAvatar,
    required String text,
    String? commentId,
  }) async {
    try {
      await feedbackRepository.addComment(
        feedbackId: feedbackId,
        userId: userId,
        userName: userName,
        userAvatar: userAvatar,
        text: text,
        commentId: commentId,
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<void> close() {
    _loadTimer?.cancel();
    _feedbackSubscription?.cancel();
    return super.close();
  }
}
