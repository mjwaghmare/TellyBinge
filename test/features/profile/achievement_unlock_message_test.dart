import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/widgets/app_bottom_sheet.dart';
import 'package:popverse/core/widgets/app_snackbar.dart';
import 'package:popverse/features/profile/domain/models/achievement.dart';
import 'package:popverse/features/profile/presentation/widgets/achievement_detail_bottom_sheet.dart';
import 'package:popverse/features/profile/presentation/widgets/achievement_unlock_message.dart';

Achievement _unlocked(String id, String title, [AchievementTier? tier]) =>
    Achievement(
      id: id,
      title: title,
      description: 'Description',
      category: AchievementCategory.volume,
      icon: Icons.star,
      assetPath: 'assets/awards/first_step.webp',
      targetValue: 1,
      isUnlocked: true,
      tier: tier ?? AchievementTier.none,
    );

void main() {
  late GlobalKey<NavigatorState> navigatorKey;

  Future<BuildContext> pumpApp(WidgetTester tester) async {
    navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        home: const Scaffold(body: Text('Home')),
      ),
    );
    return tester.element(find.text('Home'));
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  /// Closes what is left, so no timer outlives the test.
  Future<void> finish(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
  }

  testWidgets('an unlock is a message, not a sheet; View opens it', (
    tester,
  ) async {
    await pumpApp(tester);
    AchievementUnlockMessage.show(navigatorKey, [
      _unlocked('movie_buff', 'Movie Buff', AchievementTier.gold),
    ]);
    await settle(tester);

    expect(
      find.text('Achievement unlocked: Movie Buff (Gold)'),
      findsOneWidget,
    );
    expect(find.byType(AchievementDetailBottomSheet), findsNothing);

    await tester.tap(find.text('View'));
    await tester.pumpAndSettle();
    expect(find.byType(AchievementDetailBottomSheet), findsOneWidget);
    await finish(tester);
  });

  testWidgets('several unlocks share one message', (tester) async {
    await pumpApp(tester);
    AchievementUnlockMessage.show(navigatorKey, [_unlocked('a', 'A')]);
    AchievementUnlockMessage.show(navigatorKey, [
      _unlocked('b', 'B', AchievementTier.bronze),
      _unlocked('b', 'B', AchievementTier.silver),
    ]);
    await settle(tester);

    expect(find.text('2 achievements unlocked'), findsOneWidget);
    await finish(tester);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('it waits for Undo to close, even a second one', (tester) async {
    final context = await pumpApp(tester);
    var undone = 0;
    void showUndo(String message) => AppSnackbar.showWithAction(
      context,
      message: message,
      actionLabel: 'Undo',
      onAction: () => undone++,
    );

    showUndo('First');
    AchievementUnlockMessage.show(navigatorKey, [_unlocked('a', 'A')]);
    await settle(tester);
    showUndo('Second');
    await settle(tester);

    expect(find.textContaining('Achievement unlocked'), findsNothing);
    await tester.tap(find.text('Undo'));
    expect(undone, 1);
    await settle(tester);
    expect(find.text('Achievement unlocked: A'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('it waits until an open sheet is closed', (tester) async {
    final context = await pumpApp(tester);
    unawaited(
      AppBottomSheet.show<void>(context, builder: (_) => const Text('Sheet')),
    );
    await tester.pumpAndSettle();
    AchievementUnlockMessage.show(navigatorKey, [_unlocked('a', 'A')]);
    await settle(tester);
    expect(find.byType(SnackBar), findsNothing);

    navigatorKey.currentState!.pop();
    await settle(tester);
    expect(find.text('Achievement unlocked: A'), findsOneWidget);
    await finish(tester);
  });
}
