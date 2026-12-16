import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/utils/language_names.dart';
import 'package:popverse/features/search/data/explore_sources.dart';

void main() {
  test('names TMDB language codes', () {
    expect(languageNameOf('ko'), 'Korean');
    expect(languageNameOf('DE'), 'German');
    expect(languageNameOf('cn'), 'Cantonese');
  });

  test('hides empty codes and "no language", keeps unknown ones', () {
    expect(languageNameOf(null), isNull);
    expect(languageNameOf(''), isNull);
    expect(languageNameOf('xx'), isNull);
    expect(languageNameOf('qq'), 'QQ');
  });

  test('agrees with the Explore filter', () {
    for (final l in kExploreLanguages) {
      expect(languageNameOf(l.code), l.label);
    }
  });
}
