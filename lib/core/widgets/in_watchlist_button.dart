import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../theme/status_colors.dart';

/// The "already added" state of a details page's Track / Add to Watchlist
/// button, so the control doesn't vanish once a title is in the list.
///
/// Tapping opens the title's actions (pause, mark watched, remove…) rather
/// than removing directly, so a stray tap can't drop the user's progress.
class InWatchlistButton extends StatelessWidget {
  const InWatchlistButton({
    super.key,
    required this.onPressed,
    this.label = 'In watchlist',
  });

  final VoidCallback onPressed;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$label. Opens watchlist options',
      excludeSemantics: true,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: context.textPrimary,
          side: BorderSide(
            color: context.adaptiveColor(
              light: AppColors.borderLight,
              dark: AppColors.borderDark,
            ),
          ),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          minimumSize: const Size.fromHeight(48),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.check_rounded,
              size: 20,
              color: context.statusColors.complete,
            ),
            AppSpacing.gapW8,
            Text(label, style: AppTextStyles.smBold),
            AppSpacing.gapW4,
            Icon(
              Icons.expand_more_rounded,
              size: 18,
              color: context.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
