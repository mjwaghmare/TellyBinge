import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/services/notification_service.dart';
import '../../domain/models/account_deletion.dart';
import '../../domain/repositories/auth_repository.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final AuthRepository authRepository;
  StreamSubscription? _userSubscription;

  /// True while an account is being deleted: the sign-out that deleting the
  /// account causes is held back until [completeAccountDeletion], so the
  /// deletion sheet can finish showing its result.
  bool _deletingAccount = false;

  AuthCubit({required this.authRepository}) : super(AuthInitial()) {
    _monitorAuthState();
  }

  void _monitorAuthState() {
    emit(AuthLoading());
    _userSubscription?.cancel();
    _userSubscription = authRepository.user.listen(
      (user) {
        if (user != null) {
          emit(Authenticated(user));
          if (defaultTargetPlatform == TargetPlatform.iOS) {
            if (user.isAdmin) {
              unawaited(
                NotificationService().scheduleReinstallReminderIfNeeded(
                  isAdmin: true,
                ),
              );
            } else {
              unawaited(NotificationService().cancelReinstallReminders());
            }
          }
        } else {
          if (_deletingAccount) return;
          emit(Unauthenticated());
          if (defaultTargetPlatform == TargetPlatform.iOS) {
            unawaited(NotificationService().cancelReinstallReminders());
          }
        }
      },
      onError: (error) {
        emit(AuthError(Failure.fromException(error)));
      },
    );
  }

  void continueAsGuest() {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      unawaited(NotificationService().cancelReinstallReminders());
    }
    emit(AuthGuest());
  }

  Future<void> signInWithGoogle() async {
    final wasGuest =
        state is AuthGuest ||
        (state is AuthLoginLoading && (state as AuthLoginLoading).isGuest);
    emit(AuthLoginLoading(isGuest: wasGuest));
    try {
      final user = await authRepository.signInWithGoogle();
      if (user == null) {
        if (wasGuest) {
          emit(AuthGuest());
        } else {
          emit(Unauthenticated()); // User cancelled login
        }
      } else {
        emit(Authenticated(user));
      }
    } catch (e) {
      if (wasGuest) {
        emit(AuthError(Failure.fromException(e), isGuest: true));
        emit(AuthGuest());
      } else {
        emit(AuthError(Failure.fromException(e)));
      }
    }
  }

  Future<void> signOut() async {
    try {
      await authRepository.signOut();
      // The watchlist streams close on sign-out, so nothing would resubmit or
      // cancel what is already scheduled for this account.
      try {
        await NotificationService().clearForSignOut();
      } catch (_) {}
      emit(Unauthenticated());
    } catch (e) {
      emit(AuthError(Failure.fromException(e)));
    }
  }

  /// Deletes the account and everything stored for it, reporting each step
  /// to [onProgress]. The state stays as it is: call
  /// [completeAccountDeletion] once the result has been shown.
  ///
  /// Throws [AccountDeletionCancelled] or [AccountDeletionFailed]; any other
  /// error is turned into [AccountDeletionFailed].
  Future<void> deleteAccount({
    AccountDeletionProgressCallback? onProgress,
  }) async {
    _deletingAccount = true;
    try {
      await authRepository.deleteAccount(onProgress: onProgress);
    } on AccountDeletionCancelled {
      _deletingAccount = false;
      rethrow;
    } on AccountDeletionFailed {
      _deletingAccount = false;
      rethrow;
    } catch (e) {
      _deletingAccount = false;
      throw AccountDeletionFailed(cause: e);
    }
  }

  /// Signs the app out after [deleteAccount] succeeded.
  Future<void> completeAccountDeletion() async {
    _deletingAccount = false;
    // The watchlist streams are gone, so nothing would cancel what is
    // already scheduled for this account.
    try {
      await NotificationService().clearForSignOut();
    } catch (_) {}
    emit(Unauthenticated());
  }

  @override
  Future<void> close() {
    _userSubscription?.cancel();
    return super.close();
  }
}
