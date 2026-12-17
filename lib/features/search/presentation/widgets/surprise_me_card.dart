import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Explore's way into Surprise Me, under the Top 5.
class SurpriseMeCard extends StatelessWidget {
  const SurpriseMeCard({super.key, required this.onTap});

  final VoidCallback onTap;

  static const double _diceSize = 56;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.md);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
        0,
      ),
      child: MergeSemantics(
        child: Semantics(
          button: true,
          child: Material(
            color: context.palette.surface,
            shape: RoundedRectangleBorder(
              borderRadius: radius,
              side: BorderSide(
                // Same outline as the tickets above it.
                color: context.textTertiary.withValues(
                  alpha: context.isLight ? 0.35 : 0.5,
                ),
              ),
            ),
            child: InkWell(
              borderRadius: radius,
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    // The artwork has a wide empty margin and sits low in it.
                    ExcludeSemantics(
                      child: Transform.translate(
                        offset: const Offset(0, -12),
                        child: Transform.scale(
                          scale: 1.6,
                          child: Lottie.asset(
                            AppAssets.diceLottie,
                            width: _diceSize,
                            height: _diceSize,
                            animate: false,
                            errorBuilder: (context, error, stackTrace) =>
                                SizedBox.square(
                                  dimension: _diceSize,
                                  child: Icon(
                                    Icons.casino,
                                    color: context.textPrimary,
                                  ),
                                ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Can’t decide?',
                            style: AppTextStyles.mdBold.copyWith(
                              color: context.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.micro),
                          Text(
                            'Roll the dice for a random pick',
                            style: AppTextStyles.xs.copyWith(
                              color: context.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: context.textPrimary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
