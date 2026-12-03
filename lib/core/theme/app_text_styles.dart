import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTextStyles {
  AppTextStyles._();

  static const String fontFamily = 'PlusJakartaSans';

  static const TextStyle xs = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12.0,
    fontWeight: FontWeight.normal,
  );

  static const TextStyle xsMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12.0,
    fontWeight: FontWeight.w500,
  );

  static const TextStyle sm = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14.0,
    fontWeight: FontWeight.normal,
  );

  static const TextStyle smMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14.0,
    fontWeight: FontWeight.w500,
  );

  static const TextStyle smBold = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14.0,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle md = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16.0,
    fontWeight: FontWeight.normal,
  );

  static const TextStyle mdMedium = TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 16.0,
  );

  static const TextStyle mdBold = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16.0,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle lg = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20.0,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle xl = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24.0,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle xsBold = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12.0,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle xxl = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32.0,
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
    fontSize: 28.0,
    fontWeight: FontWeight.w800,
    height: 1.1,
    letterSpacing: -0.4,
  );

  /// Section headers for movie, show, and explore sections.
  static const TextStyle posterHeader = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18.0,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
  );

  /// Display numbers for countdown timers, watch hours, and profile metrics.
  static const TextStyle posterStat = TextStyle(
    fontFamily: fontFamily,
    fontSize: 22.0,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
  );

  /// Movie/Show taglines and critic quotes.
  static const TextStyle editorialTagline = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14.0,
    fontWeight: FontWeight.w500,
    fontStyle: FontStyle.italic,
    height: 1.4,
  );

  /// Editorial quotes or spotlight titles.
  static const TextStyle editorialQuote = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16.0,
    fontWeight: FontWeight.w500,
    fontStyle: FontStyle.italic,
    height: 1.4,
  );

  /// Elegant display titles for featured headers.
  static const TextStyle editorialTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24.0,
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
