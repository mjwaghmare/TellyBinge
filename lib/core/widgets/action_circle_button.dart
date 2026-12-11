import 'package:flutter/material.dart';

class ActionCircleButton extends StatelessWidget {
  final bool isActive;
  final VoidCallback onTap;
  final IconData activeIcon;
  final IconData inactiveIcon;
  final Color activeIconColor;
  final Color inactiveIconColor;
  final Color activeBgColor;
  final Color inactiveBgColor;

  /// Diameter of the visible circle. The tap area is never smaller than
  /// [minTapTarget] (Material's 48 dp), whatever the visual size.
  final double size;
  final double iconSize;

  static const double minTapTarget = kMinInteractiveDimension;

  /// Screen-reader label when [isActive] is false (the action a tap performs).
  final String inactiveLabel;

  /// Screen-reader label when [isActive] is true (current state + tap action).
  final String activeLabel;

  const ActionCircleButton({
    super.key,
    required this.isActive,
    required this.onTap,
    required this.activeIcon,
    required this.inactiveIcon,
    required this.activeIconColor,
    required this.inactiveIconColor,
    required this.activeBgColor,
    required this.inactiveBgColor,
    required this.inactiveLabel,
    required this.activeLabel,
    this.size = 36.0,
    this.iconSize = 20.0,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: isActive ? activeLabel : inactiveLabel,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox.square(
          dimension: size < minTapTarget ? minTapTarget : size,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: isActive ? activeBgColor : inactiveBgColor,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isActive ? activeIcon : inactiveIcon,
                color: isActive ? activeIconColor : inactiveIconColor,
                size: iconSize,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
