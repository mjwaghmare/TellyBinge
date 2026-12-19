import 'dart:math' show max;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

/// Shared segmented pill-style tab bar matching the Library tab switch.
///
/// Works with either an explicit [controller] or an ancestor
/// [DefaultTabController]. Implements [PreferredSizeWidget] so it can be used
/// directly in [AppBar.bottom].
class AppSegmentedTabBar extends StatelessWidget
    implements PreferredSizeWidget {
  const AppSegmentedTabBar({
    super.key,
    required this.tabs,
    this.controller,
    this.trailing,
    this.padding = defaultPadding,
  });

  static const double tabHeight = 36.0;
  static const double trackPadding = AppSpacing.xxs;
  static const double borderWidth = 1.0;
  static const double trackHeight =
      tabHeight + (trackPadding * 2) + (borderWidth * 2); // 46.0
  static const EdgeInsets defaultPadding = EdgeInsets.fromLTRB(
    AppSpacing.md,
    AppSpacing.xxs,
    AppSpacing.md,
    AppSpacing.md,
  );
  static const double defaultHeight =
      trackHeight + AppSpacing.xxs + AppSpacing.md; // 66.0

  final List<Widget> tabs;
  final TabController? controller;

  /// Optional action rendered beside the segmented track (e.g. grid/list toggle).
  final Widget? trailing;

  final EdgeInsets padding;

  @override
  Size get preferredSize {
    final contentHeight = trailing == null
        ? trackHeight
        : max(trackHeight, kMinInteractiveDimension);
    return Size.fromHeight(contentHeight + padding.vertical);
  }

  @override
  Widget build(BuildContext context) {
    final track = Container(
      padding: const EdgeInsets.all(trackPadding),
      decoration: BoxDecoration(
        color: context.palette.surfaceInset,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: context.palette.border.withValues(alpha: 0.7),
          width: borderWidth,
        ),
      ),
      child: SizedBox(
        height: tabHeight,
        child: TabBar(
          controller: controller,
          indicator: BoxDecoration(
            color: context.palette.surfaceOverlay,
            borderRadius: BorderRadius.circular(AppRadius.md),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          labelColor: context.textPrimary,
          unselectedLabelColor: context.textPrimary.withValues(alpha: 0.72),
          labelStyle: AppTextStyles.smBold,
          unselectedLabelStyle: AppTextStyles.smMedium,
          splashBorderRadius: BorderRadius.circular(AppRadius.md),
          tabs: tabs,
        ),
      ),
    );

    return Padding(
      padding: padding,
      child: trailing == null
          ? track
          : Row(
              children: [
                Expanded(child: track),
                AppSpacing.gapW8,
                trailing!,
              ],
            ),
    );
  }
}
