import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../utils/rating_format.dart';

enum _RatingStyle { small, onPoster, details }

/// The app's one way to show a TMDB score.
///
/// - [RatingLabel]: "★ 8.8", for cards and captions.
/// - [RatingLabel.onPoster]: the same in a dark pill, readable on any image.
/// - [RatingLabel.details]: "★ 8.8 / 10 (1.2K ratings)", for details pages.
///
/// The star uses the app's main colour. Gold belongs to achievements, and is
/// too faint on light backgrounds.
///
/// The first two always draw the score, so check [RatingFormat.isMeaningful]
/// first. [RatingLabel.details] checks it and explains a missing score.
class RatingLabel extends StatelessWidget {
  const RatingLabel(this.average, {super.key})
    : _style = _RatingStyle.small,
      voteCount = 0,
      minVotes = RatingFormat.minVotes,
      released = true;

  const RatingLabel.onPoster(this.average, {super.key})
    : _style = _RatingStyle.onPoster,
      voteCount = 0,
      minVotes = RatingFormat.minVotes,
      released = true;

  const RatingLabel.details(
    this.average, {
    super.key,
    required this.voteCount,
    this.minVotes = RatingFormat.minVotes,
    this.released = true,
  }) : _style = _RatingStyle.details;

  final double average;
  final int voteCount;
  final int minVotes;
  final bool released;
  final _RatingStyle _style;

  @override
  Widget build(BuildContext context) {
    final score = average.toStringAsFixed(1);
    final spoken = 'Rated $score out of 10';

    return switch (_style) {
      _RatingStyle.small => _row(
        semanticsLabel: spoken,
        starColor: context.primary,
        starSize: 12,
        // Two points, not four: captions such as "★ 8.8 • Feb 2005" only just
        // fit a three-column grid.
        gap: AppSpacing.micro,
        children: [
          Text(
            score,
            style: AppTextStyles.xs.copyWith(color: context.textSecondary),
          ),
        ],
      ),
      _RatingStyle.onPoster => DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(AppRadius.xs),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xxs,
            vertical: AppSpacing.micro,
          ),
          child: _row(
            semanticsLabel: spoken,
            starColor: AppColors.textOnPrimary,
            starSize: 12,
            gap: AppSpacing.micro,
            children: [
              Text(
                score,
                style: AppTextStyles.xxsBold.copyWith(
                  color: AppColors.textOnPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
      _RatingStyle.details => _details(context, score, spoken),
    };
  }

  Widget _details(BuildContext context, String score, String spoken) {
    final muted = AppTextStyles.sm.copyWith(color: context.textTertiary);

    if (!RatingFormat.isMeaningful(average, voteCount, minVotes: minVotes)) {
      final text = RatingFormat.missingLabel(voteCount, released: released);
      return _row(
        semanticsLabel: text,
        star: Icons.star_outline_rounded,
        starColor: context.textTertiary,
        starSize: 16,
        children: [Flexible(child: Text(text, style: muted))],
      );
    }

    final votes = RatingFormat.voteCount(voteCount);
    return _row(
      semanticsLabel: '$spoken, $votes',
      starColor: context.primary,
      starSize: 16,
      children: [
        Text(
          '$score / 10',
          style: AppTextStyles.smBold.copyWith(color: context.textPrimary),
        ),
        AppSpacing.gapW8,
        Flexible(child: Text('($votes)', style: muted)),
      ],
    );
  }

  Widget _row({
    required String semanticsLabel,
    required Color starColor,
    required double starSize,
    required List<Widget> children,
    IconData star = Icons.star_rounded,
    double gap = AppSpacing.xxs,
  }) => Semantics(
    label: semanticsLabel,
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(star, color: starColor, size: starSize),
        SizedBox(width: gap),
        ...children,
      ],
    ),
  );
}
