import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/services/app_haptics.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../domain/models/achievement.dart';
import '../pages/achievements_page.dart';
import 'achievement_detail_bottom_sheet.dart';

/// Says that achievements were unlocked without interrupting: a snackbar with
/// a "View" button. Unlocks that arrive while it waits share one message.
class AchievementUnlockMessage {
  AchievementUnlockMessage._();

  static final List<Achievement> _pending = [];
  static bool _isWaiting = false;

  /// Lets a snackbar from the same tap show first, so it isn't replaced.
  static const Duration _delay = Duration(milliseconds: 600);

  static void show(
    GlobalKey<NavigatorState> navigatorKey,
    List<Achievement> unlocked,
  ) {
    for (final achievement in unlocked) {
      // Two tiers of one achievement: only the latest is news.
      _pending.removeWhere((a) => a.id == achievement.id);
      _pending.add(achievement);
    }
    if (_isWaiting || _pending.isEmpty) return;
    _isWaiting = true;
    Timer(_delay, () => _showWhenClear(navigatorKey));
  }

  static void _showWhenClear(GlobalKey<NavigatorState> navigatorKey) {
    final navigator = navigatorKey.currentState;
    if (navigator == null) {
      _pending.clear();
      _isWaiting = false;
      return;
    }

    // Behind an open sheet or dialog the message would go unseen.
    final top = _topRoute(navigator);
    if (top is PopupRoute) {
      top.completed.then((_) => _showWhenClear(navigatorKey));
      return;
    }

    if (AppSnackbar.isShowing) {
      AppSnackbar.whenClosed(() => _showWhenClear(navigatorKey));
      return;
    }

    final batch = List<Achievement>.of(_pending);
    _pending.clear();
    _isWaiting = false;

    AppHaptics.mediumImpact();
    AppSnackbar.show(
      navigator.context,
      message: messageFor(batch),
      type: AppSnackbarType.info,
      icon: Icons.emoji_events_rounded,
      duration: AppSnackbar.actionDuration,
      actionLabel: 'View',
      onAction: () {
        AppHaptics.lightImpact();
        if (!navigator.mounted) return;
        if (batch.length == 1) {
          AchievementDetailBottomSheet.show(navigator.context, batch.single);
        } else if (_topRoute(navigator)?.settings.name !=
            AchievementsPage.routeName) {
          navigator.push(AchievementsPage.route());
        }
      },
    );
  }

  @visibleForTesting
  static String messageFor(List<Achievement> unlocked) {
    if (unlocked.length > 1) return '${unlocked.length} achievements unlocked';
    final achievement = unlocked.single;
    final tier = achievement.tier.label;
    return 'Achievement unlocked: ${achievement.title}'
        '${tier.isEmpty ? '' : ' ($tier)'}';
  }

  static Route<dynamic>? _topRoute(NavigatorState navigator) {
    Route<dynamic>? top;
    navigator.popUntil((route) {
      top = route;
      return true;
    });
    return top;
  }
}
