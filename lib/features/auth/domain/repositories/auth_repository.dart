import '../models/account_deletion.dart';
import '../models/user_model.dart';

abstract class AuthRepository {
  Stream<UserModel?> get user;
  Future<UserModel?> signInWithGoogle();
  Future<void> signOut();

  /// Erases everything the signed-in user has stored, then the account
  /// itself, reporting each step to [onProgress].
  ///
  /// Throws [AccountDeletionCancelled] if the user backs out of confirming
  /// who they are (nothing is deleted then), or [AccountDeletionFailed].
  Future<void> deleteAccount({AccountDeletionProgressCallback? onProgress});
  Future<UserModel?> getCurrentUser();
}
