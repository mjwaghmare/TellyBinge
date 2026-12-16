import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/services/app_haptics.dart';
import '../../../../core/widgets/app_confirm_sheet.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../cubit/tv_show_watchlist_cubit.dart';

/// The only way the UI removes a show from the watchlist.
///
/// Removing deletes the show's episode progress for good, so it always asks
/// first. "Stop watching" is the action that keeps progress.
Future<void> confirmAndRemoveShow(
  BuildContext context, {
  required TvShowWatchlistCubit cubit,
  required String uid,
  required int showId,
  required String title,
}) async {
  final confirmed = await AppConfirmSheet.show(
    context,
    icon: Icons.delete_outline_rounded,
    title: 'Remove from watchlist?',
    message:
        'This deletes "$title" and your episode progress. You can\'t undo this.',
    confirmLabel: 'Remove',
  );
  if (!confirmed) return;

  unawaited(AppHaptics.mediumImpact());
  try {
    await cubit.removeShow(uid: uid, showId: showId);
    if (context.mounted) {
      AppSnackbar.showInfo(context, 'Removed "$title" from watchlist');
    }
  } catch (_) {
    if (context.mounted) {
      AppSnackbar.showError(
        context,
        'Couldn\'t remove "$title". Please try again.',
      );
    }
  }
}
