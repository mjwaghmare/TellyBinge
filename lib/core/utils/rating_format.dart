/// When a TMDB score is worth showing, and how to word its vote count.
///
/// A score from a handful of votes is noise ("10.0" from two people), and
/// an unreleased title's "0.0" isn't a score at all, so both are hidden
/// rather than shown as if they meant something.
class RatingFormat {
  RatingFormat._();

  /// Votes a movie or show needs before its score is shown.
  static const int minVotes = 10;

  /// Votes an episode needs. Episodes get far fewer votes than their show,
  /// so the title bar would hide nearly every episode score.
  static const int minEpisodeVotes = 3;

  /// Whether [average] is worth showing.
  ///
  /// [voteCount] null means the count isn't known (items saved before it
  /// was stored); then only scores below 1.0 are hidden, as before.
  static bool isMeaningful(
    num? average,
    int? voteCount, {
    int minVotes = RatingFormat.minVotes,
  }) {
    final avg = average?.toDouble() ?? 0.0;
    if (voteCount == null) return avg >= 1.0;
    return avg > 0 && voteCount >= minVotes;
  }

  /// Reads `vote_average` and `vote_count` from a TMDB item.
  static bool isMeaningfulItem(
    Map<dynamic, dynamic> item, {
    int minVotes = RatingFormat.minVotes,
  }) {
    final count = item['vote_count'];
    return isMeaningful(
      item['vote_average'] as num?,
      count is num ? count.toInt() : null,
      minVotes: minVotes,
    );
  }

  /// "1 rating", "12 ratings", "1.2K ratings", "15K ratings".
  static String voteCount(int count) {
    if (count >= 1000) {
      // One decimal below 10K ("1.2K"), whole thousands above ("15K").
      final tenths = (count / 100).round();
      final text = tenths >= 100 || tenths % 10 == 0
          ? (count / 1000).round().toString()
          : (tenths / 10).toStringAsFixed(1);
      return '${text}K ratings';
    }
    return count == 1 ? '1 rating' : '$count ratings';
  }

  /// What a details page says instead of a score it doesn't show.
  static String missingLabel(int voteCount, {bool released = true}) {
    if (!released || voteCount == 0) return 'Not rated yet';
    return 'Not enough ratings yet';
  }
}
