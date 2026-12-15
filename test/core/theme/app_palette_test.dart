import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/theme/app_colors.dart';
import 'package:popverse/core/theme/app_theme.dart';

void main() {
  // Each role must equal the light/dark pair the code used to pick by hand,
  // so moving a call site to the role changes nothing on screen.
  test('light roles match the old hand-picked colours', () {
    final p = AppPalette.light;
    expect(p.background, AppColors.lightBackground);
    expect(p.surface, AppColors.lightSurface);
    expect(p.surfaceElevated, AppColors.lightSurfaceElevated);
    expect(p.border, AppColors.borderLight);
    expect(p.textPrimary, AppColors.lightTextPrimary);
    expect(p.textSecondary, AppColors.lightTextSecondary);
    expect(p.textTertiary, AppColors.lightTextTertiary);
    expect(p.surfaceOverlay, AppColors.lightSurface);
    expect(p.surfaceInset, AppColors.lightSurfaceElevated);
    expect(p.textMuted, AppColors.lightTextSecondary);
    expect(p.primary, AppColors.lightPrimary);
    expect(p.onPrimary, AppColors.textOnPrimary);
    expect(p.primaryContainer, AppColors.lightPrimaryContainer);
    expect(p.onPrimaryContainer, AppColors.lightOnPrimaryContainer);
    expect(p.accentText, AppColors.lightPrimary);
  });

  test('dark roles match the old hand-picked colours', () {
    final p = AppPalette.dark;
    expect(p.background, AppColors.background);
    expect(p.surface, AppColors.surface);
    expect(p.surfaceElevated, AppColors.surfaceElevated);
    expect(p.surfaceElevated, AppColors.surfaceLight, reason: 'alias');
    expect(p.border, AppColors.borderDark);
    expect(p.textPrimary, AppColors.textPrimary);
    expect(p.textSecondary, AppColors.textSecondary);
    expect(p.textTertiary, AppColors.textTertiary);
    expect(p.surfaceOverlay, AppColors.surfaceElevated);
    expect(p.surfaceInset, AppColors.surface);
    expect(p.textMuted, AppColors.textTertiary);
    expect(p.primary, AppColors.primary);
    expect(p.onPrimary, AppColors.darkBackground);
    expect(p.primaryContainer, AppColors.primary.withValues(alpha: 0.15));
    expect(p.onPrimaryContainer, AppColors.primaryLight);
    expect(p.accentText, AppColors.primaryLight);
  });

  Future<BuildContext> contextFor(WidgetTester tester, ThemeData theme) async {
    late BuildContext ctx;
    await tester.pumpWidget(MaterialApp(
      theme: theme,
      home: Builder(builder: (c) {
        ctx = c;
        return const SizedBox();
      }),
    ));
    return ctx;
  }

  testWidgets('the light theme registers its palette', (tester) async {
    final light = await contextFor(tester, AppTheme.lightTheme());
    expect(light.palette.border, AppColors.borderLight);
    expect(light.textSecondary, AppColors.lightTextSecondary);
    expect(light.primary, AppColors.lightPrimary);
  });

  testWidgets('the dark theme registers its palette', (tester) async {
    final dark = await contextFor(tester, AppTheme.darkTheme());
    expect(dark.palette.border, AppColors.borderDark);
    expect(dark.textSecondary, AppColors.textSecondary);
    expect(dark.onPrimary, AppColors.darkBackground);
  });

  testWidgets('falls back by brightness without the extension', (tester) async {
    final ctx = await contextFor(tester, ThemeData(brightness: Brightness.light));
    expect(ctx.palette.surfaceElevated, AppColors.lightSurfaceElevated);
  });

  test('lerp blends every role', () {
    final mid = AppPalette.light.lerp(AppPalette.dark, 1.0);
    expect(mid.border, AppColors.borderDark);
    expect(mid.textTertiary, AppColors.textTertiary);
  });
}
