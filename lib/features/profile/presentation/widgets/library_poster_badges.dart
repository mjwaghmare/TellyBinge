import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/status_colors.dart';
import '../../../../core/widgets/poster_progress_bar.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/theme/app_radius.dart';

/// The badges drawn over a poster in the Profile library grid.
///
/// Each badge has its own corner so none can cover another: the favorite
/// heart is top-left on shows and top-right on movies, the episode count is
/// top-right, and the stopped badge is bottom-left above the progress bar.
class LibraryPosterBadges extends StatelessWidget {
  const LibraryPosterBadges({
    super.key,
    required this.isMovie,
    this.isFavorite = false,
    this.watchedCount = 0,
    this.totalEpisodes = 0,
    this.showStopped = false,
  });

  final bool isMovie;
  final bool isFavorite;
  final int watchedCount;
  final int totalEpisodes;

  /// Only set where nothing else on screen says the show is stopped, such as
  /// the mixed Favorites grid.
  final bool showStopped;

  static const double _inset = 4.0;

  @override
  Widget build(BuildContext context) {
    final hasProgress = !isMovie && totalEpisodes > 0;

    return Stack(
      fit: StackFit.expand,
      children: [
        if (isFavorite)
          Positioned(
            top: _inset,
            left: isMovie ? null : _inset,
            right: isMovie ? _inset : null,
            child: Container(
              padding: AppSpacing.allXXS,
              decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
              child: const Icon(Icons.favorite, color: AppColors.error, size: 16),
            ),
          ),
        if (hasProgress) ...[
          Positioned(
            bottom: _inset,
            left: _inset,
            right: _inset,
            child: PosterProgressBar(value: watchedCount / totalEpisodes),
          ),
          Positioned(
            top: _inset,
            right: _inset,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: AppSpacing.micro),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(AppRadius.xs),
              ),
              child: Text(
                '${watchedCount.clamp(0, totalEpisodes)}/$totalEpisodes',
                style: AppTextStyles.xsBold.copyWith(color: AppColors.textOnPrimary),
              ),
            ),
          ),
        ],
        if (showStopped)
          Positioned(
            left: _inset,
            right: _inset,
            bottom: _inset + (hasProgress ? PosterProgressBar.height + _inset : 0),
            // Shrinks rather than overflows with a large system font.
            child: const FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.bottomLeft,
              child: StatusBadge(
                label: 'Stopped',
                tone: StatusTone.paused,
                variant: StatusBadgeVariant.overlay,
              ),
            ),
          ),
      ],
    );
  }
}
