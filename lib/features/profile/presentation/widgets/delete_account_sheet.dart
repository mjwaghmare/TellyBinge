import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/app_haptics.dart';
import '../../../../core/sync/sync_status_cubit.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../auth/domain/models/account_deletion.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../../../custom_lists/presentation/cubit/custom_lists_cubit.dart';
import '../../../dashboard/presentation/cubit/tv_show_watchlist_cubit.dart';
import '../../../movies/presentation/cubit/movie_watchlist_cubit.dart';

/// Runs the deletion, reporting each step to the callback it is given.
typedef AccountDeleter =
    Future<void> Function(AccountDeletionProgressCallback onProgress);

enum _Phase { confirm, deleting, done, failed }

/// Confirms an account deletion (the user types DELETE), then shows it
/// running step by step until the account is gone.
class DeleteAccountSheet extends StatefulWidget {
  final AccountDeleter onDelete;

  /// How long the finished state stays up before the sheet closes itself.
  /// There is no button: the sheet always closes on its own.
  final Duration doneHold;

  const DeleteAccountSheet({
    super.key,
    required this.onDelete,
    this.doneHold = const Duration(milliseconds: 1800),
  });

  /// The word the user types to confirm.
  static const String confirmWord = 'DELETE';

  /// Shows the sheet for the signed-in user and, once the account is gone,
  /// returns to the first screen and signs the app out.
  static Future<void> show(BuildContext context) async {
    unawaited(AppHaptics.mediumImpact());
    final authCubit = context.read<AuthCubit>();
    final navigator = Navigator.of(context);
    final feeds = _LiveFeeds.of(context);
    final authState = authCubit.state;
    final uid = authState is Authenticated ? authState.user.uid : null;
    final deleted = await AppBottomSheet.show<bool>(
      context,
      isScrollControlled: true,
      useSafeArea: true,
      // Dragging would close it mid-deletion; the close button and back
      // gesture are guarded instead.
      enableDrag: false,
      builder: (_) => DeleteAccountSheet(
        onDelete: (onProgress) async {
          // Stop the live library feeds first: otherwise every deleted
          // document re-runs reminders, widget sync and achievements on the
          // main thread, which froze slower phones.
          feeds.stop();
          try {
            await authCubit.deleteAccount(onProgress: onProgress);
          } catch (_) {
            // The account is still here: bring its library back live.
            if (uid != null) feeds.start(uid);
            rethrow;
          }
        },
      ),
    );
    if (deleted != true) return;
    navigator.popUntil((route) => route.isFirst);
    await authCubit.completeAccountDeletion();
    if (navigator.mounted) {
      AppSnackbar.showSuccess(navigator.context, 'Your account was deleted.');
    }
  }

