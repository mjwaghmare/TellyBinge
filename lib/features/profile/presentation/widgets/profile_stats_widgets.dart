import 'package:flutter/material.dart';

import '../../../../core/services/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_formats.dart';
import '../../../../core/widgets/rolling_digit_text.dart';

/// One of the three stat columns at the top of the profile (episodes,
/// movies, achievements): an icon chip, the count, a label and a sub line.
class ProfileStatColumn extends StatelessWidget {
  const ProfileStatColumn({
    super.key,
    required this.icon,
    required this.count,
    required this.label,
    required this.timeSpent,
    this.onTap,
    this.isSelected = false,
    this.accentColor,
    this.animationTrigger = 0,
  });

  final Widget icon;
  final String count;
  final String label;
  final String timeSpent;
  final VoidCallback? onTap;
  final bool isSelected;
  final Color? accentColor;

  /// Bumped on each profile visit to replay the rolling count. 0 shows the
  /// number without animating.
  final int animationTrigger;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final Color effectiveAccent = accentColor ?? context.primary;
    final Color effectiveAccentLight = accentColor != null
        ? accentColor!.withValues(alpha: 0.8)
        : AppColors.lightPrimary;
    final Color effectiveAccentDark = accentColor ?? AppColors.lightPrimary;
    final countStyle = AppTextStyles.posterStat.withTabularFigures().copyWith(
      fontSize: 22.0,
      color: isLight ? AppColors.lightTextPrimary : AppColors.textPrimary,
    );
    final parsedCount = int.tryParse(count);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: AppSpacing.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? (isLight
                              ? effectiveAccentLight.withValues(alpha: 0.3)
                              : effectiveAccent.withValues(alpha: 0.25))
                        : (isLight
                              ? effectiveAccentLight.withValues(alpha: 0.2)
                              : effectiveAccent.withValues(alpha: 0.15)),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected ? (isLight ? effectiveAccentDark : effectiveAccent) : Colors.transparent,
                      width: 1.5,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: icon,
                ),
                const SizedBox(width: AppSpacing.xs),
                if (parsedCount != null)
                  RollingDigitText(
                    value: parsedCount,
                    animationTrigger: animationTrigger,
                    animateInitial: animationTrigger > 0,
                    style: countStyle,
                  )
                else
                  Text(count, style: countStyle),
              ],
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                label,
                style: AppTextStyles.xsMedium.copyWith(
                  fontSize: 11.5,
                  letterSpacing: -0.2,
                  color: isLight ? AppColors.lightTextPrimary : AppColors.textPrimary,
                ),
                maxLines: 1,
              ),
            ),
            if (timeSpent.isNotEmpty && timeSpent != '0m') ...[
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  timeSpent,
                  style: AppTextStyles.xsMedium.copyWith(
                    fontSize: 11.5,
                    letterSpacing: -0.2,
                    color: isLight ? AppColors.lightTextSecondary : AppColors.textSecondary,
                  ),
                  maxLines: 1,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The thin vertical rule between two [ProfileStatColumn]s.
class ProfileStatDivider extends StatelessWidget {
  const ProfileStatDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: 2),
      color: Theme.of(context).brightness == Brightness.light
          ? AppColors.borderLight
          : AppColors.borderDark,
    );
  }
}

/// One month of the watch activity heatmap: the "EPISODES / MOVIES
/// WATCHED" caption, weekday initials and a 7-column grid of day cells
/// shaded by [counts].
class HeatmapMonthPage extends StatelessWidget {
  const HeatmapMonthPage({
    super.key,
    required this.month,
    required this.counts,
    required this.isMovies,
    this.loading,
  });

  /// Any day in the month to draw.
  final DateTime month;

  /// Items watched per day, keyed by local midnight.
  final Map<DateTime, int> counts;
  final bool isMovies;

  /// Shown in place of the grid while the month loads.
  final Widget? loading;

  /// Blank leading cells before the 1st (weeks start on Sunday).
  static int leadingSlots(DateTime month) {
    final first = DateTime(month.year, month.month, 1);
    return first.weekday == 7 ? 0 : first.weekday;
  }

  static int totalSlots(DateTime month) =>
      leadingSlots(month) + DateUtils.getDaysInMonth(month.year, month.month);

  @override
  Widget build(BuildContext context) {
    final bool isLight = Theme.of(context).brightness == Brightness.light;
    final List<Color> colorScale = [AppColors.heatmapEmpty(context), ...AppColors.heatmapGreen(context)];
    final offset = leadingSlots(month);
    final slots = totalSlots(month);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Text(
            isMovies ? 'MOVIES WATCHED' : 'EPISODES WATCHED',
            style: AppTextStyles.xsBold.copyWith(
              color: isLight ? AppColors.lightTextSecondary : AppColors.textTertiary,
              letterSpacing: 1.1,
            ),
          ),
        ),
        AppSpacing.gapH8,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'].map((day) {
                  return Expanded(
                    child: Center(
                      child: Text(
                        day,
                        style: AppTextStyles.xsBold.copyWith(
                          color: isLight ? AppColors.lightTextSecondary : AppColors.textTertiary,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 6),
              loading ??
                  GridView.builder(
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      crossAxisSpacing: 6,
                      mainAxisSpacing: 6,
                      childAspectRatio: 1.85,
                    ),
                    itemCount: slots,
                    itemBuilder: (context, index) {
                      if (index < offset || index >= slots) {
                        return Container(decoration: const BoxDecoration(color: Colors.transparent));
                      }

                      final int day = index - offset + 1;
                      final DateTime date = DateTime(month.year, month.month, day);
                      final int count = counts[date] ?? 0;
                      final Color cellColor = colorScale[count.clamp(0, 4)];

                      final double cellLuminance = cellColor.computeLuminance();
                      final Color dayTextColor = cellLuminance < 0.45
                          ? AppColors.textOnPrimary
                          : (isLight ? AppColors.lightTextPrimary : AppColors.textPrimary);

                      final itemText = isMovies ? 'movie' : 'episode';
                      final itemsText = isMovies ? 'movies' : 'episodes';

                      return Tooltip(
                        message: '$count ${count == 1 ? itemText : itemsText} watched on ${DateFormats.full(date)}',
                        triggerMode: TooltipTriggerMode.tap,
                        child: Listener(
                          onPointerDown: (_) {
                            AppHaptics.lightImpact();
                          },
                          child: Container(
                            decoration: BoxDecoration(color: cellColor, borderRadius: BorderRadius.circular(4)),
                            padding: const EdgeInsets.only(bottom: AppSpacing.micro, right: AppSpacing.xxs),
                            alignment: Alignment.bottomRight,
                            child: Text('$day', style: AppTextStyles.xsBold.copyWith(color: dayTextColor)),
                          ),
                        ),
                      );
                    },
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The "Less ▢▢▢▢▢ More" key under the heatmap.
class HeatmapLegend extends StatelessWidget {
  const HeatmapLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = [AppColors.heatmapEmpty(context), ...AppColors.heatmapGreen(context)];
    final labelStyle = AppTextStyles.xsBold.copyWith(
      color: Theme.of(context).brightness == Brightness.light
          ? AppColors.lightTextSecondary
          : AppColors.textTertiary,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text('Less', style: labelStyle),
          AppSpacing.gapW4,
          for (int i = 0; i < 5; i++) ...[
            if (i > 0) const SizedBox(width: 3),
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(color: colors[i], borderRadius: BorderRadius.circular(1.5)),
            ),
          ],
          AppSpacing.gapW4,
          Text('More', style: labelStyle),
        ],
      ),
    );
  }
}
