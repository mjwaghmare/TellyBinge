import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:popverse/core/constants/app_storage_keys.dart';
import 'package:popverse/features/auth/domain/models/account_deletion.dart';
import 'package:popverse/features/auth/domain/models/user_model.dart';
import 'package:popverse/features/auth/domain/repositories/auth_repository.dart';
import 'package:popverse/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:popverse/features/auth/presentation/cubit/auth_state.dart';
import 'package:popverse/features/auth/presentation/widgets/auth_required_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockAuthRepository implements AuthRepository {
  @override
  Stream<UserModel?> get user => Stream.value(null);

  @override
  Future<UserModel?> getCurrentUser() async => null;

  Object? signInError;
  UserModel? signInUser;

  @override
  Future<UserModel?> signInWithGoogle() async {
    if (signInError != null) throw signInError!;
    return signInUser;
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<void> deleteAccount({AccountDeletionProgressCallback? onProgress}) async {}
}

void main() {
  group('Guest Mode Tests', () {
    test('AuthCubit continueAsGuest emits AuthGuest state', () async {
      final repo = MockAuthRepository();
      final cubit = AuthCubit(authRepository: repo);

      await Future<void>.delayed(const Duration(milliseconds: 50));

      cubit.continueAsGuest();
      expect(cubit.state, isA<AuthGuest>());
      await cubit.close();
    });

    test('AuthCubit persists guest mode across restarts and clears on sign-in', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = MockAuthRepository();

      final firstCubit = AuthCubit(authRepository: repo, prefs: prefs);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(firstCubit.state, isA<Unauthenticated>());

      firstCubit.continueAsGuest();
      expect(firstCubit.state, isA<AuthGuest>());
      expect(prefs.getBool(AppStorageKeys.isGuestMode), isTrue);
      await firstCubit.close();

      // Simulate cold restart with no signed-in user.
      final restartedCubit = AuthCubit(authRepository: repo, prefs: prefs);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(restartedCubit.state, isA<AuthGuest>());

      // Signing in clears the persisted guest flag.
      repo.signInUser = const UserModel(
        uid: 'u1',
        email: 'test@example.com',
        displayName: 'Test User',
        photoUrl: '',
      );
      await restartedCubit.signInWithGoogle();
      expect(restartedCubit.state, isA<Authenticated>());
      expect(prefs.getBool(AppStorageKeys.isGuestMode), isNull);
      await restartedCubit.close();
    });

    test(
      'AuthCubit preserves AuthGuest if Google sign-in is cancelled',
      () async {
        final repo = MockAuthRepository();
        final cubit = AuthCubit(authRepository: repo);

        await Future<void>.delayed(const Duration(milliseconds: 50));
        cubit.continueAsGuest();
        expect(cubit.state, isA<AuthGuest>());

        await cubit.signInWithGoogle();
        expect(cubit.state, isA<AuthGuest>());
        await cubit.close();
      },
    );

    testWidgets(
      'AuthRequiredView renders title, features, and sign in button',
      (tester) async {
        final repo = MockAuthRepository();
        final cubit = AuthCubit(authRepository: repo);

        await tester.pumpWidget(
          MaterialApp(
            home: BlocProvider<AuthCubit>.value(
              value: cubit,
              child: const Scaffold(
                body: AuthRequiredView(
                  icon: Icons.tv_rounded,
                  title: 'Track TV Shows',
                  subtitle: 'Never miss an episode.',
                  features: ['Feature 1', 'Feature 2'],
                ),
              ),
            ),
          ),
        );

        expect(find.text('Track TV Shows'), findsOneWidget);
        expect(find.text('Never miss an episode.'), findsOneWidget);
        expect(find.text('Feature 1'), findsOneWidget);
        expect(find.text('Feature 2'), findsOneWidget);
        expect(find.text('Continue with Google'), findsOneWidget);

        await cubit.close();
      },
    );

    testWidgets('AuthRequiredBottomSheet renders modal and sign in button', (
      tester,
    ) async {
      final repo = MockAuthRepository();
      final cubit = AuthCubit(authRepository: repo);

      await tester.pumpWidget(
        BlocProvider<AuthCubit>.value(
          value: cubit,
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () {
                    AuthRequiredBottomSheet.show(
                      context,
                      title: 'Sign in to Track',
                      subtitle: 'Sign in to add items to your watchlist.',
                    );
                  },
                  child: const Text('Open Sheet'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      expect(find.text('Sign in to Track'), findsOneWidget);
      expect(
        find.text('Sign in to add items to your watchlist.'),
        findsOneWidget,
      );
      expect(find.text('Continue with Google'), findsOneWidget);

      await cubit.close();
    });

    /// Opens the sheet over a page that has its own sign-in button, like the
    /// guest tabs.
    Future<AuthCubit> openSheet(WidgetTester tester, {Object? error}) async {
      final cubit = AuthCubit(
        authRepository: MockAuthRepository()..signInError = error,
      );
      addTearDown(cubit.close);
      await tester.pumpWidget(
        BlocProvider<AuthCubit>.value(
          value: cubit,
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => Column(
                  children: [
                    const AuthGoogleSignInButton(),
                    TextButton(
                      onPressed: () => AuthRequiredBottomSheet.show(
                        context,
                        title: 'Sign in to track shows',
                        subtitle: 'Keep your progress.',
                      ),
                      child: const Text('Open sheet'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      cubit.continueAsGuest();
      await tester.pump();
      await tester.tap(find.text('Open sheet'));
      await tester.pumpAndSettle();
      return cubit;
    }

    testWidgets('"Not now" closes the sign-in sheet and nothing else', (
      tester,
    ) async {
      final cubit = await openSheet(tester);
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();

      expect(find.text('Sign in to track shows'), findsNothing);
      expect(find.text('Open sheet'), findsOneWidget);
      expect(cubit.state, isA<AuthGuest>());
    });

    testWidgets('a failed sign-in is explained inside the sheet', (
      tester,
    ) async {
      final cubit = await openSheet(tester, error: Exception('boom'));
      String? message;
      final sub = cubit.stream.listen((s) {
        if (s is AuthError) message = s.message;
      });
      addTearDown(sub.cancel);
      await tester.tap(
        find.descendant(
          of: find.byType(AuthRequiredBottomSheet),
          matching: find.text('Continue with Google'),
        ),
      );
      await tester.pumpAndSettle();

      expect(message, isNotNull);
      expect(
        find.descendant(
          of: find.byType(AuthRequiredBottomSheet),
          matching: find.text(message!),
        ),
        findsOneWidget,
      );
      expect(find.byType(SnackBar), findsNothing);
    });
  });
}
