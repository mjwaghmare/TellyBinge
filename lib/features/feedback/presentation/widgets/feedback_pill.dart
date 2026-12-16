import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/models/feedback_item.dart';
import '../../../../core/theme/app_radius.dart';

class FeedbackPill extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color textColor;
  final String? leadingEmoji;
  final bool isLight;
  final FontWeight fontWeight;
  final double fontSize;
  final EdgeInsetsGeometry padding;

  const FeedbackPill({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.textColor,
    this.leadingEmoji,
    required this.isLight,
    this.fontWeight = FontWeight.w600,
    this.fontSize = 12.0,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.xs,
      vertical: AppSpacing.xxs,
    ),
  });

  factory FeedbackPill.milestone({
    Key? key,
    required FeedbackVoteMilestone milestone,
    required bool isLight,
  }) {
    final textColor = milestone.textColor(isLight);
    return FeedbackPill(
      key: key,
      label: milestone.label,
      leadingEmoji: milestone.emoji,
      backgroundColor: milestone.backgroundColor(isLight),
      textColor: textColor,
      isLight: isLight,
      fontWeight: FontWeight.w700,
      fontSize: AppFontSize.xs,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
    );
  }

  factory FeedbackPill.category({
    Key? key,
    required FeedbackCategory category,
    required bool isLight,
  }) {
    final textColor = category.textColor(isLight);
    return FeedbackPill(
      key: key,
      label: category.label,
      backgroundColor: category.backgroundColor(isLight),
      textColor: textColor,
      isLight: isLight,
    );
  }

  factory FeedbackPill.status({
    Key? key,
    required FeedbackStatus status,
    required bool isLight,
  }) {
    final textColor = status.textColor(isLight);
    return FeedbackPill(
      key: key,
      label: status.label,
      backgroundColor: status.backgroundColor(isLight),
      textColor: textColor,
      isLight: isLight,
    );
  }

  factory FeedbackPill.adminBadge({
    Key? key,
    required bool isLight,
  }) {
    final textColor = isLight ? AppColors.lightPrimary : AppColors.primaryLight;
    final bgColor = (isLight ? AppColors.lightPrimary : AppColors.primary)
        .withValues(alpha: isLight ? 0.1 : 0.18);
    return FeedbackPill(
      key: key,
      label: 'Admin',
      backgroundColor: bgColor,
      textColor: textColor,
      isLight: isLight,
      fontWeight: FontWeight.w600,
      fontSize: AppFontSize.xs,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
    );
  }

  factory FeedbackPill.severity({
    Key? key,
    required String severity,
    required bool isLight,
  }) {
    final textColor = isLight ? AppColors.error : AppColors.errorSoft;
    final bgColor = isLight
        ? AppColors.error.withValues(alpha: 0.1)
        : AppColors.error.withValues(alpha: 0.2);
    return FeedbackPill(
      key: key,
      label: severity,
      backgroundColor: bgColor,
      textColor: textColor,
      isLight: isLight,
      fontWeight: FontWeight.w600,
      fontSize: AppFontSize.xs,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(
          color: textColor.withValues(alpha: isLight ? 0.25 : 0.35),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leadingEmoji != null) ...[
            Text(
              leadingEmoji!,
              style: AppTextStyles.xxs.copyWith(height: 1.0),
            ),
            AppSpacing.gapW4,
          ],
          Text(
            label,
            style: AppTextStyles.xs.copyWith(
              color: textColor,
              fontSize: fontSize,
              fontWeight: fontWeight,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
