import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/app_storage_keys.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/services/notification_service.dart';
import '../../domain/models/account_deletion.dart';
import '../../domain/repositories/auth_repository.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final AuthRepository authRepository;
  final SharedPreferences? prefs;
  StreamSubscription? _userSubscription;

  /// True while an account is being deleted: the sign-out that deleting the
  /// account causes is held back until [completeAccountDeletion], so the
  /// deletion sheet can finish showing its result.
  bool _deletingAccount = false;

  AuthCubit({required this.authRepository, this.prefs}) : super(AuthInitial()) {
    _monitorAuthState();
  }

  void _setGuestMode(bool value) {
    final p = prefs;
    if (p == null) return;
    if (value) {
      unawaited(p.setBool(AppStorageKeys.isGuestMode, true));
    } else {
      unawaited(p.remove(AppStorageKeys.isGuestMode));
    }
  }

  bool get _isPersistedGuest =>
      prefs?.getBool(AppStorageKeys.isGuestMode) ?? false;

  void _monitorAuthState() {
    emit(AuthLoading());
    _userSubscription?.cancel();
    _userSubscription = authRepository.user.listen(
      (user) {
        if (user != null) {
          _setGuestMode(false);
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
          emit(_isPersistedGuest ? AuthGuest() : Unauthenticated());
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
    _setGuestMode(true);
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
        _setGuestMode(false);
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
      _setGuestMode(false);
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
    _setGuestMode(false);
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
