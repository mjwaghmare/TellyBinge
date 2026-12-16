import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/theme/app_theme.dart';
import 'package:popverse/core/widgets/status_badge.dart';
import 'package:popverse/features/profile/presentation/widgets/library_poster_badges.dart';

void main() {
  // A third of a 360 dp wide phone, at the grid's 2:3 ratio.
  Future<void> pump(WidgetTester tester, Widget badges, {double textScale = 1}) {
    return tester.pumpWidget(MaterialApp(
      theme: AppTheme.darkTheme(),
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Center(child: SizedBox(width: 116, height: 174, child: badges)),
      ),
    ));
  }

  for (final scale in [1.0, 1.3]) {
    testWidgets('no badge covers another on a stopped favorite (text x$scale)', (tester) async {
      await pump(
        tester,
        const LibraryPosterBadges(
          isMovie: false,
          isFavorite: true,
          watchedCount: 8,
          totalEpisodes: 16,
          showStopped: true,
        ),
        textScale: scale,
      );

      expect(tester.takeException(), isNull);
      final rects = {
        'heart': tester.getRect(find.byIcon(Icons.favorite)),
        'count': tester.getRect(find.text('8/16')),
        'stopped': tester.getRect(find.byType(StatusBadge)),
        'progress': tester.getRect(find.byType(LinearProgressIndicator)),
      };
      final names = rects.keys.toList();
      for (var i = 0; i < names.length; i++) {
        for (var j = i + 1; j < names.length; j++) {
          expect(
            rects[names[i]]!.overlaps(rects[names[j]]!),
            isFalse,
            reason: '${names[i]} overlaps ${names[j]}',
          );
        }
      }
    });
  }

  testWidgets('keeps the episode count when the stopped badge is off', (tester) async {
    await pump(
      tester,
      const LibraryPosterBadges(isMovie: false, watchedCount: 8, totalEpisodes: 16),
    );
    expect(find.text('8/16'), findsOneWidget);
    expect(find.byType(StatusBadge), findsNothing);
  });

  testWidgets('movies show only the favorite heart', (tester) async {
    await pump(tester, const LibraryPosterBadges(isMovie: true, isFavorite: true));
    expect(find.byIcon(Icons.favorite), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byType(StatusBadge), findsNothing);
  });
}
