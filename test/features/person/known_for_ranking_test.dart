import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/features/person/domain/known_for_ranking.dart';

Map<String, dynamic> tv(
  String name, {
  required String character,
  required int votes,
  int episodes = 1,
  List<int> genres = const [18],
  double popularity = 10,
}) => {
  'media_type': 'tv',
  'name': name,
  'character': character,
  'vote_count': votes,
  'episode_count': episodes,
  'genre_ids': genres,
  'popularity': popularity,
};

Map<String, dynamic> movie(
  String title, {
  required String character,
  required int votes,
  int? order,
  List<int> genres = const [18],
  double popularity = 10,
}) => {
  'media_type': 'movie',
  'title': title,
  'character': character,
  'vote_count': votes,
  'order': ?order,
  'genre_ids': genres,
  'popularity': popularity,
};

List<String> titles(List<Map<String, dynamic>> credits) =>
    [for (final c in credits) (c['title'] ?? c['name']) as String];

void main() {
  test('signature roles lead, talk-show visits and cameos do not', () {
    // Shaped like Bryan Cranston's real TMDB credits, where the old
    // popularity sort put every one of these talk shows first.
    final ranked = KnownForRanking.rank([
      tv('The Tonight Show', character: 'Self - Guest', votes: 413,
          episodes: 3, genres: [35, 10767], popularity: 400),
      tv('The Daily Show', character: 'Self', votes: 689,
          episodes: 2, genres: [10763, 35], popularity: 300),
      tv('The Simpsons', character: 'Walter White (voice)', votes: 11247,
          genres: [16, 35], popularity: 250),
      tv('Breaking Bad', character: 'Walter White', votes: 16000,
          episodes: 62, popularity: 120),
      movie('Drive', character: 'Shannon', votes: 13000, order: 2),
      tv('Malcolm in the Middle', character: 'Hal', votes: 3000,
          episodes: 151, genres: [35]),
    ]);

    expect(titles(ranked).first, 'Breaking Bad');
    expect(
      titles(ranked).take(3),
      containsAll(['Breaking Bad', 'Drive', 'Malcolm in the Middle']),
    );
    // A one-episode cameo on a hugely voted show ranks below real roles…
    expect(
      titles(ranked).indexOf('The Simpsons'),
      greaterThan(titles(ranked).indexOf('Malcolm in the Middle')),
    );
    // …and guest appearances go last.
    expect(
      titles(ranked).skip(4),
      unorderedEquals(['The Daily Show', 'The Tonight Show']),
    );
  });

  test('nothing is dropped, so filmography counts stay the same', () {
    final credits = [
      tv('Jimmy Kimmel Live!', character: 'Self - Guest', votes: 233,
          genres: [10767]),
      movie('Inception', character: 'Dom Cobb', votes: 41010, order: 0),
      movie('The Oscars', character: 'Self', votes: 91),
    ];
    expect(KnownForRanking.rank(credits), hasLength(3));
  });

  test('movie leads outrank small parts in better-known films', () {
    final ranked = KnownForRanking.rank([
      movie('Big Film', character: 'Waiter', votes: 20000, order: 25),
      movie('Lead Role', character: 'Hero', votes: 9000, order: 0),
    ]);
    expect(titles(ranked), ['Lead Role', 'Big Film']);
  });

  group('guest appearances', () {
    test('playing themselves, in any wording', () {
      for (final character in [
        'Self',
        'Himself',
        'Herself',
        'Self - Guest',
        'Self (uncredited)',
        'Self - Nominee',
      ]) {
        expect(
          KnownForRanking.isGuestAppearance(
            tv('Show', character: character, votes: 100),
          ),
          isTrue,
          reason: character,
        );
      }
    });

    test('talk, news and reality shows even without "Self"', () {
      for (final genre in [10767, 10763, 10764]) {
        expect(
          KnownForRanking.isGuestAppearance(
            tv('Show', character: '', votes: 100, genres: [genre]),
          ),
          isTrue,
        );
      }
    });

    test('a long-running host keeps their own show near the top', () {
      final host = tv('The Tonight Show', character: 'Self - Host',
          votes: 413, episodes: 1500, genres: [35, 10767]);
      expect(KnownForRanking.isGuestAppearance(host), isFalse);

      final ranked = KnownForRanking.rank([
        tv('Other Show', character: 'Self - Guest', votes: 900,
            genres: [10767]),
        movie('Small Film', character: 'Cop', votes: 50, order: 8),
        host,
      ]);
      expect(titles(ranked).first, 'The Tonight Show');
    });

    test('guest-hosting a single episode is still a guest spot', () {
      expect(
        KnownForRanking.isGuestAppearance(
          tv('SNL', character: 'Self - Host', votes: 562, episodes: 1,
              genres: [35, 10763]),
        ),
        isTrue,
      );
    });

    test('fiction with a named role is not a guest spot', () {
      expect(
        KnownForRanking.isGuestAppearance(
          tv('Breaking Bad', character: 'Walter White', votes: 16000),
        ),
        isFalse,
      );
    });
  });

  test('a title listed twice keeps the real role, not the guest spot', () {
    final role = tv('Show', character: 'Detective', votes: 500, episodes: 40);
    final guest = tv('Show', character: 'Self', votes: 500, episodes: 1);
    expect(KnownForRanking.stronger(role, guest), same(role));
    expect(KnownForRanking.stronger(guest, role), same(role));
  });

  test('directing counts as a lead', () {
    expect(
      KnownForRanking.roleWeight({'media_type': 'movie', 'job': 'Director'}),
      1,
    );
  });
}
