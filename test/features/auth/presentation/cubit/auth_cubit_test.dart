import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/features/auth/domain/models/account_deletion.dart';
import 'package:popverse/features/auth/domain/models/user_model.dart';
import 'package:popverse/features/auth/domain/repositories/auth_repository.dart';
import 'package:popverse/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:popverse/features/auth/presentation/cubit/auth_state.dart';

class MockAuthRepository implements AuthRepository {
  final _userController = StreamController<UserModel?>.broadcast();
  UserModel? mockUser;
  bool shouldThrowGoogleSignIn = false;
  bool shouldCancelGoogleSignIn = false;
  bool shouldCancelDeleteAccount = false;
  bool shouldThrowDeleteAccount = false;
  int signOutCallCount = 0;
  int deleteAccountCallCount = 0;

  void emitUser(UserModel? user) {
    mockUser = user;
    _userController.add(user);
  }

  @override
  Stream<UserModel?> get user => _userController.stream;

  @override
  Future<UserModel?> getCurrentUser() async => mockUser;

  @override
  Future<UserModel?> signInWithGoogle() async {
    if (shouldCancelGoogleSignIn) {
      return null;
    }
    if (shouldThrowGoogleSignIn) {
      throw Exception('Network connection failed');
    }
    return mockUser;
  }

  @override
  Future<void> signOut() async {
    signOutCallCount++;
  }

  Object? deleteAccountError;

  @override
  Future<void> deleteAccount({
    AccountDeletionProgressCallback? onProgress,
  }) async {
    deleteAccountCallCount++;
    onProgress?.call(const AccountDeletionProgress(AccountDeletionStep.verify));
    if (shouldCancelDeleteAccount) {
      throw const AccountDeletionCancelled();
    }
    if (shouldThrowDeleteAccount) {
      throw const AccountDeletionFailed(dataRemoved: true);
    }
    final error = deleteAccountError;
    if (error != null) throw error;
    onProgress?.call(
      const AccountDeletionProgress(
        AccountDeletionStep.account,
        done: 1,
        total: 1,
      ),
    );
    // Like Firebase: deleting the account signs it out.
    emitUser(null);
  }

  void dispose() {
    _userController.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthRepository repository;
  late AuthCubit cubit;

  final testUser = UserModel(
    uid: 'user_123',
    email: 'test@example.com',
    displayName: 'Test User',
    photoUrl: 'https://example.com/avatar.png',
  );

  setUp(() {
    repository = MockAuthRepository();
    cubit = AuthCubit(authRepository: repository);
  });

  tearDown(() async {
    await cubit.close();
    repository.dispose();
  });

  group('AuthCubit account operations and security trust flows', () {
    test('Google sign-in cancellation is a silent no-op for unauthenticated user', () async {
      repository.emitUser(null);
      await pumpEventQueue();

      expect(cubit.state, isA<Unauthenticated>());

      final states = <AuthState>[];
      final sub = cubit.stream.listen(states.add);

      repository.shouldCancelGoogleSignIn = true;
      await cubit.signInWithGoogle();
      await pumpEventQueue();

      // Should transition through loading to Unauthenticated, never AuthError
      expect(states, [
        isA<AuthLoginLoading>(),
        isA<Unauthenticated>(),
      ]);
      expect(cubit.state, isA<Unauthenticated>());

      await sub.cancel();
    });

    test('Google sign-in cancellation is a silent no-op for guest user', () async {
      cubit.continueAsGuest();
      expect(cubit.state, isA<AuthGuest>());

      final states = <AuthState>[];
      final sub = cubit.stream.listen(states.add);

      repository.shouldCancelGoogleSignIn = true;
      await cubit.signInWithGoogle();
      await pumpEventQueue();

      // Should return back to AuthGuest silently without AuthError
      expect(states, [
        predicate<AuthState>((s) => s is AuthLoginLoading && s.isGuest),
        isA<AuthGuest>(),
      ]);
      expect(cubit.state, isA<AuthGuest>());

      await sub.cancel();
    });

    test('signOut transitions directly to Unauthenticated without emitting AuthLoading', () async {
      repository.emitUser(testUser);
      await pumpEventQueue();

      expect(cubit.state, isA<Authenticated>());

      final states = <AuthState>[];
      final sub = cubit.stream.listen(states.add);

      await cubit.signOut();
      await pumpEventQueue();

      // Must be visually instant: only Unauthenticated emitted, no AuthLoading
      expect(states, [isA<Unauthenticated>()]);
      expect(repository.signOutCallCount, equals(1));

      await sub.cancel();
    });

    test('deleteAccount cancellation rethrows and keeps the user signed in', () async {
      repository.emitUser(testUser);
      await pumpEventQueue();

      final states = <AuthState>[];
      final sub = cubit.stream.listen(states.add);

      repository.shouldCancelDeleteAccount = true;
      await expectLater(
        cubit.deleteAccount(),
        throwsA(isA<AccountDeletionCancelled>()),
      );
      await pumpEventQueue();

      expect(states, isEmpty);
      expect(cubit.state, isA<Authenticated>());
      expect(repository.deleteAccountCallCount, equals(1));

      await sub.cancel();
    });

    test('deleteAccount reports progress and holds the sign-out until completed', () async {
      repository.emitUser(testUser);
      await pumpEventQueue();

      final states = <AuthState>[];
      final sub = cubit.stream.listen(states.add);
      final progress = <AccountDeletionProgress>[];

      await cubit.deleteAccount(onProgress: progress.add);
      await pumpEventQueue();

      // The account is gone, but the sheet is still showing the result.
      expect(states, isEmpty);
      expect(cubit.state, isA<Authenticated>());
      expect(progress.map((p) => p.step), [
        AccountDeletionStep.verify,
        AccountDeletionStep.account,
      ]);
      expect(progress.last.overallFraction, 1.0);

      await cubit.completeAccountDeletion();
      await pumpEventQueue();
      expect(states, [isA<Unauthenticated>()]);

      await sub.cancel();
    });

    test('deleteAccount failure rethrows without an AuthError', () async {
      repository.emitUser(testUser);
      await pumpEventQueue();

      final states = <AuthState>[];
      final sub = cubit.stream.listen(states.add);

      repository.shouldThrowDeleteAccount = true;
      await expectLater(
        cubit.deleteAccount(),
        throwsA(
          isA<AccountDeletionFailed>().having(
            (e) => e.dataRemoved,
            'dataRemoved',
            isTrue,
          ),
        ),
      );
      await pumpEventQueue();
      expect(states, isEmpty);

      // A later sign-out is no longer held back.
      repository.emitUser(null);
      await pumpEventQueue();
      expect(states, [isA<Unauthenticated>()]);

      await sub.cancel();
    });

    test('deleteAccount wraps unexpected errors as AccountDeletionFailed', () async {
      repository.emitUser(testUser);
      await pumpEventQueue();

      repository.deleteAccountError = StateError('boom');
      await expectLater(
        cubit.deleteAccount(),
        throwsA(
          isA<AccountDeletionFailed>().having(
            (e) => e.dataRemoved,
            'dataRemoved',
            isFalse,
          ),
        ),
      );
    });
  });
}
