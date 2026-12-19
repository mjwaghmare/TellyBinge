import 'package:flutter/material.dart';

import '../services/app_haptics.dart';
import '../theme/app_spacing.dart';
import 'app_segmented_tab_bar.dart';

/// A segmented tab bar for an [AppBar.bottom] that can reserve space at its
/// right edge for one action (e.g. the grid/list toggle), so that action sits
/// in the header instead of floating over the scrolling content.
class TabBarWithTrailing extends StatelessWidget
    implements PreferredSizeWidget {
  const TabBarWithTrailing({super.key, required this.tabs, this.trailing});

  final List<Widget> tabs;

  /// Optional action shown at the right end of the tab bar.
  final Widget? trailing;

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(
    AppSpacing.md,
    AppSpacing.xs,
    AppSpacing.md,
    AppSpacing.sm,
  );

  @override
  Size get preferredSize => AppSegmentedTabBar(
    tabs: tabs,
    padding: _padding,
    trailing: trailing,
  ).preferredSize;

  @override
  Widget build(BuildContext context) {
    return AppSegmentedTabBar(
      tabs: tabs,
      padding: _padding,
      trailing: trailing,
    );
  }
}

/// 48 dp grid/list layout toggle for [TabBarWithTrailing.trailing].
class GridListToggleButton extends StatelessWidget {
  const GridListToggleButton({
    super.key,
    required this.isGridView,
    required this.onToggle,
  });

  final bool isGridView;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: isGridView ? 'Switch to list view' : 'Switch to grid view',
      iconSize: 20,
      icon: Icon(
        isGridView ? Icons.view_list_rounded : Icons.grid_view_rounded,
      ),
      onPressed: () {
        AppHaptics.lightImpact();
        onToggle();
      },
    );
  }
}
