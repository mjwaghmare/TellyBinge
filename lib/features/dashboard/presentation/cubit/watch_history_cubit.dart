import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/failures.dart';
import '../../data/repositories/watch_history_repository_impl.dart';
import '../../domain/repositories/watch_history_repository.dart';

import '../../domain/models/watch_history_item.dart';

abstract class WatchHistoryState extends Equatable {
  const WatchHistoryState();

  @override
  List<Object?> get props => [];
}

class WatchHistoryInitial extends WatchHistoryState {}

class WatchHistoryLoading extends WatchHistoryState {}

class WatchHistoryLoaded extends WatchHistoryState {
  final List<WatchHistoryItem> history;

  const WatchHistoryLoaded(this.history);

  @override
  List<Object?> get props => [history];
}

class WatchHistoryError extends WatchHistoryState {
  final Failure failure;
  String get message => failure.message;

  WatchHistoryError(Object error)
      : failure = error is Failure ? error : Failure.fromException(error);

  @override
  List<Object?> get props => [failure];
}

class WatchHistoryCubit extends Cubit<WatchHistoryState> {
  final WatchHistoryRepository _repository;
  StreamSubscription? _historySubscription;
  String? _currentUid;

  /// Latest history from the repository, before pending removals are hidden.
  List<WatchHistoryItem> _latestHistory = const [];

  /// Un-watches waiting out their undo window, keyed by history item id.
  final Map<String, _PendingUnwatch> _pendingUnwatches = {};

  /// Items whose un-watch has been sent, kept hidden until the history
  /// stream drops them so they don't flash back in the meantime.
  final Set<String> _committedUnwatchIds = {};

  WatchHistoryCubit({WatchHistoryRepository? repository})
    : _repository = repository ?? WatchHistoryRepositoryImpl(),
      super(WatchHistoryInitial());

  void init(String uid) {
    if (_currentUid == uid) return;
    _currentUid = uid;
    _listenToHistory();
  }

  void _listenToHistory() {
    _historySubscription?.cancel();
    if (_currentUid == null) return;

    emit(WatchHistoryLoading());

    try {
      _historySubscription = _repository
          .watchRecentHistory(_currentUid!, days: 7)
          .listen(
            (history) {
              if (isClosed) return;
              _latestHistory = history;
              final ids = history.map((h) => h.id).toSet();
              _committedUnwatchIds.removeWhere((id) => !ids.contains(id));
              _emitVisibleHistory();
            },
            onError: (e) {
              if (isClosed) return;
              debugPrint('Error listening to history: $e');
              emit(WatchHistoryError(Failure.fromException(e)));
            },
          );
    } catch (e) {
      if (!isClosed) {
        emit(WatchHistoryError(Failure.fromException(e)));
      }
    }
  }

  void _emitVisibleHistory() {
    if (isClosed) return;
    if (_pendingUnwatches.isEmpty && _committedUnwatchIds.isEmpty) {
      emit(WatchHistoryLoaded(_latestHistory));
      return;
    }
    emit(
      WatchHistoryLoaded(
        _latestHistory
            .where(
              (h) =>
                  !_pendingUnwatches.containsKey(h.id) &&
                  !_committedUnwatchIds.contains(h.id),
            )
            .toList(),
      ),
    );
  }

  /// Hides [item] right away and runs [commit] (the real un-watch) after
  /// [delay], unless [cancelPendingUnwatch] is called first. Mirrors the
  /// staged "Stop watching" flow so an undo never has to rewrite data.
  void stageUnwatch(
    WatchHistoryItem item, {
    required Future<void> Function() commit,
    Duration delay = const Duration(seconds: 4),
  }) {
    _pendingUnwatches[item.id]?.timer.cancel();
    late final _PendingUnwatch pending;
    pending = _PendingUnwatch(
      commit: commit,
      timer: Timer(delay, () => _commitUnwatch(item.id, pending)),
    );
    _pendingUnwatches[item.id] = pending;
    _emitVisibleHistory();
  }

  /// Undo: drops the pending un-watch and shows the item again. Returns false
  /// if it was already sent.
  bool cancelPendingUnwatch(String id) {
    final pending = _pendingUnwatches.remove(id);
    if (pending == null) return false;
    pending.timer.cancel();
    _emitVisibleHistory();
    return true;
  }

  /// Commits a staged un-watch right away, used when its UNDO snackbar
  /// closes. No-op if nothing is pending for [id].
  void commitPendingUnwatch(String id) {
    final pending = _pendingUnwatches[id];
    if (pending == null) return;
    pending.timer.cancel();
    unawaited(_commitUnwatch(id, pending));
  }

  Future<void> _commitUnwatch(String id, _PendingUnwatch pending) async {
    if (_pendingUnwatches[id] != pending) return;
    _pendingUnwatches.remove(id);
    _committedUnwatchIds.add(id);
    try {
      await pending.commit();
    } catch (e) {
      // The watchlist cubit reports the failure; show the item again.
      debugPrint('Error un-watching history item $id: $e');
      _committedUnwatchIds.remove(id);
      _emitVisibleHistory();
    }
  }

  @override
  Future<void> close() {
    _historySubscription?.cancel();
    // Leaving the screen inside the undo window still applies the un-watch.
    for (final pending in _pendingUnwatches.values) {
      pending.timer.cancel();
      unawaited(pending.commit().catchError((_) {}));
    }
    _pendingUnwatches.clear();
    return super.close();
  }
}

class _PendingUnwatch {
  final Future<void> Function() commit;
  final Timer timer;

  _PendingUnwatch({required this.commit, required this.timer});
}
