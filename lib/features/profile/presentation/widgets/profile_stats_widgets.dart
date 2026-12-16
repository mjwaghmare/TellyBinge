import 'package:flutter/material.dart';

import '../../../../core/services/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_formats.dart';
import '../../../../core/widgets/rolling_digit_text.dart';
import '../../../../core/theme/app_radius.dart';

/// Watched time for [episodes], as an estimate: "≈ 235 days". Real episode
/// lengths aren't stored, so this assumes [_episodeMinutes] each and doesn't
/// pretend to know the minutes.
String estimatedEpisodeTime(int episodes) {
  final minutes = episodes * _episodeMinutes;
  if (minutes == 0) return '0m';
  if (minutes < 60) return '≈ $minutes min';
  final hours = (minutes / 60).round();
  if (hours < 24) return '≈ $hours ${hours == 1 ? 'hour' : 'hours'}';
  final days = (hours / 24).round();
  return '≈ $days ${days == 1 ? 'day' : 'days'}';
}

/// Minutes watched for [episodes], by the same estimate.
int estimatedEpisodeMinutes(int episodes) => episodes * _episodeMinutes;

const int _episodeMinutes = 45;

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
    this.isExpanded,
    this.accentColor,
    this.animationTrigger = 0,
  });

  final Widget icon;
  final String count;
  final String label;
  final String timeSpent;
  final VoidCallback? onTap;
  final bool isSelected;

  /// Whether the calendar this column opens is showing. Null when the column
  /// opens something else.
  final bool? isExpanded;
  final Color? accentColor;

  /// Bumped on each profile visit to replay the rolling count. 0 shows the
  /// number without animating.
  final int animationTrigger;

  bool get _hasTime => timeSpent.isNotEmpty && timeSpent != '0m';

  /// The whole column as one sentence: "7529 episodes watched, 235 days
  /// 6 hours". The rolling digits would be read one by one.
  String get _spoken {
    final time = timeSpent.replaceFirst('≈', 'about').replaceAllMapped(RegExp(r'(\d+)([dhm])\b'), (m) {
      final unit = switch (m[2]) {
        'd' => 'day',
        'h' => 'hour',
        _ => 'minute',
      };
      return '${m[1]} $unit${m[1] == '1' ? '' : 's'}';
    });
    return [
      '$count ${label.toLowerCase()}',
      if (_hasTime) time,
    ].join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final Color effectiveAccent = accentColor ?? context.primary;
    final Color effectiveAccentLight = accentColor != null
        ? accentColor!.withValues(alpha: 0.8)
        : AppColors.lightPrimary;
    final Color effectiveAccentDark = accentColor ?? AppColors.lightPrimary;
    final countStyle = AppTextStyles.posterStat.withTabularFigures().copyWith(
      color: context.textPrimary,
    );
    final parsedCount = int.tryParse(count);

    final column = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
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
                // Shrinks a long count or large text to fit the column.
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: parsedCount != null
                        ? RollingDigitText(
                            value: parsedCount,
                            animationTrigger: animationTrigger,
                            animateInitial: animationTrigger > 0,
                            style: countStyle,
                          )
                        : Text(count, style: countStyle),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                label,
                style: AppTextStyles.xsMedium.copyWith(
                  letterSpacing: -0.2,
                  color: context.textPrimary,
                ),
                maxLines: 1,
              ),
            ),
            if (_hasTime || onTap != null) ...[
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  children: [
                    if (_hasTime)
                      Text(
                        timeSpent,
                        style: AppTextStyles.xsMedium.copyWith(
                          letterSpacing: -0.2,
                          color: context.textSecondary,
                        ),
                        maxLines: 1,
                      ),
                    // Says the column can be tapped: down or up for the
                    // calendar below, right for another page.
                    if (onTap != null)
                      Icon(
                        switch (isExpanded) {
                          null => Icons.chevron_right_rounded,
                          true => Icons.keyboard_arrow_up_rounded,
                          false => Icons.keyboard_arrow_down_rounded,
                        },
                        size: 16,
                        color: context.textSecondary,
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );

    return Semantics(
      container: true,
      button: onTap != null,
      expanded: isExpanded,
      label: _spoken,
      onTap: onTap,
      excludeSemantics: true,
      child: column,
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
      color: context.palette.border,
    );
  }
}

/// The calendar's title row: "WATCH ACTIVITY", then the month between its two
/// arrows.
class HeatmapMonthHeader extends StatelessWidget {
  const HeatmapMonthHeader({
    super.key,
    required this.month,
    required this.hasPrevious,
    required this.hasNext,
    this.onPrevious,
    this.onNext,
  });

  final DateTime month;

