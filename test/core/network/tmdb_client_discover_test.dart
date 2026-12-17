import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/network/tmdb_client.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('discover lists ask TMDB to leave out softcore and porn', () async {
    await dotenv.load(mergeWith: {});
    final requests = <RequestOptions>[];
    final client = TmdbClient(
      dio: Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              requests.add(options);
              handler.resolve(
                Response(
                  requestOptions: options,
                  data: <String, dynamic>{
                    'results': [
                      <String, dynamic>{'id': 1, 'adult': false},
                      <String, dynamic>{'id': 2, 'adult': true},
                    ],
                  },
                ),
              );
            },
          ),
        ),
    );

    final movies = await client.discoverMoviesWithFilters(language: 'ko');
    final shows = await client.discoverTvShowsWithFilters(language: 'ko');

    expect(requests.map((r) => r.path), ['/discover/movie', '/discover/tv']);
    for (final request in requests) {
      // '|' means "any of these"; ',' would need a title to have all four.
      expect(
        request.queryParameters['without_keywords'],
        '155477|190370|445|18321',
      );
    }
    expect(movies.map((m) => m['id']), [1]);
    expect(shows.map((s) => s['id']), [1]);
  });
}
