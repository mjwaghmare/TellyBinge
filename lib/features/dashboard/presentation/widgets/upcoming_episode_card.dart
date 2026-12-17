import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/date_formats.dart';
import '../../../show_details/presentation/pages/show_details_page.dart';
import '../models/enriched_show.dart';
import '../../../../core/widgets/ticket_card.dart';

class UpcomingEpisodeCard extends StatelessWidget {
  final EnrichedShow enrichedShow;

  const UpcomingEpisodeCard({super.key, required this.enrichedShow});

  /// "Fri 26 Dec · Apple TV". TMDB gives air dates without a time, so no
  /// time is shown rather than a guessed one.
  String? _scheduleLine() {
    final date = enrichedShow.upcomingAirDate;
    final network = enrichedShow.upcomingNetworkName;
    final parts = [
      if (date != null) DateFormats.weekdayDayMonth(date),
      if (network != null && network.isNotEmpty) network,
    ];
    return parts.isEmpty ? null : parts.join('  ·  ');
  }

  @override
  Widget build(BuildContext context) {
    final show = enrichedShow;
    final isDummy = show.rawShowData['id'] == -1;
    final String showTitle = show.rawShowData['name'] ?? 'Unknown';

    // A bundled poster (guest preview) wins over the TMDB paths. The slot is
    // upright, so the poster comes before the wide backdrop.
    final String rawPoster = show.rawShowData['posterPath']?.toString() ?? '';
    final String rawBackdrop =
        show.rawShowData['backdropPath']?.toString() ?? '';
    final String imagePath = rawPoster.isNotEmpty ? rawPoster : rawBackdrop;
    final imageUrl =
        show.rawShowData['posterAsset'] as String? ??
        (imagePath.isEmpty
            ? ''
            : AppConstants.tmdbImageUrl(imagePath, size: 'w342'));

    final daysLeft = show.upcomingDaysLeft;
    final episode = [
      if (show.upcomingEpisodeCode.isNotEmpty) show.upcomingEpisodeCode,
      if (show.upcomingEpisodeTitle.isNotEmpty) show.upcomingEpisodeTitle,
    ].join('  ·  ');
    final schedule = isDummy ? null : _scheduleLine();

    return TicketCard(
      imageUrl: imageUrl,
      fallbackIcon: Icons.tv_outlined,
      title: showTitle,
      // Only premieres get a badge. The old "LATEST" pill just meant
      // "airs soon", which the countdown already says.
      badgeLabel: show.upcomingIsPremiere && !isDummy ? 'Premiere' : null,
      lines: [
        if (episode.isNotEmpty) TicketLine(episode),
        if (schedule != null) TicketLine(schedule, strong: true),
      ],
      stub: daysLeft == null || daysLeft < 0
          ? const SizedBox.shrink()
          : TicketStubCountdown(daysLeft: daysLeft),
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
    );
  }
}
