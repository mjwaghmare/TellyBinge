import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quick_actions/quick_actions.dart';

import '../../app/shell_navigation_page.dart';
import '../../features/auth/presentation/cubit/auth_cubit.dart';
import '../../features/auth/presentation/cubit/auth_state.dart';
import '../../features/auth/presentation/widgets/auth_required_view.dart';
import '../../features/feedback/presentation/pages/feedback_board_page.dart';

/// What a queued shortcut should do on this attempt.
enum PendingShortcutStep {
  /// Run it now.
  run,

  /// Keep it queued: the shell is on its way, or sign-in is still resolving.
  wait,

  /// Nobody is signed in: open guest mode and keep it queued for the shell.
  startGuest,

  /// Nothing will show the shell for it; forget it.
  drop,
}

/// Service managing Home Screen Quick Actions (iOS 3D/Haptic Touch & Android App Shortcuts).
class QuickActionsService {
  QuickActionsService._();
  static final QuickActionsService instance = QuickActionsService._();

  static const String actionUpNext = 'action_up_next';
  static const String actionSearch = 'action_search';
  static const String actionSurpriseMe = 'action_surprise_me';
  static const String actionFeedback = 'action_feedback';

  final QuickActions _quickActions = const QuickActions();
  GlobalKey<NavigatorState>? _navigatorKey;
  bool _isInitialized = false;
  bool? _lastAuthenticatedState;
  String? _pendingAction;

  /// Initializes the quick actions listener and sets the navigator key for routing.
  void initialize(GlobalKey<NavigatorState> navigatorKey) {
    _navigatorKey = navigatorKey;
    if (_isInitialized) return;
    _isInitialized = true;

    _quickActions.initialize((String shortcutType) {
      handleAction(shortcutType);
    });
  }

  /// The shortcuts for a signed-in user, or for everyone else.
  ///
  /// Signed-in users get Up Next first so the core tracking queue is one tap
  /// away; Search and Surprise Me only show public titles, so guests get them.
  @visibleForTesting
  static List<ShortcutItem> shortcutsFor({required bool isAuthenticated}) => [
    if (isAuthenticated)
      const ShortcutItem(
        type: actionUpNext,
        localizedTitle: 'Up Next',
        icon: 'ic_shortcut_up_next',
      ),
    const ShortcutItem(
      type: actionSearch,
      localizedTitle: 'Search',
      icon: 'ic_shortcut_search',
    ),
    const ShortcutItem(
      type: actionSurpriseMe,
      localizedTitle: 'Surprise Me',
      icon: 'ic_shortcut_surprise',
    ),
  ];

  /// What a queued shortcut should do now. Up Next, Search, and Surprise Me
  /// need the shell; on a cold launch it may not be built yet.
  @visibleForTesting
  static PendingShortcutStep nextStep({
    required String action,
    required bool shellReady,
    required bool hasUser,
    required AuthState authState,
  }) {
    final needsShell = action == actionUpNext ||
        action == actionSearch ||
        action == actionSurpriseMe;
    if (!needsShell || shellReady) return PendingShortcutStep.run;
    // Signed in, or already entering guest mode: the shell is on its way.
    if (hasUser || authState is AuthGuest || authState is AuthLoginLoading) {
      return PendingShortcutStep.wait;
    }
    if (authState is Unauthenticated) return PendingShortcutStep.startGuest;
    // Sign-in is still resolving; AuthGate retries once it settles.
    if (authState is AuthInitial || authState is AuthLoading) {
      return PendingShortcutStep.wait;
    }
    return PendingShortcutStep.drop;
  }

  /// Synchronizes quick actions based on the user's authentication state.
  Future<void> syncShortcuts({required bool isAuthenticated}) async {
    if (_lastAuthenticatedState == isAuthenticated) return;

    try {
      await _quickActions.setShortcutItems(
        shortcutsFor(isAuthenticated: isAuthenticated),
      );
      _lastAuthenticatedState = isAuthenticated;
    } catch (e) {
      debugPrint('QuickActionsService: Failed to set shortcut items: $e');
    }
  }

