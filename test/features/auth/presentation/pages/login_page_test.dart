import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/features/auth/domain/models/account_deletion.dart';
import 'package:popverse/features/auth/domain/models/user_model.dart';
import 'package:popverse/features/auth/domain/repositories/auth_repository.dart';
import 'package:popverse/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:popverse/features/auth/presentation/pages/login_page.dart';

class _FakeAuthRepository implements AuthRepository {
  @override
  Stream<UserModel?> get user => const Stream.empty();

  @override
  Future<UserModel?> getCurrentUser() async => null;

  @override
  Future<UserModel?> signInWithGoogle() async => null;

  @override
  Future<void> signOut() async {}

  @override
  Future<void> deleteAccount({
    AccountDeletionProgressCallback? onProgress,
  }) async {}
}

void main() {
  testWidgets('legal links share one centred line right under the sentence', (
    tester,
  ) async {
    // The 360 dp wide phone where Privacy Policy used to drop to its own line.
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      BlocProvider(
        create: (_) => AuthCubit(authRepository: _FakeAuthRepository()),
        child: const MaterialApp(home: LoginPage()),
      ),
    );
    await tester.pump();

    final sentence = tester.getRect(find.text('By continuing you agree to our'));
    final terms = tester.getRect(find.widgetWithText(TextButton, 'Terms'));
    final privacy = tester.getRect(
      find.widgetWithText(TextButton, 'Privacy Policy'),
    );

    expect(privacy.center.dy, terms.center.dy);
    expect(terms.top, sentence.bottom);
    expect(sentence.center.dx, closeTo(180, 1));
    expect((terms.left + privacy.right) / 2, closeTo(180, 1));
    expect(terms.height, greaterThanOrEqualTo(48));
    expect(privacy.height, greaterThanOrEqualTo(48));
  });

  testWidgets('scrolls instead of overflowing on small screens and large text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    for (final size in const [Size(320, 568), Size(360, 780)]) {
      for (final scale in const [1.0, 2.0]) {
        tester.view.physicalSize = size * 3;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        await tester.pumpWidget(
          BlocProvider(
            key: UniqueKey(),
            create: (_) => AuthCubit(authRepository: _FakeAuthRepository()),
            child: const MaterialApp(home: LoginPage()),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull, reason: '$size x$scale');

        await tester.ensureVisible(find.text('Privacy Policy'));
        await tester.pump();
        expect(find.text('Privacy Policy').hitTestable(), findsOneWidget);
      }
    }
  });
}
