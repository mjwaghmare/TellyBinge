import 'package:flutter/material.dart';

import 'app_palette.dart';

export 'app_palette.dart';

class AppColors {
  AppColors._();

  // 1. Primary Brand Accent Tokens
  static const Color primary = Color(0xFFF4F4F5); // Gallery Monochrome (Dark Mode)
  static const Color primaryDark = Color(0xFFD4D4D8); // Pressed Zinc accent
  static const Color primaryLight = Color(0xFFFFFFFF); // Crisp White highlight
  static const Color lightPrimary = Color(0xFF18181B); // Zinc Ink (Light Mode, WCAG AAA 17.7:1)
  static const Color lightPrimaryContainer = Color(0xFFE4E4E7); // Soft neutral container
  static const Color lightOnPrimaryContainer = Color(0xFF18181B); // Zinc Ink on neutral container

  // 2. 3-Tier Surface Hierarchy (Dark Mode)
  static const Color darkBackground = Color(0xFF0D0D0D); // Level 0: Canvas
  static const Color background = darkBackground;
  static const Color surface = Color(0xFF161616); // Level 1: Cards / Tiles
  static const Color surfaceElevated = Color(
    0xFF242424,
  ); // Level 2: Modals / Sheets
  static const Color surfaceLight = surfaceElevated; // Compatibility alias
  static const Color surfaceDarkAlt = surfaceElevated; // Compatibility alias

  // 3-Tier Surface Hierarchy (Light Mode — Zinc Neutral Family)
  static const Color lightBackground = Color(0xFFFAFAFA); // Level 0: Canvas (Zinc 50)
  static const Color lightSurface = Color(0xFFFFFFFF); // Level 1: Cards & Sheets
  static const Color lightSurfaceElevated = Color(
    0xFFF4F4F5,
  ); // Inset fills: Inputs / Placeholders (Zinc 100)

  // Ambient Card Shadow (Light Mode)
  static const List<BoxShadow> lightCardShadow = [
    BoxShadow(
      color: Color(0x0A000000), // 4% black
      blurRadius: 12,
      offset: Offset(0, 2),
    ),
  ];

  // 3. Status & Functional Tokens
  static const Color watched = primary; // Monochrome watch indicator
  static const Color airing = Color(0xFF2196F3); // Blue for airing shows
  static const Color ended = Color(
    0xFF8E8E93,
  ); // Neutral Grey for ended shows (WCAG AA 5.5:1 on dark surface)
  static const Color error = Color(0xFFE53935); // Red for error/destructive
  static const Color success = Color(0xFF4CAF50); // Green for positive states

  // Light Mode Status Tonal Containers
  static const Color lightSuccessContainer = Color(0xFFDCFCE7);
  static const Color lightOnSuccessContainer = Color(
    0xFF166534,
  ); // Deep green (WCAG AA 6.0:1 on container)
  static const Color lightAiringContainer = Color(0xFFDBEAFE);
  static const Color lightOnAiringContainer = Color(0xFF1D4ED8);
  static const Color lightErrorContainer = Color(0xFFFEE2E2);
  static const Color lightOnErrorContainer = Color(0xFFB91C1C);
  static const Color lightEndedContainer = Color(0xFFF4F4F5);
  static const Color lightOnEndedContainer = Color(0xFF52525B);

  // 4. Accent & Divider Tokens
  static const Color brandGreen = Color(0xFF6B8E23); // Green badge accent
  static const Color accentBlue = Color(0xFF1E88E5); // Blue action accent
  static const Color skyBlue = Color(0xFF64B5F6); // Sky blue accent
  static const Color borderLight = Color(0xFFE4E4E7); // Light divider / border (Zinc 200)
  static const Color borderDark = Color(0xFF2C2C2E); // Dark divider / border
  static const Color errorSoft = Color(0xFFFF6B6B); // Soft error/red

  // 4b. Achievement Tier Tokens
  static const Color bronze = Color(0xFFCD7F32);
  static const Color silver = Color(0xFFC0C0C0);
  static const Color gold = Color(0xFFFFD700);
  static const Color diamond = Color(0xFFB9F2FF);
  // Tier names and ticks: at least 4.5:1 on sheets and on their own tint.
  static const Color bronzeText = Color(0xFFE3A064); // Dark mode
  static const Color lightBronzeText = Color(0xFF874A12);
  static const Color lightSilverText = Color(0xFF565A60);
  static const Color lightGoldText = Color(0xFF6E5200);
  static const Color lightDiamondText = Color(0xFF00596B);

  // 4c. Partner & Service Tokens
  static const Color tmdbDarkBlue = Color(0xFF032541);
  static const Color tmdbLightBlue = Color(0xFF01B4E4);

