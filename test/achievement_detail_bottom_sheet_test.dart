import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/theme/app_theme.dart';
import 'package:popverse/features/profile/domain/models/achievement.dart';
import 'package:popverse/features/profile/presentation/widgets/achievement_detail_bottom_sheet.dart';

void main() {
  const singleTierPending = Achievement(
    id: 'night_owl',
    title: 'Night Owl',
    description: 'Log an item between 1:00 AM and 4:30 AM',
    category: AchievementCategory.habits,
    icon: Icons.nightlight_rounded,
    assetPath: 'assets/awards/night_owl.webp',
    currentValue: 0,
    targetValue: 1,
    isUnlocked: false,
  );

  const singleTierCompleted = Achievement(
    id: 'first_step',
    title: 'First Step',
    description: 'Log your very first Movie or TV Episode',
    category: AchievementCategory.volume,
    icon: Icons.rocket_launch_rounded,
    assetPath: 'assets/awards/first_step.webp',
    currentValue: 1,
    targetValue: 1,
    isUnlocked: true,
  );

  const multiTierSilver = Achievement(
    id: 'movie_buff',
    title: 'Movie Buff',
    description: 'Watch movies to earn higher tiers',
    category: AchievementCategory.volume,
    icon: Icons.movie_creation_rounded,
    assetPath: 'assets/awards/movie_buff.webp',
    tier: AchievementTier.silver,
    currentValue: 100,
    targetValue: 250,
    isUnlocked: true,
    tierTargets: {
      AchievementTier.bronze: 25,
      AchievementTier.silver: 100,
      AchievementTier.gold: 250,
      AchievementTier.diamond: 500,
    },
  );

  const multiTierDiamond = Achievement(
    id: 'movie_buff',
    title: 'Movie Buff',
    description: 'Watch movies to earn higher tiers',
    category: AchievementCategory.volume,
    icon: Icons.movie_creation_rounded,
    assetPath: 'assets/awards/movie_buff.webp',
    tier: AchievementTier.diamond,
    currentValue: 500,
    targetValue: 500,
    isUnlocked: true,
    tierTargets: {
      AchievementTier.bronze: 25,
      AchievementTier.silver: 100,
      AchievementTier.gold: 250,
      AchievementTier.diamond: 500,
    },
  );

  Widget createTestWidget(Achievement achievement) {
    return MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => AchievementDetailBottomSheet.show(
              context,
              achievement,
            ),
            child: const Text('Open Sheet'),
          ),
        ),
      ),
    );
  }

  testWidgets('single-tier pending achievement shows progress indicator and completed/remaining text', (tester) async {
    await tester.pumpWidget(createTestWidget(singleTierPending));
    await tester.tap(find.text('Open Sheet'));
    await tester.pumpAndSettle();

    expect(find.text('Night Owl'), findsOneWidget);
    expect(find.text('0 / 1 completed'), findsOneWidget);
    expect(find.text('1 remaining'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets('single-tier completed achievement does NOT show progress indicator or completed/remaining text', (tester) async {
    await tester.pumpWidget(createTestWidget(singleTierCompleted));
    await tester.tap(find.text('Open Sheet'));
    await tester.pumpAndSettle();

    expect(find.text('First Step'), findsOneWidget);
    expect(find.textContaining('completed'), findsNothing);
    expect(find.textContaining('remaining'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('multi-tier achievement at Silver shows milestone stepper and next Gold goal', (tester) async {
    await tester.pumpWidget(createTestWidget(multiTierSilver));
    await tester.tap(find.text('Open Sheet'));
    await tester.pumpAndSettle();

    // Verify badge title and tier pill
    expect(find.text('Movie Buff'), findsOneWidget);
    expect(find.text('SILVER TIER'), findsOneWidget);

    // Verify milestone labels are present
    expect(find.text('Bronze'), findsOneWidget);
    expect(find.text('Silver'), findsOneWidget);
    expect(find.text('Gold'), findsOneWidget);
    expect(find.text('Diamond'), findsOneWidget);

    // Verify next tier progress towards Gold
    expect(find.text('Next: Gold (100 / 250)'), findsOneWidget);
    expect(find.text('150 remaining'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets('multi-tier achievement at Diamond shows max tier completed state with no progress bar', (tester) async {
    await tester.pumpWidget(createTestWidget(multiTierDiamond));
    await tester.tap(find.text('Open Sheet'));
    await tester.pumpAndSettle();

    expect(find.text('Movie Buff'), findsOneWidget);
    expect(find.text('DIAMOND TIER (MAX)'), findsOneWidget);
    expect(find.text('ALL TIERS COMPLETED'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('nothing is cut off on small screens or with large text', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final loader = FontLoader('PlusJakartaSans');
      for (final weight in const [
        'Regular',
        'Medium',
        'SemiBold',
        'Bold',
        'ExtraBold',
      ]) {
        loader.addFont(
          rootBundle.load('assets/fonts/PlusJakartaSans-$weight.ttf'),
        );
      }
      await loader.load();
    });
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final unlockedAt = DateTime(2026, 12, 30);

    for (final size in const [Size(320, 640), Size(360, 780), Size(640, 320)]) {
      tester.view.physicalSize = size;
      for (final scale in const [1.0, 1.3, 2.0]) {
        for (final achievement in [
          singleTierPending,
          singleTierCompleted.copyWith(unlockedAt: unlockedAt),
          multiTierSilver.copyWith(unlockedAt: unlockedAt),
          multiTierDiamond.copyWith(unlockedAt: unlockedAt),
        ]) {
          await tester.pumpWidget(
            MaterialApp(
              key: UniqueKey(),
              theme: AppTheme.darkTheme(),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: Builder(
                builder: (context) => TextButton(
                  onPressed: () =>
                      AchievementDetailBottomSheet.show(context, achievement),
                  child: const Text('Open'),
                ),
              ),
            ),
          );
          await tester.tap(find.text('Open'));
          await tester.pumpAndSettle();
          expect(find.text(achievement.title), findsOneWidget);
          expect(
            tester.takeException(),
            isNull,
            reason: '${achievement.id} at $size, text x$scale',
          );
        }
      }
    }
  });

  testWidgets('badge emblem plays entrance animation and can be tapped to re-spin', (tester) async {
    await tester.pumpWidget(createTestWidget(singleTierCompleted));
    await tester.tap(find.text('Open Sheet'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.byType(Image), findsOneWidget);

    final settledTransforms = tester.widgetList<Transform>(
      find.ancestor(of: find.byType(Image), matching: find.byType(Transform)),
    ).toList();
    // Index 1 corresponds to Transform.scale wrapping the emblem
    final settledScale = settledTransforms[1].transform.storage[0];
    expect(settledScale, equals(1.0));

    // Tap on badge to trigger interactive spin
    await tester.tap(find.byType(Image));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    // Inspect the badge's Transform scale during in-progress replay and verify it differs from settled value
    final inProgressTransforms = tester.widgetList<Transform>(
      find.ancestor(of: find.byType(Image), matching: find.byType(Transform)),
    ).toList();
    final inProgressScale = inProgressTransforms[1].transform.storage[0];
    expect(inProgressScale, isNot(equals(settledScale)));

    await tester.pumpAndSettle();

    final finalTransforms = tester.widgetList<Transform>(
      find.ancestor(of: find.byType(Image), matching: find.byType(Transform)),
    ).toList();
    expect(finalTransforms[1].transform.storage[0], equals(1.0));
  });

  test('isMaxTier and nextTier derive ordering from threshold values rather than map insertion order', () {
    // Deliberately unordered map
    const unorderedAchievement = Achievement(
      id: 'custom',
      title: 'Custom',
      description: 'Test threshold ordering',
      category: AchievementCategory.volume,
      icon: Icons.star,
      assetPath: 'assets/awards/first_step.webp',
      tier: AchievementTier.gold,
      currentValue: 150,
      targetValue: 250,
      tierTargets: {
        AchievementTier.diamond: 500,
        AchievementTier.bronze: 25,
        AchievementTier.gold: 250,
        AchievementTier.silver: 100,
      },
    );

    // Highest threshold is diamond (500), but active tier is gold (250) -> false
    expect(unorderedAchievement.isMaxTier, isFalse);

    // Smallest threshold > 150 is gold (250)
    expect(unorderedAchievement.nextTier, equals(AchievementTier.gold));
    expect(unorderedAchievement.nextTierTarget, equals(250));

    // When at 500 (max threshold)
    final maxAchievement = unorderedAchievement.copyWith(
      tier: AchievementTier.diamond,
      currentValue: 500,
    );
    expect(maxAchievement.isMaxTier, isTrue);
    expect(maxAchievement.nextTier, isNull);
  });
}
