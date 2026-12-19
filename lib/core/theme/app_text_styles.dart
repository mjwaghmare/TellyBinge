import 'package:flutter/material.dart';
import 'app_colors.dart';

/// The type scale. Every UI font size is one of these seven steps, plus the
/// 38pt [AppTextStyles.display] headline on login.
class AppFontSize {
  AppFontSize._();

  /// Badges, units and captions under posters. Nothing smaller in the UI.
  static const double xxs = 11.0;
  static const double xs = 11.5;
  static const double sm = 13.0;
  static const double md = 14.5;
  static const double lg = 18.0;
  static const double xl = 21.0;
  static const double xxl = 28.0;
}

class AppTextStyles {
  AppTextStyles._();

  static const String fontFamily = 'PlusJakartaSans';

  static const TextStyle xxs = TextStyle(
    fontFamily: fontFamily,
    fontSize: AppFontSize.xxs,
    fontWeight: FontWeight.normal,
  );

  static const TextStyle xxsMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: AppFontSize.xxs,
    fontWeight: FontWeight.w500,
  );

  static const TextStyle xxsBold = TextStyle(
    fontFamily: fontFamily,
    fontSize: AppFontSize.xxs,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle xs = TextStyle(
    fontFamily: fontFamily,
    fontSize: AppFontSize.xs,
    fontWeight: FontWeight.normal,
  );

  static const TextStyle xsMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: AppFontSize.xs,
    fontWeight: FontWeight.w500,
  );

  static const TextStyle sm = TextStyle(
    fontFamily: fontFamily,
    fontSize: AppFontSize.sm,
    fontWeight: FontWeight.normal,
  );

  static const TextStyle smMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: AppFontSize.sm,
    fontWeight: FontWeight.w500,
  );

  static const TextStyle smBold = TextStyle(
    fontFamily: fontFamily,
    fontSize: AppFontSize.sm,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle md = TextStyle(
    fontFamily: fontFamily,
    fontSize: AppFontSize.md,
    fontWeight: FontWeight.normal,
  );

  static const TextStyle mdMedium = TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: AppFontSize.md,
  );

  static const TextStyle mdBold = TextStyle(
    fontFamily: fontFamily,
    fontSize: AppFontSize.md,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle lg = TextStyle(
    fontFamily: fontFamily,
    fontSize: AppFontSize.lg,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle xl = TextStyle(
    fontFamily: fontFamily,
    fontSize: AppFontSize.xl,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle xsBold = TextStyle(
    fontFamily: fontFamily,
    fontSize: AppFontSize.xs,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle xxl = TextStyle(
    fontFamily: fontFamily,
    fontSize: AppFontSize.xxl,
    fontWeight: FontWeight.bold,
  );

  /// Onboarding / login hero headline. Tighter leading and negative tracking
  /// than the scale below it, so a multi-line headline reads as one block.
  static const TextStyle display = TextStyle(
    fontFamily: fontFamily,
    fontSize: 38.0,
    fontWeight: FontWeight.w800,
    height: 1.05,
    letterSpacing: -0.5,
  );

  // ---------------------------------------------------------------------------
  // Display & Editorial Tokens (Unified Plus Jakarta Sans — weight & size hierarchy)
  // ---------------------------------------------------------------------------

  /// Hero title style for large cinematic headlines and rank numbers.
  static const TextStyle posterTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: AppFontSize.xxl,
    fontWeight: FontWeight.w800,
    height: 1.1,
    letterSpacing: -0.4,
  );

  /// Section headers for movie, show, and explore sections.
  static const TextStyle posterHeader = TextStyle(
    fontFamily: fontFamily,
    fontSize: AppFontSize.lg,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
  );

  /// Display numbers for countdown timers, watch hours, and profile metrics.
  static const TextStyle posterStat = TextStyle(
    fontFamily: fontFamily,
    fontSize: AppFontSize.lg,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
  );

  /// Movie/Show taglines and critic quotes.
  static const TextStyle editorialTagline = TextStyle(
    fontFamily: fontFamily,
    fontSize: AppFontSize.sm,
    fontWeight: FontWeight.w500,
    fontStyle: FontStyle.italic,
    height: 1.4,
  );

  /// Editorial quotes or spotlight titles.
  static const TextStyle editorialQuote = TextStyle(
    fontFamily: fontFamily,
    fontSize: AppFontSize.md,
    fontWeight: FontWeight.w500,
    fontStyle: FontStyle.italic,
    height: 1.4,
  );

  /// Elegant display titles for featured headers.
  static const TextStyle editorialTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: AppFontSize.xl,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.3,
  );
}

extension TextStyleContextX on TextStyle {
  TextStyle adaptive(BuildContext context) =>
      copyWith(color: context.textPrimary);
}

extension TextStyleColorX on TextStyle {
  TextStyle withColor(Color color) => copyWith(color: color);
  TextStyle withTabularFigures() => copyWith(
    fontFeatures: [...?fontFeatures, const FontFeature.tabularFigures()],
  );
}
