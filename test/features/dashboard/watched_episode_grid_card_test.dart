import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/theme/app_theme.dart';
import 'package:popverse/features/dashboard/domain/models/watch_history_item.dart';
import 'package:popverse/features/dashboard/presentation/widgets/watched_episode_grid_card.dart';

void main() {
  testWidgets('names the episode on the poster and to screen readers', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme(),
        home: const Center(
          child: SizedBox(
            width: 112,
            height: 168,
            child: WatchedEpisodeGridCard(
              item: WatchHistoryItem(
                id: '1',
                showId: 1,
                showName: "The Devil's Hour",
                episodeKey: '3-1',
                episodeTitle: 'What Would Be',
                watchedAt: '2026-12-16',
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('S03 | E01'), findsOneWidget);
    expect(
      find.bySemanticsLabel("The Devil's Hour, season 3 episode 1, watched"),
      findsOneWidget,
    );
    semantics.dispose();
  });
}