  @override
  State<DeleteAccountSheet> createState() => _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends State<DeleteAccountSheet> {
  final _controller = TextEditingController();
  _Phase _phase = _Phase.confirm;
  AccountDeletionProgress _progress = const AccountDeletionProgress(
    AccountDeletionStep.verify,
  );

  /// The last count reported for each step, kept so finished steps can
  /// show how much they removed.
  final Map<AccountDeletionStep, AccountDeletionProgress> _stepProgress = {};
  String? _notice;
  String? _error;
  Timer? _closeTimer;

  bool get _typedConfirmWord =>
      _controller.text.trim().toUpperCase() == DeleteAccountSheet.confirmWord;

  @override
  void initState() {
    super.initState();
    var wasTyped = false;
    _controller.addListener(() {
      final typed = _typedConfirmWord;
      // Close the keyboard the moment the word is complete, so the Delete
      // button is in view. Only on that change: tapping the field again to
      // edit keeps the keyboard up.
      if (typed && !wasTyped) FocusManager.instance.primaryFocus?.unfocus();
      wasTyped = typed;
      setState(() {});
    });
  }

  @override
  void dispose() {
    _closeTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    FocusScope.of(context).unfocus();
    unawaited(AppHaptics.heavyImpact());
    setState(() {
      _phase = _Phase.deleting;
      _notice = null;
      _error = null;
      _progress = const AccountDeletionProgress(AccountDeletionStep.verify);
      _stepProgress.clear();
    });

    try {
      await widget.onDelete((progress) {
        if (!mounted) return;
        setState(() {
          _progress = progress;
          _stepProgress[progress.step] = progress;
        });
      });
    } on AccountDeletionCancelled {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.confirm;
        _notice = 'Deletion cancelled. Nothing was deleted.';
      });
      return;
    } on AccountDeletionFailed catch (e) {
      if (!mounted) return;
      unawaited(AppHaptics.vibrate());
      setState(() {
        _phase = _Phase.failed;
        _error = e.message;
      });
      return;
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.failed;
        _error = const AccountDeletionFailed().message;
      });
      return;
    }

    if (!mounted) return;
    unawaited(AppHaptics.mediumImpact());
    setState(() => _phase = _Phase.done);
    _closeTimer = Timer(widget.doneHold, _finish);
  }

  void _finish() {
    _closeTimer?.cancel();
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final busy = _phase == _Phase.deleting || _phase == _Phase.done;
    final reduced = context.isReducedMotion;

    return PopScope(
      canPop: !busy,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: AnimatedSize(
              duration: reduced ? AppMotion.instant : AppMotion.medium,
              curve: AppMotion.standard,
              alignment: Alignment.topCenter,
              child: AnimatedSwitcher(
                duration: reduced ? AppMotion.reducedFade : AppMotion.normal,
                child: KeyedSubtree(
                  key: ValueKey(_phase == _Phase.confirm),
                  child: _phase == _Phase.confirm
                      ? _buildConfirm(context)
                      : _buildProgress(context),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // --- Confirm -------------------------------------------------------------

  Widget _buildConfirm(BuildContext context) {
    final isLight = context.isLight;
    final borderColor = isLight ? AppColors.borderLight : AppColors.borderDark;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppSheetHandle(),
        AppSpacing.gapH24,
        const Center(
          child: AppSheetIcon(
            icon: Icons.delete_forever_rounded,
            isDestructive: true,
          ),
        ),
        AppSpacing.gapH16,
        Text(
          'Delete your account?',
          textAlign: TextAlign.center,
          style: AppTextStyles.lg.copyWith(
            color: context.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        AppSpacing.gapH8,
        Text(
          'This can\'t be undone. Everything below is erased for good:',
          textAlign: TextAlign.center,
          style: AppTextStyles.sm.copyWith(
            color: context.textSecondary,
            height: 1.4,
          ),
        ),
        AppSpacing.gapH16,
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: isLight ? AppColors.lightBackground : AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor),
          ),
          child: const Column(
            children: [
              _LossRow(Icons.live_tv_rounded, 'Shows, movies & watchlist'),
              _LossRow(Icons.history_rounded, 'Watch history & progress'),
              _LossRow(Icons.playlist_play_rounded, 'Custom lists'),
              _LossRow(Icons.emoji_events_rounded, 'Achievements'),
              _LossRow(
                Icons.forum_rounded,
                'Feedback posts, comments & votes',
              ),
              _LossRow(Icons.person_rounded, 'Your profile and sign-in'),
            ],
          ),
        ),
        AppSpacing.gapH16,
        Text(
          'Type ${DeleteAccountSheet.confirmWord} to confirm',
          style: AppTextStyles.smBold.copyWith(color: context.textPrimary),
        ),
        AppSpacing.gapH8,
        TextField(
          controller: _controller,
          textCapitalization: TextCapitalization.characters,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) {
            if (_typedConfirmWord) _start();
          },
          style: AppTextStyles.md.copyWith(
            color: context.textPrimary,
            letterSpacing: 2,
            fontWeight: FontWeight.w700,
          ),
          decoration: InputDecoration(
            hintText: DeleteAccountSheet.confirmWord,
            hintStyle: AppTextStyles.md.copyWith(
              color: context.textTertiary,
              letterSpacing: 2,
            ),
            isDense: true,
            filled: true,
            fillColor: isLight ? AppColors.lightBackground : AppColors.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 14,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.error, width: 1.5),
            ),
            suffixIcon: _typedConfirmWord
                ? const Icon(Icons.check_circle_rounded, color: AppColors.error)
                : null,
          ),
        ),
        AppSpacing.gapH8,
        Text(
          'Google may ask you to pick your account again to confirm it\'s you.',
          style: AppTextStyles.xs.copyWith(
            color: context.textTertiary,
            height: 1.4,
          ),
        ),
        if (_notice != null) ...[
          AppSpacing.gapH12,
          _Banner(
            icon: Icons.info_outline_rounded,
            text: _notice!,
            color: context.textSecondary,
          ),
        ],
        AppSpacing.gapH24,
        _ButtonRow(
          cancelLabel: 'Cancel',
          onCancel: () => Navigator.of(context).pop(false),
          confirmLabel: 'Delete account',
          onConfirm: _typedConfirmWord ? _start : null,
        ),
      ],
    );
  }

  // --- Progress ------------------------------------------------------------

  Widget _buildProgress(BuildContext context) {
    final done = _phase == _Phase.done;
    final failed = _phase == _Phase.failed;
    final fraction = done ? 1.0 : _progress.overallFraction;

    final title = switch (_phase) {
      _Phase.done => 'Account deleted',
      _Phase.failed => 'Deletion stopped',
      _ => 'Deleting your account…',
    };
    final subtitle = switch (_phase) {
      _Phase.done =>
        'Your account and library are gone. Thanks for watching with PopVerse.',
      _Phase.failed => _error ?? '',
      _ => 'Keep the app open. This usually takes a few seconds.',
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const AppSheetHandle(),
        AppSpacing.gapH24,
        _ProgressRing(fraction: fraction, done: done, failed: failed),
        AppSpacing.gapH16,
        Semantics(
          liveRegion: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.lg.copyWith(
              color: context.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        AppSpacing.gapH8,
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: AppTextStyles.sm.copyWith(
            color: failed ? AppColors.error : context.textSecondary,
            height: 1.4,
          ),
        ),
        AppSpacing.gapH24,
        for (final step in AccountDeletionStep.values)
          _StepRow(
            step: step,
            state: _stateOf(step),
            progress: _stepProgress[step],
          ),
        if (failed) ...[
          AppSpacing.gapH24,
          _ButtonRow(
            cancelLabel: 'Close',
            onCancel: () => Navigator.of(context).pop(false),
            confirmLabel: 'Try again',
            onConfirm: _start,
          ),
        ],
      ],
    );
  }

  _StepState _stateOf(AccountDeletionStep step) {
    if (_phase == _Phase.done) return _StepState.done;
    final current = _progress.step.index;
    if (step.index < current) return _StepState.done;
    if (step.index > current) return _StepState.pending;
    return _phase == _Phase.failed ? _StepState.failed : _StepState.active;
  }
}

