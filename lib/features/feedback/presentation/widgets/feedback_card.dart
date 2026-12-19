import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/services/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/models/feedback_item.dart';

class FeedbackCard extends StatelessWidget {
  final FeedbackItem item;
  final VoidCallback? onUpvote;
  final VoidCallback? onTap;
  final bool isVotePending;

  const FeedbackCard({
    super.key,
    required this.item,
    this.onUpvote,
    this.onTap,
    this.isVotePending = false,
  });

  @override
  Widget build(BuildContext context) {
    final meta = '${item.category.label} · ${item.status.label}';

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: context.palette.border,
          width: 1.0,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              children: [
                _buildUpvoteButton(context),
                AppSpacing.gapW12,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.smBold.copyWith(
                          color: context.textPrimary,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        meta,
                        style: AppTextStyles.xs.copyWith(
                          color: context.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (item.commentCount > 0) ...[
                  AppSpacing.gapW8,
                  Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 13,
                    color: context.textTertiary,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    '${item.commentCount}',
                    style: AppTextStyles.xs.copyWith(
                      color: context.textTertiary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUpvoteButton(BuildContext context) {
    final isUpvoted = item.isUpvoted;
    final bgColor = isUpvoted
        ? context.primary.withValues(alpha: 0.12)
        : (context.isLight
              ? context.palette.surfaceInset
              : context.palette.surfaceElevated);
    final fgColor = isUpvoted ? context.primary : context.textPrimary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isVotePending
            ? null
            : () {
                unawaited(AppHaptics.mediumImpact());
                onUpvote?.call();
              },
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 42,
          height: 44,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: isUpvoted
                ? Border.all(color: context.primary, width: 1.2)
                : null,
          ),
          child: isVotePending
              ? const Center(
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator.adaptive(strokeWidth: 2),
                  ),
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.arrow_drop_up_rounded,
                      color: fgColor,
                      size: 20,
                    ),
                    Transform.translate(
                      offset: const Offset(0, -3),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          item.formattedVotes,
                          maxLines: 1,
                          style: AppTextStyles.xsBold.copyWith(
                            color: fgColor,
                            fontWeight: FontWeight.w800,
                            height: 1.0,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
