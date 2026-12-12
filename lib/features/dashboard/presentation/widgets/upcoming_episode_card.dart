import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../show_details/presentation/pages/show_details_page.dart';
import '../models/enriched_show.dart';
import 'episode_card_layout.dart';

class UpcomingEpisodeCard extends StatelessWidget {
  final EnrichedShow enrichedShow;

  const UpcomingEpisodeCard({super.key, required this.enrichedShow});

  Widget _buildRightSide(BuildContext context) {
    final daysLeft = enrichedShow.upcomingDaysLeft;
    final networkName = enrichedShow.upcomingNetworkName;

    if (daysLeft != null && daysLeft >= 7) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '$daysLeft',
            style: AppTextStyles.xl.copyWith(
              color: Theme.of(context).textTheme.bodyLarge?.color,
              height: 1.0,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            daysLeft == 1 ? 'DAY' : 'DAYS',
            style: AppTextStyles.xs.copyWith(
              color: context.adaptiveColor(
                light: AppColors.lightTextTertiary,
                dark: AppColors.textTertiary,
              ),
              fontSize: 10.0,
              letterSpacing: 1.0,
            ),
          ),
        ],
      );
    } else if (networkName != null && networkName.isNotEmpty) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          AppSpacing.gapH12,
          Text(
            networkName,
            style: AppTextStyles.xs.copyWith(
              color: context.adaptiveColor(
                light: AppColors.lightTextTertiary,
                dark: AppColors.textTertiary,
              ),
              fontSize: 11.0,
            ),
          ),
        ],
      );
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    final show = enrichedShow;
    final isDummy = show.rawShowData['id'] == -1;
    final String showTitle = show.rawShowData['name'] ?? 'Unknown';

    final String rawBackdrop = show.rawShowData['backdropPath']?.toString() ?? '';
    final String rawPoster = show.rawShowData['posterPath']?.toString() ?? '';
    final imageUrl = rawBackdrop.isNotEmpty
        ? AppConstants.tmdbImageUrl(rawBackdrop, size: 'w500')
        : (rawPoster.isNotEmpty
            ? AppConstants.tmdbImageUrl(rawPoster, size: 'w500')
            : '');

    return GestureDetector(
      onTap: () {
        if (isDummy) return;
        final showId = show.rawShowData['id'];
        Navigator.push(
          context,
          CupertinoPageRoute(
            builder: (context) => ShowDetailsPage(
              mediaId: showId,
              mediaType: 'tv',
              title: show.rawShowData['name'] ?? '',
            ),
          ),
        );
      },
      child: Container(
        margin: AppSpacing.cardMargin,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(8.0),
        ),
        child: EpisodeCardLayout(
          imageUrl: imageUrl,
          imageWidth: 130,
          showTitle: showTitle,
          episodeCode: show.upcomingEpisodeCode,
          episodeTitle: show.upcomingEpisodeTitle,
          // Only premieres get a badge. The old "LATEST" pill just meant
          // "airs soon", which the countdown already says.
          badgeLabel: show.upcomingIsPremiere ? 'Premiere' : null,
          isDummy: isDummy,
          trailing: _buildRightSide(context),
        ),
      ),
    );
  }
}