// --- Pieces ------------------------------------------------------------------

class _LossRow extends StatelessWidget {
  final IconData icon;
  final String label;

  const _LossRow(this.icon, this.label);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.error),
          AppSpacing.gapW12,
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.sm.copyWith(color: context.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _Banner({required this.icon, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          AppSpacing.gapW8,
          Expanded(
            child: Text(text, style: AppTextStyles.xs.copyWith(color: color)),
          ),
        ],
      ),
    );
  }
}

class _ButtonRow extends StatelessWidget {
  final String cancelLabel;
  final VoidCallback onCancel;
  final String confirmLabel;
  final VoidCallback? onConfirm;

  const _ButtonRow({
    required this.cancelLabel,
    required this.onCancel,
    required this.confirmLabel,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final isLight = context.isLight;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: onCancel,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              backgroundColor: isLight
                  ? AppColors.lightBackground
                  : AppColors.surface,
              side: BorderSide(
                color: isLight ? AppColors.borderLight : AppColors.borderDark,
              ),
              shape: shape,
            ),
            child: Text(
              cancelLabel,
              style: AppTextStyles.smBold.copyWith(color: context.textPrimary),
            ),
          ),
        ),
        AppSpacing.gapW12,
        Expanded(
          child: ElevatedButton(
            onPressed: onConfirm,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.textOnPrimary,
              disabledBackgroundColor: AppColors.error.withValues(alpha: 0.35),
              disabledForegroundColor: AppColors.textOnPrimary.withValues(
                alpha: 0.7,
              ),
              elevation: 0,
              shape: shape,
            ),
            child: Text(confirmLabel, style: AppTextStyles.smBold),
          ),
        ),
      ],
    );
  }
}

/// The big ring at the top: fills as the deletion runs, then turns into a
/// tick (done) or a cross (failed).
class _ProgressRing extends StatelessWidget {
  final double fraction;
  final bool done;
  final bool failed;

  const _ProgressRing({
    required this.fraction,
    required this.done,
    required this.failed,
  });

