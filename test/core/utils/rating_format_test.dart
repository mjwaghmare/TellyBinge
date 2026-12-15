import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/utils/rating_format.dart';

void main() {
  group('isMeaningful', () {
    test('needs a score and at least minVotes votes', () {
      expect(RatingFormat.isMeaningful(10.0, 2), isFalse, reason: '10.0 from two votes');
      expect(RatingFormat.isMeaningful(8.0, 9), isFalse);
      expect(RatingFormat.isMeaningful(8.0, 10), isTrue);
      expect(RatingFormat.isMeaningful(0.0, 0), isFalse, reason: 'unreleased');
      expect(RatingFormat.isMeaningful(0.0, 500), isFalse);
    });

    test('episodes use the lower bar', () {
      const ep = RatingFormat.minEpisodeVotes;
      expect(RatingFormat.isMeaningful(9.0, 2, minVotes: ep), isFalse);
      expect(RatingFormat.isMeaningful(9.0, 3, minVotes: ep), isTrue);
    });

    test('an unknown count keeps the old 1.0 rule', () {
      expect(RatingFormat.isMeaningful(7.5, null), isTrue);
      expect(RatingFormat.isMeaningful(0.5, null), isFalse);
      expect(RatingFormat.isMeaningful(null, null), isFalse);
    });

    test('reads TMDB items', () {
      expect(RatingFormat.isMeaningfulItem({'vote_average': 10, 'vote_count': 2}), isFalse);
      expect(RatingFormat.isMeaningfulItem({'vote_average': 8.4, 'vote_count': 500}), isTrue);
      expect(RatingFormat.isMeaningfulItem({'vote_average': 7.1}), isTrue);
      expect(RatingFormat.isMeaningfulItem(<String, dynamic>{}), isFalse);
    });
  });

  test('voteCount words the count', () {
    expect(RatingFormat.voteCount(0), '0 ratings');
    expect(RatingFormat.voteCount(1), '1 rating');
    expect(RatingFormat.voteCount(12), '12 ratings');
    expect(RatingFormat.voteCount(999), '999 ratings');
    expect(RatingFormat.voteCount(1000), '1K ratings');
    expect(RatingFormat.voteCount(1240), '1.2K ratings');
    expect(RatingFormat.voteCount(9960), '10K ratings');
    expect(RatingFormat.voteCount(15420), '15K ratings');
  });

  test('missingLabel says why there is no score', () {
    expect(RatingFormat.missingLabel(0, released: false), 'Not rated yet');
    expect(RatingFormat.missingLabel(4, released: false), 'Not rated yet');
    expect(RatingFormat.missingLabel(0), 'Not rated yet');
    expect(RatingFormat.missingLabel(4), 'Not enough ratings yet');
  });
}
