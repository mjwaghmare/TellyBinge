import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/services/quick_actions_service.dart';
import 'package:popverse/features/auth/presentation/cubit/auth_state.dart';

void main() {
  const upNext = QuickActionsService.actionUpNext;
  const search = QuickActionsService.actionSearch;
  const surprise = QuickActionsService.actionSurpriseMe;
  const feedback = QuickActionsService.actionFeedback;

  List<String> typesFor({required bool isAuthenticated}) => QuickActionsService
      .shortcutsFor(isAuthenticated: isAuthenticated)
      .map((item) => item.type)
      .toList();

  group('shortcutsFor', () {
    test('guests get Search and Surprise Me, not Up Next or Feedback', () {
      expect(typesFor(isAuthenticated: false), [search, surprise]);
    });

    test('signed-in users get Up Next first, not Feedback', () {
      expect(typesFor(isAuthenticated: true), [upNext, search, surprise]);
    });
  });

  group('nextStep', () {
    PendingShortcutStep step(
      String action, {
      bool shellReady = false,
      bool hasUser = false,
      required AuthState authState,
    }) => QuickActionsService.nextStep(
      action: action,
      shellReady: shellReady,
      hasUser: hasUser,
      authState: authState,
    );

    test('runs once the shell is ready', () {
      expect(
        step(surprise, shellReady: true, authState: AuthGuest()),
        PendingShortcutStep.run,
      );
    });

    test('a signed-out cold launch opens guest mode and keeps the action', () {
      expect(
        step(upNext, authState: Unauthenticated()),
        PendingShortcutStep.startGuest,
      );
      expect(
        step(surprise, authState: Unauthenticated()),
        PendingShortcutStep.startGuest,
      );
      expect(
        step(search, authState: Unauthenticated()),
        PendingShortcutStep.startGuest,
      );
    });

    test('waits while the shell is on its way', () {
      expect(
        step(surprise, hasUser: true, authState: AuthInitial()),
        PendingShortcutStep.wait,
      );
      expect(step(surprise, authState: AuthGuest()), PendingShortcutStep.wait);
    });

    test('waits while sign-in is still resolving', () {
      expect(step(surprise, authState: AuthInitial()), PendingShortcutStep.wait);
      expect(step(surprise, authState: AuthLoading()), PendingShortcutStep.wait);
    });

    test('Feedback never waits for the shell', () {
      expect(
        step(feedback, authState: Unauthenticated()),
        PendingShortcutStep.run,
      );
    });
  });
}
