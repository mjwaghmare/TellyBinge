import 'package:flutter/material.dart';

import '../../../../core/theme/status_colors.dart';
import '../../../../core/widgets/status_badge.dart';

/// Semantic classification for TV show lifecycle states.
enum TvShowStatusType {
  returning,
  newSeries,
  ended,
  cancelled,
  upcoming,
  unknown,
}

/// A prominent, token-compliant status badge/chip indicating the TV show lifecycle
/// (e.g. "RETURNING SERIES", "NEW SERIES", "ENDED", "CANCELLED", "IN PRODUCTION").
///
/// Designed to provide industry-standard visual parity with TV Time & Serializd
/// with full dark/light theme awareness and high-contrast hero overlay support.
class TvStatusBadge extends StatelessWidget {
  const TvStatusBadge({
    super.key,
    required this.status,
    this.numberOfSeasons,
    this.firstAirDate,
    this.isHero = true,
  });

  /// The raw status string from TMDB (e.g. "Returning Series", "Ended", "Canceled").
  final String status;

  /// Total number of seasons for the TV show (if available).
  final int? numberOfSeasons;

  /// The first air date (e.g. "2026-10-15") to detect if the show is upcoming.
  final String? firstAirDate;

  /// Whether this badge is rendered on a dark media backdrop/hero overlay.
  final bool isHero;

  static TvShowStatusType parseStatus(
    String status, {
    int? numberOfSeasons,
    String? firstAirDate,
  }) {
    final s = status.trim().toLowerCase();
    if (s == 'returning series' || s == 'returning') {
      if (firstAirDate != null && firstAirDate.isNotEmpty) {
        try {
          final airDate = DateTime.parse(firstAirDate);
          final now = DateTime.now();
          final today = DateTime.utc(now.year, now.month, now.day);
          final airDay = DateTime.utc(airDate.year, airDate.month, airDate.day);
          if (airDay.isAfter(today)) {
            return TvShowStatusType.upcoming;
          }
        } catch (_) {}
      }

      if (numberOfSeasons == 1) {
        return TvShowStatusType.newSeries;
      }

      return TvShowStatusType.returning;
    }
    if (s == 'ended') {
      return TvShowStatusType.ended;
    }
    if (s == 'canceled' || s == 'cancelled') {
      return TvShowStatusType.cancelled;
    }
    if (s == 'in production' ||
        s == 'planned' ||
        s == 'post production' ||
        s == 'pilot') {
      return TvShowStatusType.upcoming;
    }
    return TvShowStatusType.unknown;
  }

  static String getLabel(String status, TvShowStatusType type) {
    switch (type) {
      case TvShowStatusType.returning:
        return 'RETURNING SERIES';
      case TvShowStatusType.newSeries:
        return 'NEW SERIES';
      case TvShowStatusType.ended:
        return 'ENDED';
      case TvShowStatusType.cancelled:
        return 'CANCELLED';
      case TvShowStatusType.upcoming:
        final s = status.trim().toLowerCase();
        if (s == 'in production') return 'IN PRODUCTION';
        if (s == 'planned') return 'PLANNED';
        return 'UPCOMING';
      case TvShowStatusType.unknown:
        return status.trim().toUpperCase();
    }
  }

  /// Lifecycle → shared status tone (see [StatusTone]). Returning and new
  /// series are still airing, so they share the airing blue; ended is
  /// neutral; only cancelled is red.
  static StatusTone toneFor(TvShowStatusType type) => switch (type) {
        TvShowStatusType.returning ||
        TvShowStatusType.newSeries ||
        TvShowStatusType.upcoming =>
          StatusTone.airing,
        TvShowStatusType.ended || TvShowStatusType.unknown => StatusTone.inactive,
        TvShowStatusType.cancelled => StatusTone.cancelled,
      };

  @override
  Widget build(BuildContext context) {
    final trimmed = status.trim();
    if (trimmed.isEmpty) return const SizedBox.shrink();

    final statusType = parseStatus(
      trimmed,
      numberOfSeasons: numberOfSeasons,
      firstAirDate: firstAirDate,
    );
    return StatusBadge(
      label: getLabel(trimmed, statusType),
      tone: toneFor(statusType),
      onDarkBackdrop: isHero,
    );
  }
}
