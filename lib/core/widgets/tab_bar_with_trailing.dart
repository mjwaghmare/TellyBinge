import 'package:flutter/material.dart';

import '../services/app_haptics.dart';

/// A [TabBar] for an [AppBar.bottom] that can reserve a 48 dp slot at its
/// right edge for one action (e.g. the grid/list toggle), so that action sits
/// in the header instead of floating over the scrolling content.
class TabBarWithTrailing extends StatelessWidget
    implements PreferredSizeWidget {
  const TabBarWithTrailing({super.key, required this.tabs, this.trailing});

  final List<Widget> tabs;

  /// Optional action shown at the right end of the tab bar.
  final Widget? trailing;

  static const double _trailingWidth = 48.0;

  TabBar _tabBar() => TabBar(
    tabs: tabs,
    padding: trailing == null
        ? EdgeInsets.zero
        : const EdgeInsets.only(right: _trailingWidth),
  );

  @override
  Size get preferredSize => _tabBar().preferredSize;

  @override
  Widget build(BuildContext context) {
    final tabBar = _tabBar();
    if (trailing == null) return tabBar;
    return Stack(
      children: [
        tabBar,
        Positioned(
          top: 0,
          bottom: 0,
          right: 0,
          width: _trailingWidth,
          child: Center(child: trailing),
        ),
      ],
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
