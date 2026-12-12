import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/models/achievement.dart';

/// Flat achievement badge: a solid tier-colored disc with the achievement's
/// Material icon. One style for every achievement, drawn in code (replaces the
/// rendered medal images).
///
/// Unlocked: tier color fill (bronze / silver / gold / diamond, or the app's
/// primary color for single-step achievements) with a dark icon.
/// Locked: neutral disc with an outline and a muted icon.
class AchievementBadge extends StatelessWidget {
  final Achievement achievement;
  final double size;

  const AchievementBadge({
    super.key,
    required this.achievement,
    required this.size,
  });

  /// Fill color for an unlocked badge of [tier]; null means "use primary".
  static Color? tierFill(AchievementTier tier) => switch (tier) {
    AchievementTier.none => null,
    AchievementTier.bronze => AppColors.bronze,
    AchievementTier.silver => AppColors.silver,
    AchievementTier.gold => AppColors.gold,
    AchievementTier.diamond => AppColors.diamond,
  };

  @override
  Widget build(BuildContext context) {
    final isLight = context.isLight;
    final Color fill;
    final Color iconColor;
    Border? border;

    if (achievement.isUnlocked) {
      final tier = tierFill(achievement.tier);
      fill = tier ?? context.primary;
      // Tier metals are all light: a near-black icon reads on each of them.
      iconColor = tier != null ? const Color(0xFF1A1A1A) : context.onPrimary;
    } else {
      fill = isLight ? AppColors.lightSurfaceElevated : AppColors.surfaceElevated;
      iconColor = isLight ? AppColors.lightTextTertiary : AppColors.textTertiary;
      border = Border.all(color: iconColor.withValues(alpha: 0.5), width: 1.5);
    }

    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: fill,
          border: border,
        ),
        alignment: Alignment.center,
        child: Icon(achievement.icon, size: size * 0.46, color: iconColor),
      ),
    );
  }
}