  /// Whether to draw each arrow. An arrow with no callback is disabled.
  final bool hasPrevious;
  final bool hasNext;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    // The month drops to a second line when large text needs the room.
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'WATCH ACTIVITY',
            style: AppTextStyles.xsBold.copyWith(
              color: context.isLight
                  ? AppColors.lightTextPrimary
                  : AppColors.textPrimary.withValues(alpha: 0.7),
              letterSpacing: 1.2,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _arrow(
                context,
                visible: hasPrevious,
                tooltip: 'Previous month',
                icon: Icons.chevron_left,
                onPressed: onPrevious,
              ),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    DateFormats.monthTitle(month),
                    style: AppTextStyles.xsBold.copyWith(
                      color: context.textPrimary,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
              _arrow(
                context,
                visible: hasNext,
                tooltip: 'Next month',
                icon: Icons.chevron_right,
                onPressed: onNext,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _arrow(
    BuildContext context, {
    required bool visible,
    required String tooltip,
    required IconData icon,
    required VoidCallback? onPressed,
  }) => visible
      ? IconButton(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          tooltip: tooltip,
          icon: Icon(icon, color: context.textPrimary, size: 20),
          onPressed: onPressed,
        )
      : const SizedBox.square(dimension: 48);
}

/// One month of the watch activity heatmap: the "EPISODES / MOVIES
/// WATCHED" caption, weekday initials and a 7-column grid of day cells
/// shaded by [counts]. Today is outlined, and days still to come are only a
/// faint number, so they don't look like days with nothing watched.
class HeatmapMonthPage extends StatelessWidget {
  const HeatmapMonthPage({
    super.key,
    required this.month,
    required this.counts,
    required this.isMovies,
    this.loading,
    this.today,
  });

  /// Any day in the month to draw.
  final DateTime month;

  /// Items watched per day, keyed by local midnight.
  final Map<DateTime, int> counts;
  final bool isMovies;

  /// Shown in place of the grid while the month loads.
  final Widget? loading;

  /// The current day; defaults to now. Tests pass a fixed one.
  final DateTime? today;

  static const _dayPadding = EdgeInsets.only(
    bottom: AppSpacing.micro,
    right: AppSpacing.xxs,
  );

  /// Blank leading cells before the 1st (weeks start on Sunday).
  static int leadingSlots(DateTime month) {
    final first = DateTime(month.year, month.month, 1);
    return first.weekday == 7 ? 0 : first.weekday;
  }

  static int totalSlots(DateTime month) =>
      leadingSlots(month) + DateUtils.getDaysInMonth(month.year, month.month);

  @override
  Widget build(BuildContext context) {
    final List<Color> colorScale = [AppColors.heatmapEmpty(context), ...AppColors.heatmapGreen(context)];
    final offset = leadingSlots(month);
    final slots = totalSlots(month);
    final today = DateUtils.dateOnly(this.today ?? DateTime.now());

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Text(
            isMovies ? 'MOVIES WATCHED' : 'EPISODES WATCHED',
            style: AppTextStyles.xsBold.copyWith(
              color: context.palette.textMuted,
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
                          color: context.palette.textMuted,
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

                      if (count == 0 && date.isAfter(today)) {
                        return ExcludeSemantics(
                          child: Container(
                            padding: _dayPadding,
                            alignment: Alignment.bottomRight,
                            child: Text(
                              '$day',
                              style: AppTextStyles.xs.copyWith(
                                color: context.palette.textMuted,
                              ),
                            ),
                          ),
                        );
                      }

                      final isToday = date == today;
                      final Color cellColor = colorScale[count.clamp(0, 4)];
                      // White or near-black, whichever contrasts more.
                      final Color dayTextColor =
                          cellColor.computeLuminance() < 0.18
                          ? AppColors.textOnPrimary
                          : AppColors.darkBackground;

                      final items = isMovies
                          ? (count == 1 ? 'movie' : 'movies')
                          : (count == 1 ? 'episode' : 'episodes');
                      final spokenCount = count == 0
                          ? 'no $items watched'
                          : '$count $items watched';

                      return Semantics(
                        container: true,
                        label:
                            '${isToday ? 'Today, ' : ''}'
                            '${DateFormats.spoken(date)}, $spokenCount',
                        excludeSemantics: true,
                        child: Tooltip(
                          message: '$count $items watched on ${DateFormats.full(date)}',
                          triggerMode: TooltipTriggerMode.tap,
                          child: Listener(
                            onPointerDown: (_) {
                              AppHaptics.lightImpact();
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: cellColor,
                                borderRadius: BorderRadius.circular(AppRadius.xs),
                              ),
                              // Drawn over the cell, so it doesn't move the number.
                              foregroundDecoration: isToday
                                  ? BoxDecoration(
                                      border: Border.all(
                                        color: context.textPrimary,
                                        width: 1.5,
                                      ),
                                      borderRadius: BorderRadius.circular(AppRadius.xs),
                                    )
                                  : null,
                              padding: _dayPadding,
                              alignment: Alignment.bottomRight,
                              child: Text('$day', style: AppTextStyles.xsBold.copyWith(color: dayTextColor)),
                            ),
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
      color: context.palette.textMuted,
    );

    // Days already say their counts, so the colour key is for sighted users.
    return ExcludeSemantics(child: Padding(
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
              decoration: BoxDecoration(color: colors[i], borderRadius: BorderRadius.circular(AppRadius.xs)),
            ),
          ],
          AppSpacing.gapW4,
          Text('More', style: labelStyle),
        ],
      ),
    ));
  }
}