  /// Dispatches the selected action.
  void handleAction(String actionType) {
    _pendingAction = actionType;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _executePendingAction();
    });
  }

  /// Called when [ShellNavigationPage] mounts to consume any action queued during cold launch.
  void consumePendingAction() {
    if (_pendingAction == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _executePendingAction();
    });
  }

  void _executePendingAction() {
    final action = _pendingAction;
    if (action == null) return;

    final nav = _navigatorKey?.currentState;
    if (nav == null || !nav.mounted) {
      return;
    }

    final context = _navigatorKey?.currentContext;
    final isShellReady = ShellNavigationController.isReady;
    final hasActiveUser = FirebaseAuth.instance.currentUser != null;

    // Search and Surprise Me need ShellNavigationPage. A kept action runs
    // when the shell mounts (or, while sign-in resolves, when AuthGate
    // retries) via consumePendingAction().
    final authCubit = context != null && context.mounted
        ? context.read<AuthCubit>()
        : null;
    if (authCubit == null) return;
    switch (nextStep(
      action: action,
      shellReady: isShellReady,
      hasUser: hasActiveUser,
      authState: authCubit.state,
    )) {
      case PendingShortcutStep.wait:
        return;
      case PendingShortcutStep.startGuest:
        authCubit.continueAsGuest();
        return;
      case PendingShortcutStep.drop:
        _pendingAction = null;
        return;
      case PendingShortcutStep.run:
        break;
    }

    _pendingAction = null;

    switch (action) {
      case actionUpNext:
        _handleUpNext(nav, context);
        break;
      case actionSearch:
        _handleSearch(nav, context);
        break;
      case actionSurpriseMe:
        _handleSurpriseMe(nav);
        break;
      case actionFeedback:
        if (hasActiveUser) {
          _handleFeedback(nav);
        } else if (context != null && context.mounted) {
          nav.popUntil((route) => route.isFirst);
          AuthRequiredBottomSheet.show(
            context,
            title: 'Sign in to share feedback',
            subtitle: 'Sign in to view, vote, and submit community feature requests.',
            icon: Icons.feedback_outlined,
          );
        }
        break;
      default:
        debugPrint('QuickActionsService: Unknown shortcut type: $action');
    }
  }

  void _handleUpNext(NavigatorState nav, BuildContext? context) {
    bool poppedAny = false;
    nav.popUntil((route) {
      if (route.isFirst) return true;
      poppedAny = true;
      return false;
    });

    void triggerTabSwitch() {
      if (ShellNavigationController.onSwitchTab != null) {
        // Tab index 0 is Shows (Up Next) in ShellNavigationPage
        ShellNavigationController.switchToTab(0, subTab: 0);
      } else if (context != null && context.mounted) {
        final authCubit = context.read<AuthCubit>();
        if (authCubit.state is! Authenticated) {
          authCubit.continueAsGuest();
        }
      }
    }

    if (poppedAny) {
      WidgetsBinding.instance.addPostFrameCallback((_) => triggerTabSwitch());
    } else {
      triggerTabSwitch();
    }
  }

  void _handleSearch(NavigatorState nav, BuildContext? context) {
    bool poppedAny = false;
    nav.popUntil((route) {
      if (route.isFirst) return true;
      poppedAny = true;
      return false;
    });

    void triggerTabSwitch() {
      if (ShellNavigationController.onSwitchTab != null) {
        // Tab index 2 is SearchPage in ShellNavigationPage
        ShellNavigationController.switchToTab(2);
      } else if (context != null && context.mounted) {
        final authCubit = context.read<AuthCubit>();
        if (authCubit.state is! Authenticated) {
          authCubit.continueAsGuest();
        }
      }
    }

    if (poppedAny) {
      WidgetsBinding.instance.addPostFrameCallback((_) => triggerTabSwitch());
    } else {
      triggerTabSwitch();
    }
  }

  void _handleSurpriseMe(NavigatorState nav) {
    bool poppedAny = false;
    nav.popUntil((route) {
      if (route.isFirst) return true;
      poppedAny = true;
      return false;
    });

    void triggerSurpriseMe() {
      ShellNavigationController.showSurpriseMe();
    }

    if (poppedAny) {
      WidgetsBinding.instance.addPostFrameCallback((_) => triggerSurpriseMe());
    } else {
      triggerSurpriseMe();
    }
  }

  void _handleFeedback(NavigatorState nav) {
    nav.popUntil((route) => route.isFirst);
    nav.push(
      MaterialPageRoute(
        settings: const RouteSettings(name: '/feedback'),
        builder: (_) => const FeedbackBoardPage(),
      ),
    );
  }
}
