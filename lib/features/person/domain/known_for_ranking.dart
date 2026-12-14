import 'dart:math' as math;

/// Orders a person's credits so "Known for" leads with their signature
/// roles, not talk-show visits or one-episode cameos.
///
/// Nothing is dropped, so counts and the full filmography stay complete:
/// guest appearances (playing themselves, or on talk, news and reality
/// shows) go to the end, and everything else is ranked by how well known the
/// work is (its vote count, which is steadier than this week's popularity)
/// weighted by the size of the role.
abstract final class KnownForRanking {
  static const int _talkGenre = 10767;
  static const int _newsGenre = 10763;
  static const int _realityGenre = 10764;
  static const Set<int> _nonFictionTvGenres = {
    _talkGenre,
    _newsGenre,
    _realityGenre,
  };

  /// Hosting at least this many episodes makes a "Self" credit the
  /// person's own show, not a guest spot.
  static const int hostEpisodeThreshold = 10;

  /// TV credits reach full weight at this many episodes.
  static const int _fullWeightEpisodes = 20;

  static final RegExp _self = RegExp(
    r'\b(self|himself|herself|themselves)\b',
    caseSensitive: false,
  );
  static final RegExp _host = RegExp(
    r'\b(host|co-host|presenter|anchor)\b',
    caseSensitive: false,
  );

  /// Returns [credits] sorted best-known first. Ties keep their order.
  static List<Map<String, dynamic>> rank(List<Map<String, dynamic>> credits) {
    final indexed = credits.indexed.toList();
    indexed.sort((a, b) {
      final byScore = score(b.$2).compareTo(score(a.$2));
      return byScore != 0 ? byScore : a.$1.compareTo(b.$1);
    });
    return [for (final (_, credit) in indexed) credit];
  }

  /// The higher of two credits for the same work, so a guest spot never
  /// replaces a real role when a title is listed twice.
  static Map<String, dynamic> stronger(
    Map<String, dynamic> a,
    Map<String, dynamic> b,
  ) => score(b) > score(a) ? b : a;

  /// Ranking score: guest appearances always sort below real roles.
  static double score(Map<String, dynamic> credit) {
    final votes = (credit['vote_count'] as num?)?.toDouble() ?? 0;
    final value = math.log(votes + 1) / math.ln10 * roleWeight(credit);
    return isGuestAppearance(credit) ? value - 1000 : value;
  }

  /// True for appearances as themselves or on talk, news and reality shows,
  /// except hosting a show for [hostEpisodeThreshold]+ episodes.
  static bool isGuestAppearance(Map<String, dynamic> credit) {
    final character = (credit['character'] as String? ?? '').trim();
    final episodes = (credit['episode_count'] as num?)?.toInt() ?? 0;
    if (_host.hasMatch(character) && episodes >= hostEpisodeThreshold) {
      return false;
    }
    if (_self.hasMatch(character)) return true;

    final genres = (credit['genre_ids'] as List?)?.whereType<num>().map(
      (g) => g.toInt(),
    );
    if (genres != null && genres.any(_nonFictionTvGenres.contains)) return true;

    // A TV credit with no role named is almost always an appearance.
    return credit['media_type'] == 'tv' && character.isEmpty &&
        credit['job'] == null;
  }

  /// How big the part is, 0–1.
  ///
  /// Directing or creating counts fully. TV grows with episodes (a single
  /// episode is a quarter, [_fullWeightEpisodes]+ is full); movies follow
  /// cast order (leads full, supporting less, small parts least).
  static double roleWeight(Map<String, dynamic> credit) {
    final job = credit['job'] as String?;
    if (job == 'Director' || job == 'Creator') return 1;

    if (credit['media_type'] == 'tv') {
      final episodes = math.max(
        1,
        (credit['episode_count'] as num?)?.toInt() ?? 1,
      );
      final grown =
          0.25 +
          0.75 * math.log(episodes) / math.log(_fullWeightEpisodes);
      return grown.clamp(0.25, 1.0);
    }

    final order = (credit['order'] as num?)?.toInt();
    if (order == null) return 0.6;
    if (order <= 2) return 1;
    if (order <= 6) return 0.75;
    return 0.45;
  }
}
