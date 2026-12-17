import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../theme/status_colors.dart';
import '../theme/app_radius.dart';

enum StatusBadgeVariant {
  /// Tinted container + colored text. For app surfaces and hero backdrops.
  tonal,

  /// Dark scrim + colored dot + white text. For badges drawn on poster art,
  /// where a tinted fill can't guarantee contrast.
  overlay,

  /// Near-white fill, dark text, no dot. For the corner of a small poster,
  /// where the overlay chip is too wide.
  solid,
}

/// The one status chip for show lifecycle and watch progress.
///
/// Color comes only from [tone] (see [StatusTone] for what each means), so
/// the same status looks the same on every screen.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.tone,
    this.variant = StatusBadgeVariant.tonal,
    this.onDarkBackdrop = false,
  });

  /// Shown in upper case.
  final String label;
  final StatusTone tone;
  final StatusBadgeVariant variant;

  /// Uses the dark palette regardless of theme, for tonal badges placed on a
  /// dark image backdrop (e.g. the details hero).
  final bool onDarkBackdrop;

  @override
  Widget build(BuildContext context) {
    final isOverlay = variant == StatusBadgeVariant.overlay;
    final isSolid = variant == StatusBadgeVariant.solid;
    final colors = (isOverlay || onDarkBackdrop)
        ? StatusColors.dark
        : context.statusColors;
    final fg = colors.foreground(tone);

    final background = isSolid
        ? AppColors.primary
        : isOverlay
        ? Colors.black.withValues(alpha: 0.72)
        : colors.container(tone);
    final textColor = isSolid
        ? AppColors.darkBackground
        : isOverlay
        ? AppColors.textOnPrimary
        : fg;
    final border = isOverlay || isSolid
        ? null
        : Border.all(color: fg.withValues(alpha: 0.35));

    final text = label.toUpperCase();

    return Semantics(
      label: 'Status: ${label.toLowerCase()}',
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isSolid ? 6.0 : AppSpacing.xs,
          vertical: isSolid ? AppSpacing.micro : AppSpacing.xxs,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadius.xs),
          border: border,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isSolid) ...[
              Container(
                width: 6.0,
                height: 6.0,
                decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
              ),
              AppSpacing.gapW4,
            ],
            Text(
              text,
              style: AppTextStyles.xxsBold.copyWith(
                color: textColor,
                letterSpacing: 0.6,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
