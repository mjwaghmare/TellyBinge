import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/status_colors.dart';
import '../../../../core/widgets/action_circle_button.dart';

/// A season's row on the Episodes tab: tap it to open or close the season,
/// tap the tick to mark every released episode.
///
/// The two are separate buttons for screen readers. An [ExpansionTile] merges
/// its trailing widget into the row, and a double-tap on the row then pressed
/// the tick, marking the whole season instead of opening it.
class SeasonHeaderRow extends StatelessWidget {
  const SeasonHeaderRow({
    super.key,
    required this.seasonNumber,
    required this.watchedCount,
    required this.episodeCount,
    required this.isExpanded,
    required this.onToggle,
    this.isComplete = false,
    this.onMarkTap,
  });

  final int seasonNumber;
  final int watchedCount;
  final int episodeCount;
  final bool isExpanded;
  final VoidCallback onToggle;

  /// Whether every released episode is watched, which fills the tick.
  final bool isComplete;

  /// Marks or unmarks the season. Null hides the tick.
  final VoidCallback? onMarkTap;

  @override
  Widget build(BuildContext context) {
    final hasTick = onMarkTap != null;

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        alignment: Alignment.centerRight,
        children: [
          Semantics(
            container: true,
            button: true,
            expanded: isExpanded,
            label:
                'Season $seasonNumber, $watchedCount of $episodeCount '
                '${episodeCount == 1 ? 'episode' : 'episodes'} watched',
            onTap: onToggle,
            excludeSemantics: true,
            child: InkWell(
              onTap: onToggle,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 80),
                child: Padding(
                  // The right side leaves room for the tick: 8 to the edge,
                  // its 48 touch area, then 4 to the count.
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    hasTick ? 60 : AppSpacing.md,
                    AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                'Season $seasonNumber',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.mdBold.copyWith(
                                  color: context.textPrimary,
                                ),
                              ),
                            ),
                            AppSpacing.gapW8,
                            Icon(
                              isExpanded
                                  ? Icons.keyboard_arrow_up
                                  : Icons.keyboard_arrow_down,
                              color: context.textPrimary,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                      AppSpacing.gapW8,
                      Text(
                        '$watchedCount/$episodeCount',
                        style: AppTextStyles.sm.copyWith(
                          color: context.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (hasTick)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.xs),
              child: ActionCircleButton(
                isActive: isComplete,
                onTap: onMarkTap!,
                activeIcon: Icons.check_rounded,
                inactiveIcon: Icons.check_rounded,
                activeIconColor: AppColors.textOnPrimary,
                inactiveIconColor: context.textSecondary,
                activeBgColor: context.statusColors.completeFill,
                inactiveBgColor: context.palette.border,
                size: 32,
                inactiveLabel: 'Mark season $seasonNumber as watched',
                activeLabel: 'Mark season $seasonNumber as unwatched',
              ),
            ),
        ],
      ),
    );
  }
}
