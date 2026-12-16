import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';

/// The app's one "this option is selected" mark: a filled circle with a tick.
///
/// When not selected it draws an empty ring, so a list reads as a set of
/// choices. Pass [showUnselected] false in menus where only the current choice
/// is marked; the space is kept so labels don't shift.
///
/// Purely visual: the row around it must announce its own selected state.
/// For "watched" use `AnimatedCheckButton`, which is green and tappable.
class SelectionMark extends StatelessWidget {
  const SelectionMark({
    super.key,
    required this.selected,
    this.showUnselected = true,
    this.color,
    this.onColor,
    this.size = defaultSize,
  });

  static const double defaultSize = 24.0;

  final bool selected;
  final bool showUnselected;

  /// Fill and tick colours; default to `context.primary` / `context.onPrimary`.
  final Color? color;
  final Color? onColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fill = color ?? context.primary;
    final ring = showUnselected ? context.textTertiary : Colors.transparent;

    return ExcludeSemantics(
      child: AnimatedContainer(
        duration: context.isReducedMotion ? AppMotion.instant : AppMotion.fast,
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? fill : fill.withValues(alpha: 0),
          border: Border.all(color: selected ? fill : ring, width: 1.5),
        ),
        child: selected
            ? Icon(
                Icons.check_rounded,
                size: size * 2 / 3,
                color: onColor ?? context.onPrimary,
              )
            : null,
      ),
    );
  }
}
