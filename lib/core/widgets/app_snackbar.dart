import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import 'app_nav_buttons.dart';
import '../theme/app_radius.dart';

enum AppSnackbarType { info, success, error }

class AppSnackbar {
  AppSnackbar._();

  /// How long a snackbar with an action (UNDO, View card) stays up.
  static const Duration actionDuration = Duration(seconds: 8);

  /// Backstop delay for a change held behind an UNDO snackbar. The change is
  /// normally committed by the snackbar's `onDismissed` the moment it closes;
  /// this timer only matters if it never does. With TalkBack the snackbar stays
  /// until dismissed, so the backstop is long.
  static Duration undoCommitDelay(BuildContext context) =>
      MediaQuery.accessibleNavigationOf(context)
          ? const Duration(minutes: 10)
          : actionDuration + const Duration(seconds: 2);

  static ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _current;
  static ScaffoldMessengerState? _currentMessenger;
  static final List<VoidCallback> _whenClosed = [];

  static bool get isShowing =>
      _current != null && (_currentMessenger?.mounted ?? false);

  /// Runs [callback] once the snackbar on screen, and any that replaces it,
  /// has closed. For messages that must not cut an Undo short.
  static void whenClosed(VoidCallback callback) => _whenClosed.add(callback);

  /// [onDismissed] runs when a snackbar with an action closes without the
  /// action being used (timeout, swipe, Dismiss, or replaced by another).
  static void show(
    BuildContext context, {
    required String message,
    required AppSnackbarType type,
    IconData? icon,
    Duration duration = const Duration(seconds: 3),
    String? actionLabel,
    VoidCallback? onAction,
    VoidCallback? onDismissed,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    final hasAction = actionLabel != null && onAction != null;
    // Screen-reader users need time to find the action: keep it up until
    // they act or dismiss it.
    final persist = hasAction && MediaQuery.accessibleNavigationOf(context);
    var actionTaken = false;
    final controller = messenger.showSnackBar(
      create(
        context,
        message: message,
        type: type,
        icon: icon,
        duration: duration,
        actionLabel: actionLabel,
        persist: persist,
        onAction: onAction != null
            ? () {
                actionTaken = true;
                messenger.hideCurrentSnackBar();
                onAction();
              }
            : null,
        onClose: persist ? messenger.hideCurrentSnackBar : null,
      ),
    );
    _current = controller;
    _currentMessenger = messenger;
    controller.closed.then((_) {
      // A newer snackbar has taken its place: wait for that one instead.
      if (!identical(_current, controller)) return;
      _current = null;
      final waiting = List.of(_whenClosed);
      _whenClosed.clear();
      for (final callback in waiting) {
        callback();
      }
    });
    if (onDismissed != null) {
      controller.closed.then((_) {
        if (!actionTaken) onDismissed();
      });
    }
  }

  static void showWithAction(
    BuildContext context, {
    required String message,
    required String actionLabel,
    required VoidCallback onAction,
    VoidCallback? onDismissed,
    AppSnackbarType type = AppSnackbarType.info,
    Duration duration = actionDuration,
  }) {
    show(
      context,
      message: message,
      type: type,
      duration: duration,
      actionLabel: actionLabel,
      onAction: onAction,
      onDismissed: onDismissed,
    );
  }

  static void showInfo(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 3),
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    show(
      context,
      message: message,
      type: AppSnackbarType.info,
      duration: duration,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  static void showSuccess(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 3),
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    show(
      context,
      message: message,
      type: AppSnackbarType.success,
      duration: duration,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  static void showError(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 3),
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    show(
      context,
      message: message,
      type: AppSnackbarType.error,
      duration: duration,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  static SnackBar create(
    BuildContext context, {
    required String message,
    required AppSnackbarType type,
    IconData? icon,
    Duration duration = const Duration(seconds: 3),
    String? actionLabel,
    VoidCallback? onAction,
    bool persist = false,
    VoidCallback? onClose,
  }) {
    final isLight = AppColors.isLight(context);
    final hasAction = actionLabel != null && onAction != null;

    final (Color accentColor, IconData typeIcon) = switch (type) {
      AppSnackbarType.info => (context.primary, Icons.info_outline_rounded),
      AppSnackbarType.success => (
        AppColors.success,
        Icons.check_circle_outline_rounded,
      ),
      AppSnackbarType.error => (AppColors.error, Icons.error_outline_rounded),
    };

    return SnackBar(
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      backgroundColor: Colors.transparent,
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      duration: duration,
      persist: persist,
      content: Container(
        // With an action the 48 dp button sets the height, so trim padding.
        padding: hasAction
            ? const EdgeInsets.fromLTRB(
                AppSpacing.sm,
                AppSpacing.micro,
                AppSpacing.xxs,
                AppSpacing.micro,
              )
            : const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
        decoration: BoxDecoration(
          color: context.palette.surfaceOverlay,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(
            color: context.palette.border,
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isLight ? 0.08 : 0.4),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(icon ?? typeIcon, color: accentColor, size: 15),
            ),
            AppSpacing.gapW8,
            Expanded(
              child: Text(
                message,
                style: AppTextStyles.xsMedium.copyWith(
                  color: context.textPrimary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (hasAction) ...[
              AppSpacing.gapW4,
              // A real button: 48 dp target and a button role for TalkBack.
              TextButton(
                onPressed: onAction,
                style: TextButton.styleFrom(
                  foregroundColor: context.primary,
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: AppTextStyles.smBold,
                ),
                child: Text(actionLabel),
              ),
            ],
            if (onClose != null)
              AppCloseButton(tooltip: 'Dismiss', onPressed: onClose),
          ],
        ),
      ),
    );
  }
}
