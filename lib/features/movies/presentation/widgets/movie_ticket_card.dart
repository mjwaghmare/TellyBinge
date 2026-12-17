import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/utils/rating_format.dart';
import '../../../../core/widgets/animated_check_button.dart';
import '../../../../core/widgets/meta_dot.dart';
import '../../../../core/widgets/rating_label.dart';
import '../../../../core/widgets/ticket_card.dart';

/// A movie in list view: running time and the watched check on the stub, or
/// the days left for a movie that isn't out yet ([MovieTicketCard.upcoming]).
///
/// Swipe actions, navigation and the watchlist calls stay with the caller,
/// so the same card can be drawn for real data on the Movies tab and for
/// sample data in the guest preview.
class MovieTicketCard extends StatelessWidget {
  const MovieTicketCard({
    super.key,
    required this.title,
    this.poster = '',
    this.voteAverage = 0.0,
    this.runtimeLabel = '',
    this.releaseLabel = '',
    this.genres = '',
    this.isWatched = false,
    this.isMarking = false,
    this.isShimmering = false,
    this.isLoading = false,
    this.swipe,
    this.onCheckTap,
    this.onTap,
  }) : _isUpcoming = false,
       daysLeft = null;

  const MovieTicketCard.upcoming({
    super.key,
    required this.title,
    required this.daysLeft,
    this.poster = '',
    this.releaseLabel = '',
    this.genres = '',
    this.onTap,
  }) : _isUpcoming = true,
       voteAverage = 0.0,
       runtimeLabel = '',
       isWatched = false,
       isMarking = false,
       isShimmering = false,
       isLoading = false,
       swipe = null,
       onCheckTap = null;

  final String title;

  /// A network poster, or an `assets/` path for the guest preview.
  final String poster;
  final double voteAverage;
  final String runtimeLabel;

  /// The year for a movie that is out, the full date for an upcoming one.
  final String releaseLabel;
  final String genres;
  final bool isWatched;

  /// Being marked watched: the stub tears off.
  final bool isMarking;

  /// The stub is off; the card shimmers before it moves to the history.
  final bool isShimmering;

  /// Being marked unwatched.
  final bool isLoading;

  /// See [TicketCard.swipe].
  final ValueListenable<double>? swipe;

  /// Null when no date is announced.
  final int? daysLeft;
  final bool _isUpcoming;
  final VoidCallback? onCheckTap;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final hasRating = RatingFormat.isMeaningful(voteAverage, null);

    return TicketCard(
      imageUrl: poster,
      title: title,
      dimPoster: isWatched,
      isTearing: isMarking,
      isLoading: isShimmering,
      swipe: swipe,
      onTap: onTap,
      lines: [
        if (hasRating)
          Row(
            children: [
              RatingLabel(voteAverage),
              if (releaseLabel.isNotEmpty) ...[
                MetaDot(spaced: true, style: TicketLine.style(context)),
                Flexible(child: TicketLine(releaseLabel, strong: true)),
              ],
            ],
          )
        else if (releaseLabel.isNotEmpty)
          TicketLine(releaseLabel, strong: true),
        if (genres.isNotEmpty) TicketLine(genres),
      ],
      stub: _isUpcoming
          ? TicketStubCountdown(daysLeft: daysLeft, verb: 'Releases')
          : TicketStubFact(
              label: 'RUNTIME',
              value: runtimeLabel,
              compact: true,
              action: isShimmering
                  ? const TicketCheckBone()
                  : AnimatedCheckButton(
                      isWatched: isWatched || isMarking,
                      isLoading: isLoading,
                      isMovie: true,
                      size: 36.0,
                      onTap: onCheckTap,
                    ),
            ),
    );
  }
}