  @override
  Widget build(BuildContext context) {
    final reduced = context.isReducedMotion;
    final color = done ? AppColors.success : AppColors.error;
    final track = context.isLight ? AppColors.borderLight : AppColors.borderDark;

    return Semantics(
      label: 'Deletion progress',
      value: '${(fraction * 100).round()}%',
      child: SizedBox.square(
        dimension: 112,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: fraction),
          duration: reduced ? AppMotion.instant : AppMotion.slow,
          curve: Curves.easeOutCubic,
          builder: (context, value, _) {
            return Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: value,
                  strokeWidth: 8,
                  strokeCap: StrokeCap.round,
                  backgroundColor: track,
                  valueColor: AlwaysStoppedAnimation(color),
                ),
                Center(
                  child: AnimatedSwitcher(
                    duration: reduced ? AppMotion.instant : AppMotion.medium,
                    transitionBuilder: (child, animation) => ScaleTransition(
                      scale: CurvedAnimation(
                        parent: animation,
                        curve: AppMotion.bounce,
                      ),
                      child: child,
                    ),
                    child: done
                        ? const Icon(
                            Icons.check_rounded,
                            key: ValueKey('done'),
                            size: 52,
                            color: AppColors.success,
                          )
                        : failed
                        ? const Icon(
                            Icons.close_rounded,
                            key: ValueKey('failed'),
                            size: 48,
                            color: AppColors.error,
                          )
                        : Text(
                            '${(value * 100).round()}%',
                            key: const ValueKey('percent'),
                            style: AppTextStyles.xl.copyWith(
                              color: context.textPrimary,
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

enum _StepState { pending, active, done, failed }

class _StepRow extends StatelessWidget {
  final AccountDeletionStep step;
  final _StepState state;
  final AccountDeletionProgress? progress;

  const _StepRow({required this.step, required this.state, this.progress});

  @override
  Widget build(BuildContext context) {
    final reduced = context.isReducedMotion;
    final pending = state == _StepState.pending;

    final leading = switch (state) {
      _StepState.done => const Icon(
        Icons.check_circle_rounded,
        key: ValueKey('done'),
        size: 22,
        color: AppColors.success,
      ),
      _StepState.failed => const Icon(
        Icons.error_rounded,
        key: ValueKey('failed'),
        size: 22,
        color: AppColors.error,
      ),
      _StepState.active => SizedBox.square(
        key: const ValueKey('active'),
        dimension: 22,
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: CircularProgressIndicator(
            strokeWidth: 2.4,
            // Spins freely until there is real progress to show, so a step
            // waiting on the server never looks frozen.
            value: switch (progress?.stepFraction) {
              final f? when f > 0 && f < 1 => f,
              _ => null,
            },
            valueColor: const AlwaysStoppedAnimation(AppColors.error),
          ),
        ),
      ),
      _StepState.pending => Icon(
        Icons.radio_button_unchecked_rounded,
        key: const ValueKey('pending'),
        size: 22,
        color: context.textTertiary,
      ),
    };

    return Semantics(
      label: '${step.label}, ${_stateLabel()}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            AnimatedSwitcher(
              duration: reduced ? AppMotion.instant : AppMotion.normal,
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: leading,
            ),
            AppSpacing.gapW12,
            Expanded(
              child: AnimatedDefaultTextStyle(
                duration: reduced ? AppMotion.instant : AppMotion.normal,
                style: AppTextStyles.sm.copyWith(
                  color: pending ? context.textTertiary : context.textPrimary,
                  fontWeight: state == _StepState.active
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
                child: Text(step.label),
              ),
            ),
            if (_count() case final count?)
              Text(
                count,
                style: AppTextStyles.xs.copyWith(
                  color: context.textTertiary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
          ],
        ),
      ),
    );
  }

  String? _count() {
    if (step == AccountDeletionStep.verify ||
        step == AccountDeletionStep.account) {
      return null;
    }
    final p = progress;
    final total = p?.total;
    if (p == null || total == null) return null;
    if (state == _StepState.done) return total == 0 ? 'None' : '$total';
    if (total == 0) return null;
    return '${p.done} / $total';
  }

  String _stateLabel() => switch (state) {
    _StepState.done => 'done',
    _StepState.active => 'in progress',
    _StepState.failed => 'stopped',
    _StepState.pending => 'waiting',
  };
}

/// The library feeds that listen to the user's data while they're signed in.
class _LiveFeeds {
  final MovieWatchlistCubit movies;
  final TvShowWatchlistCubit shows;
  final CustomListsCubit lists;
  final SyncStatusCubit sync;

  _LiveFeeds(this.movies, this.shows, this.lists, this.sync);

  factory _LiveFeeds.of(BuildContext context) => _LiveFeeds(
    context.read<MovieWatchlistCubit>(),
    context.read<TvShowWatchlistCubit>(),
    context.read<CustomListsCubit>(),
    context.read<SyncStatusCubit>(),
  );

  void stop() {
    sync.stopMonitoring();
    movies.clearWatchlist();
    shows.clearWatchlist();
    lists.clearLists();
  }

  void start(String uid) {
    movies.watchWatchlist(uid);
    shows.watchWatchlist(uid);
    lists.watchCustomLists(uid);
    sync.startMonitoring(uid);
  }
}
