import 'package:flutter/material.dart';

import 'app_colors.dart';

/// The app's neutral colour roles, one value per theme.
///
/// Read a role (`context.palette.border`, or the shortcuts such as
/// `context.textPrimary`) instead of choosing between a light and a dark
/// [AppColors] constant by hand. Status hues live in `StatusColors`.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.accentText,
  });

  /// Level 0: the page canvas.
  final Color background;

  /// Level 1: cards and tiles.
  final Color surface;

  /// Level 2: sheets, chips and anything raised above a card.
  final Color surfaceElevated;

  /// Dividers and outlines.
  final Color border;

  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;

  /// The brand accent (ink in light mode, near-white in dark mode).
  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;

  /// Emphasised text and icons: links, hints, selected labels.
  final Color accentText;

  static final AppPalette light = AppPalette(
    background: AppColors.lightBackground,
    surface: AppColors.lightSurface,
    surfaceElevated: AppColors.lightSurfaceElevated,
    border: AppColors.borderLight,
    textPrimary: AppColors.lightTextPrimary,
    textSecondary: AppColors.lightTextSecondary,
    textTertiary: AppColors.lightTextTertiary,
    primary: AppColors.lightPrimary,
    onPrimary: AppColors.textOnPrimary,
    primaryContainer: AppColors.lightPrimaryContainer,
    onPrimaryContainer: AppColors.lightOnPrimaryContainer,
    accentText: AppColors.lightPrimary,
  );

  static final AppPalette dark = AppPalette(
    background: AppColors.background,
    surface: AppColors.surface,
    surfaceElevated: AppColors.surfaceElevated,
    border: AppColors.borderDark,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    textTertiary: AppColors.textTertiary,
    primary: AppColors.primary,
    onPrimary: AppColors.darkBackground,
    primaryContainer: AppColors.primary.withValues(alpha: 0.15),
    onPrimaryContainer: AppColors.primaryLight,
    accentText: AppColors.primaryLight,
  );

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? primary,
    Color? onPrimary,
    Color? primaryContainer,
    Color? onPrimaryContainer,
    Color? accentText,
  }) {
    return AppPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primaryContainer: primaryContainer ?? this.primaryContainer,
      onPrimaryContainer: onPrimaryContainer ?? this.onPrimaryContainer,
      accentText: accentText ?? this.accentText,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      background: l(background, other.background),
      surface: l(surface, other.surface),
      surfaceElevated: l(surfaceElevated, other.surfaceElevated),
      border: l(border, other.border),
      textPrimary: l(textPrimary, other.textPrimary),
      textSecondary: l(textSecondary, other.textSecondary),
      textTertiary: l(textTertiary, other.textTertiary),
      primary: l(primary, other.primary),
      onPrimary: l(onPrimary, other.onPrimary),
      primaryContainer: l(primaryContainer, other.primaryContainer),
      onPrimaryContainer: l(onPrimaryContainer, other.onPrimaryContainer),
      accentText: l(accentText, other.accentText),
    );
  }
}

extension AppPaletteX on BuildContext {
  /// Colour roles for the active theme (falls back by brightness if the
  /// extension is missing, e.g. in an isolated widget test).
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ??
      (Theme.of(this).brightness == Brightness.light
          ? AppPalette.light
          : AppPalette.dark);
}
