import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTextStyles {
  AppTextStyles._();

  static String? get fontFamily => GoogleFonts.plusJakartaSans().fontFamily;

  static TextStyle get xs => GoogleFonts.plusJakartaSans(
    fontSize: 12.0,
    fontWeight: FontWeight.normal,
  );

  static TextStyle get xsMedium =>
      GoogleFonts.plusJakartaSans(fontSize: 12.0, fontWeight: FontWeight.w500);

  static TextStyle get sm => GoogleFonts.plusJakartaSans(
    fontSize: 14.0,
    fontWeight: FontWeight.normal,
  );

  static TextStyle get smMedium =>
      GoogleFonts.plusJakartaSans(fontSize: 14.0, fontWeight: FontWeight.w500);

  static TextStyle get smBold =>
      GoogleFonts.plusJakartaSans(fontSize: 14.0, fontWeight: FontWeight.bold);

  static TextStyle get md => GoogleFonts.plusJakartaSans(
    fontSize: 16.0,
    fontWeight: FontWeight.normal,
  );

  static TextStyle get mdMedium =>
      GoogleFonts.plusJakartaSans(fontSize: 16.0, fontWeight: FontWeight.w500);

  static TextStyle get mdBold =>
      GoogleFonts.plusJakartaSans(fontSize: 16.0, fontWeight: FontWeight.bold);

  static TextStyle get lg =>
      GoogleFonts.plusJakartaSans(fontSize: 20.0, fontWeight: FontWeight.w600);

  static TextStyle get xl =>
      GoogleFonts.plusJakartaSans(fontSize: 24.0, fontWeight: FontWeight.bold);

  static TextStyle get xsBold =>
      GoogleFonts.plusJakartaSans(fontSize: 12.0, fontWeight: FontWeight.bold);

  static TextStyle get xxl =>
      GoogleFonts.plusJakartaSans(fontSize: 32.0, fontWeight: FontWeight.bold);

  /// Onboarding / login hero headline. Tighter leading and negative tracking
  /// than the scale below it, so a multi-line headline reads as one block.
  static TextStyle get display => GoogleFonts.plusJakartaSans(
    fontSize: 38.0,
    fontWeight: FontWeight.w800,
    height: 1.05,
    letterSpacing: -0.5,
  );

  // ---------------------------------------------------------------------------
  // Display & Editorial Tokens (Unified Plus Jakarta Sans — weight & size hierarchy)
  // ---------------------------------------------------------------------------

  /// Hero title style for large cinematic headlines and rank numbers.
  static TextStyle get posterTitle => GoogleFonts.plusJakartaSans(
    fontSize: 28.0,
    fontWeight: FontWeight.w800,
    height: 1.1,
    letterSpacing: -0.4,
  );

  /// Section headers for movie, show, and explore sections.
  static TextStyle get posterHeader => GoogleFonts.plusJakartaSans(
    fontSize: 18.0,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
  );

  /// Display numbers for countdown timers, watch hours, and profile metrics.
  static TextStyle get posterStat => GoogleFonts.plusJakartaSans(
    fontSize: 22.0,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
  );

  /// Movie/Show taglines and critic quotes.
  static TextStyle get editorialTagline => GoogleFonts.plusJakartaSans(
    fontSize: 14.0,
    fontWeight: FontWeight.w500,
    fontStyle: FontStyle.italic,
    height: 1.4,
  );

  /// Editorial quotes or spotlight titles.
  static TextStyle get editorialQuote => GoogleFonts.plusJakartaSans(
    fontSize: 16.0,
    fontWeight: FontWeight.w500,
    fontStyle: FontStyle.italic,
    height: 1.4,
  );

  /// Elegant display titles for featured headers.
  static TextStyle get editorialTitle => GoogleFonts.plusJakartaSans(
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
