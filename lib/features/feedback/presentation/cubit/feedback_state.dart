import 'package:equatable/equatable.dart';
import '../../domain/models/feedback_item.dart';

abstract class FeedbackState extends Equatable {
  const FeedbackState();

  @override
  List<Object?> get props => [];
}

class FeedbackInitial extends FeedbackState {}

class FeedbackLoading extends FeedbackState {}

class FeedbackLoaded extends FeedbackState {
  final List<FeedbackItem> items;
  final bool isSubmitting;
  final String? submitError;
  final Set<String> pendingVoteIds;

  const FeedbackLoaded({
    required this.items,
    this.isSubmitting = false,
    this.submitError,
    this.pendingVoteIds = const {},
  });

  FeedbackLoaded copyWith({
    List<FeedbackItem>? items,
    bool? isSubmitting,
    String? submitError,
    Set<String>? pendingVoteIds,
  }) {
    return FeedbackLoaded(
      items: items ?? this.items,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      submitError: submitError,
      pendingVoteIds: pendingVoteIds ?? this.pendingVoteIds,
    );
  }

  @override
  List<Object?> get props => [items, isSubmitting, submitError, pendingVoteIds];
}

class FeedbackError extends FeedbackState {
  final String message;

  const FeedbackError(this.message);

  @override
  List<Object?> get props => [message];
}