  // 5. Text Tokens (Dark Mode)
  static const Color textPrimary = Color(
    0xFFF4F4F5,
  ); // 92% off-white (anti-halation, reduced eye fatigue)
  static const Color textSecondary = Color(
    0xFFA1A1AA,
  ); // Balanced zinc secondary
  static const Color textTertiary = Color(
    0xFF8E8E93,
  ); // Balanced zinc tertiary (WCAG AA 4.8:1 on elevated, 5.5:1 on surface)
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // Text Tokens (Light Mode — Zinc Neutral Family)
  static const Color lightTextPrimary = Color(0xFF18181B); // Zinc 900 (17.7:1 on white)
  static const Color lightTextSecondary = Color(0xFF52525B); // Zinc 600 (7.7:1 on white)
  static const Color lightTextTertiary = Color(
    0xFF686870,
  ); // Zinc 550 (5.5:1 on white, 5.0:1 on inset)

  // 6. Heatmap Activity Tokens
  static const Color heatmapEmptyLight = Color(0xFFEBEDF0);
  static const Color heatmapEmptyDark = Color(0xFF161B22);

  // Activity ramps use the same green family as the completion accent
  // (StatusColors.complete / completeFill), so "green = watched" holds
  // everywhere. Adjacent steps are at least ~1.5:1 apart in luminance.
  // In light mode the first step is darker than pastel, or one item watched
  // would look like an empty day.
  static const List<Color> heatmapGreenScaleLight = [
    Color(0xFF4ADE80), // Level 1
    Color(0xFF16A34A), // Level 2
    Color(0xFF166534), // Level 3 (= light `complete`)
    Color(0xFF052E16), // Level 4
  ];

  static const List<Color> heatmapGreenScaleDark = [
    Color(0xFF14532D), // Level 1
    Color(0xFF15803D), // Level 2 (= completeFill)
    Color(0xFF22C55E), // Level 3
    Color(0xFF86EFAC), // Level 4
  ];

  // Monochrome scale: Light mode (soft zinc to deep ink)
  static const List<Color> heatmapVioletScaleLight = [
    Color(0xFFE4E4E7), // Level 1: Soft zinc
    Color(0xFFA1A1AA), // Level 2: Medium zinc
    Color(0xFF52525B), // Level 3: Deep zinc
    Color(0xFF18181B), // Level 4: Zinc ink
  ];

  // Monochrome scale: Dark mode (muted charcoal to crisp bone)
  static const List<Color> heatmapVioletScaleDark = [
    Color(0xFF27272A), // Level 1: Muted charcoal
    Color(0xFF52525B), // Level 2: Slate zinc
    Color(0xFFA1A1AA), // Level 3: Bright zinc
    Color(0xFFF4F4F5), // Level 4: Crisp bone
  ];

  // Compatibility aliases
  static const List<Color> heatmapGreenScale = heatmapGreenScaleDark;
  static const List<Color> heatmapVioletScale = heatmapVioletScaleDark;
  static const List<Color> heatmapYellowScale = heatmapVioletScaleDark;

  // Dynamic Theme Helpers
  static bool isLight(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light;

  static Color primaryColor(BuildContext context) =>
      isLight(context) ? lightPrimary : primary;

  static Color onPrimaryColor(BuildContext context) =>
      isLight(context) ? textOnPrimary : darkBackground;

  static Color primaryContainerColor(BuildContext context) => isLight(context)
      ? lightPrimaryContainer
      : primary.withValues(alpha: 0.15);

  static Color chipBorder(BuildContext context) =>
      isLight(context) ? borderLight : borderDark;

  static Color heatmapEmpty(BuildContext context) =>
      isLight(context) ? heatmapEmptyLight : heatmapEmptyDark;

  static List<Color> heatmapGreen(BuildContext context) =>
      isLight(context) ? heatmapGreenScaleLight : heatmapGreenScaleDark;

  static List<Color> heatmapViolet(BuildContext context) =>
      isLight(context) ? heatmapVioletScaleLight : heatmapVioletScaleDark;

  static Color textPrimaryColor(BuildContext context) =>
      isLight(context) ? lightTextPrimary : textPrimary;

  static Color textSecondaryColor(BuildContext context) =>
      isLight(context) ? lightTextSecondary : textSecondary;

  static Color textTertiaryColor(BuildContext context) =>
      isLight(context) ? lightTextTertiary : textTertiary;
}

extension BuildContextColorX on BuildContext {
  bool get isLight => Theme.of(this).brightness == Brightness.light;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  Color adaptiveColor({required Color light, required Color dark}) =>
      isLight ? light : dark;

  // Shortcuts to the most used AppPalette roles.
  Color get primary => palette.primary;
  Color get onPrimary => palette.onPrimary;
  Color get primaryContainer => palette.primaryContainer;
  Color get onPrimaryContainer => palette.onPrimaryContainer;

  Color get textPrimary => palette.textPrimary;
  Color get textSecondary => palette.textSecondary;
  Color get textTertiary => palette.textTertiary;
}
