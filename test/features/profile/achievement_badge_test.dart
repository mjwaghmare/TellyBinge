import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/theme/app_colors.dart';
import 'package:popverse/core/theme/app_theme.dart';
import 'package:popverse/features/profile/domain/models/achievement.dart';
import 'package:popverse/features/profile/presentation/widgets/achievement_badge.dart';

Achievement _a({required bool unlocked, AchievementTier tier = AchievementTier.none}) =>
    Achievement(
      id: 'movie_buff',
      title: 'Movie Buff',
      description: '',
      category: AchievementCategory.volume,
      icon: Icons.movie_creation_rounded,
      targetValue: 1,
      isUnlocked: unlocked,
      tier: tier,
    );

void main() {
  Future<BoxDecoration> pump(WidgetTester tester, Achievement a) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.darkTheme(),
      home: Center(child: AchievementBadge(achievement: a, size: 80)),
    ));
    expect(find.byIcon(Icons.movie_creation_rounded), findsOneWidget);
    return tester.widget<Container>(find.byType(Container)).decoration! as BoxDecoration;
  }

  testWidgets('unlocked badge is filled with its tier color', (tester) async {
    final d = await pump(tester, _a(unlocked: true, tier: AchievementTier.gold));
    expect(d.color, AppColors.gold);
    expect(d.border, isNull);
  });

  testWidgets('locked badge is a neutral outlined disc', (tester) async {
    final d = await pump(tester, _a(unlocked: false, tier: AchievementTier.gold));
    expect(d.color, AppColors.surfaceElevated);
    expect(d.border, isNotNull);
  });
}
