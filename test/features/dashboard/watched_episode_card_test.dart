import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/theme/app_theme.dart';
import 'package:popverse/core/widgets/ticket_card.dart';
import 'package:popverse/features/dashboard/domain/models/watch_history_item.dart';
import 'package:popverse/features/dashboard/presentation/widgets/watched_episode_card.dart';

void main() {
  // The real font: the 2 px overflow this guards against depends on its
  // line height.
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final loader = FontLoader('PlusJakartaSans');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      loader.addFont(
        rootBundle.load('assets/fonts/PlusJakartaSans-$weight.ttf'),
      );
    }
    await loader.load();
  });

  Future<double> cardHeight(WidgetTester tester, double textScale) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme(),
        home: Scaffold(
          body: ListView(
            children: const [
              WatchedEpisodeCard(
                item: WatchHistoryItem(
                  id: '1',
                  showId: 1,
                  showName: "The Devil's Hour",
                  episodeKey: '3-1',
                  episodeTitle: 'What Would Be',
                  watchedAt: '2026-12-16',
                ),
              ),
            ],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    return tester.getSize(find.byType(IntrinsicHeight)).height;
  }

  testWidgets('text fits the card at normal size', (tester) async {
    expect(await cardHeight(tester, 1.0), TicketCard.minHeight);
  });

  testWidgets('card grows with 2x system font', (tester) async {
    expect(await cardHeight(tester, 2.0), greaterThan(TicketCard.minHeight));
  });
}
