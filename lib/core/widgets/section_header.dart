import 'package:flutter/material.dart';

import '../services/app_haptics.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

/// The app's two heading levels. Don't style headings by hand.
///
/// * [SectionHeader] / [SectionTitle]: a content section on a page
///   (Explore rows, "Cast & crew", "More like this", "Where to watch").
///   Sentence case, 20 px bold, primary text color.
/// * [GroupLabel]: a small centered pill that groups items inside a list
///   (Shows / Movies: "Watch next", "Tomorrow", weekday groups).

/// Section heading text alone, for headings that sit inside a custom row.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.maxLines = 1});

  final String title;
  final int maxLines;

  static TextStyle style(BuildContext context) => AppTextStyles.posterHeader
      .copyWith(fontSize: 20, color: context.textPrimary);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        title,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        style: style(context),
      ),
    );
  }
}

/// Section heading with an optional "See all" action or other [trailing].
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.onSeeAll,
    this.trailing,
    this.padding = EdgeInsets.zero,
  });

  final String title;
  final VoidCallback? onSeeAll;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(child: SectionTitle(title)),
          ?trailing,
          if (onSeeAll != null)
            TextButton(
              onPressed: () {
                AppHaptics.lightImpact();
                onSeeAll!();
              },
              style: TextButton.styleFrom(
                foregroundColor: context.primary,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                visualDensity: VisualDensity.compact,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('See all', style: AppTextStyles.smBold),
                  const Icon(Icons.chevron_right_rounded, size: 18),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Small centered pill labelling a group of items in a list.
class GroupLabel extends StatelessWidget {
  const GroupLabel(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xxs,
        ),
        decoration: BoxDecoration(
          color: context.adaptiveColor(
            light: AppColors.lightSurfaceElevated,
            dark: AppColors.surfaceLight,
          ),
          borderRadius: BorderRadius.circular(20.0),
        ),
        child: Text(
          title.toUpperCase(),
          style: AppTextStyles.xsBold.copyWith(
            color: context.textSecondary,
            letterSpacing: 1.0,
          ),
        ),
      ),
    );
  }
}
