import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/animated_check_button.dart';
import '../../../../core/widgets/rating_label.dart';
import '../../../../core/utils/rating_format.dart';
import '../../../../core/widgets/meta_dot.dart';

/// The visible row of a Watch Next movie card: poster, title, rating and
/// runtime, release date, genres and the watched button.
///
/// Swipe actions, navigation and the watchlist calls stay with the caller,
/// so the same card can be drawn for real data on the Movies tab and for
/// sample data in the guest preview.
class MovieProgressCardBody extends StatelessWidget {
  const MovieProgressCardBody({
    super.key,
    required this.title,
    this.posterUrl = '',
    this.posterAsset,
    this.voteAverage = 0.0,
    this.runtimeLabel = '',
    this.releaseLabel = '',
    this.genres = '',
    this.isWatched = false,
    this.isLoading = false,
    this.onCheckTap,
  });

  static const double posterWidth = 100;
  static const double height = 96.0;

  final String title;

  /// A network poster. Ignored when [posterAsset] is set.
  final String posterUrl;

  /// A bundled poster, used by the guest preview so it works offline.
  final String? posterAsset;
  final double voteAverage;
  final String runtimeLabel;
  final String releaseLabel;
  final String genres;
  final bool isWatched;
  final bool isLoading;
  final VoidCallback? onCheckTap;

  Widget _placeholder(BuildContext context, {bool loading = false}) {
    return Container(
      color: context.palette.surfaceElevated,
      child: loading
          ? Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator.adaptive(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(context.primary),
                ),
              ),
            )
          : Skeleton.ignore(
              child: Icon(
                Icons.movie_outlined,
                color: context.textTertiary,
              ),
            ),
    );
  }

  Widget _poster(BuildContext context) {
    if (posterAsset != null) {
      return Image.asset(
        posterAsset!,
        fit: BoxFit.cover,
        cacheWidth: 300,
        errorBuilder: (context, _, _) => _placeholder(context),
      );
    }
    if (posterUrl.isEmpty) return _placeholder(context);
    return CachedNetworkImage(
      imageUrl: posterUrl,
      fit: BoxFit.cover,
      memCacheWidth: 300,
      errorWidget: (context, url, error) => _placeholder(context),
      placeholder: (context, url) => _placeholder(context, loading: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bodyColor = Theme.of(context).textTheme.bodyMedium?.color;
    final faded = bodyColor?.withValues(alpha: 0.6);

    return Stack(
      fit: StackFit.passthrough,
      children: [
        // Fills the card's full height, whatever the text needs.
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: posterWidth,
          // Only the artwork is dimmed once watched; text keeps its contrast.
          child: Opacity(
            opacity: isWatched ? 0.6 : 1.0,
            child: _poster(context),
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: height),
          child: Row(
            children: [
              const SizedBox(width: posterWidth + AppSpacing.sm),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.xs,
                    AppSpacing.xxs,
                    AppSpacing.xs,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.mdBold.copyWith(
                          color: Theme.of(context).textTheme.bodyLarge?.color,
                        ),
                      ),
                      AppSpacing.gapH4,
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          if (RatingFormat.isMeaningful(voteAverage, null)) ...[
                            RatingLabel(voteAverage),
                            if (runtimeLabel.isNotEmpty)
                              MetaDot(
                                spaced: true,
                                style: AppTextStyles.xs.copyWith(color: faded),
                              ),
                          ],
                          if (runtimeLabel.isNotEmpty)
                            Flexible(
                              child: Text(
                                runtimeLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.xs.copyWith(color: bodyColor),
                              ),
                            ),
                        ],
                      ),
                      if (releaseLabel.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          releaseLabel,
                          style: AppTextStyles.xs.copyWith(color: faded),
                        ),
                      ],
                      if (genres.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          genres,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.xs.copyWith(color: faded),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: AnimatedCheckButton(
                  isWatched: isWatched,
                  isLoading: isLoading,
                  isMovie: true,
                  size: 36.0,
                  onTap: onCheckTap,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
