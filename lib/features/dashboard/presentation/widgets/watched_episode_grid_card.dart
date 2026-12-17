import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../show_details/presentation/pages/show_details_page.dart';
import '../../domain/models/watch_history_item.dart';

/// A watched episode as a poster, for the Shows tab's grid view. The episode
/// number sits on the poster because one show can appear several times.
/// Tapping opens the show; marking unwatched stays in list view.
class WatchedEpisodeGridCard extends StatelessWidget {
  const WatchedEpisodeGridCard({super.key, required this.item});

  final WatchHistoryItem item;

  @override
  Widget build(BuildContext context) {
    final posterPath = item.showPoster;
    final placeholder = Container(
      color: context.palette.surfaceElevated,
      child: Icon(Icons.tv_outlined, color: context.textTertiary),
    );

    return Semantics(
      container: true,
      button: true,
      label: '${item.showName}, ${item.spokenCode}, watched',
      child: GestureDetector(
        onTap: () => Navigator.push(
          context,
          CupertinoPageRoute(
            builder: (context) => ShowDetailsPage(
              mediaId: item.showId,
              mediaType: 'tv',
              title: item.showName,
              initialTabIndex: 1,
            ),
          ),
        ),
        child: ExcludeSemantics(
          child: Container(
            margin: AppSpacing.allXXS,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              color: Theme.of(context).cardColor,
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Only the artwork is dimmed; the number stays readable.
                Opacity(
                  opacity: 0.6,
                  child: posterPath != null && posterPath.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: AppConstants.tmdbImageUrl(
                            posterPath,
                            size: 'w342',
                          ),
                          fit: BoxFit.cover,
                          memCacheWidth: 360,
                          placeholder: (context, url) => Container(
                            color: context.palette.surfaceElevated,
                          ),
                          errorWidget: (context, url, error) => placeholder,
                        )
                      : placeholder,
                ),
                Positioned(
                  left: 4,
                  right: 4,
                  bottom: 4,
                  child: Align(
                    alignment: Alignment.bottomLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(AppRadius.xs),
                      ),
                      child: Text(
                        item.displayCode,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.xsBold.copyWith(
                          color: AppColors.textOnPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
