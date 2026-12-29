import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/app_nav_buttons.dart';
import 'app_colors.dart';
import 'app_motion.dart';
import 'app_text_styles.dart';
import 'status_colors.dart';
import 'app_radius.dart';

class AppTheme {
  AppTheme._();

  /// Back and close buttons that Flutter adds by itself (an AppBar with no
  /// `leading`) use the same icons as AppBackButton and AppCloseButton.
  static final ActionIconThemeData _actionIcons = ActionIconThemeData(
    backButtonIconBuilder: (_) =>
        const Icon(AppBackButton.icon, size: AppBackButton.iconSize),
    closeButtonIconBuilder: (_) =>
        const Icon(AppCloseButton.icon, size: AppCloseButton.iconSize),
  );

  static ColorScheme _colorSchemeFromPalette(
    Brightness brightness,
    AppPalette palette,
  ) {
    final isLight = brightness == Brightness.light;
    return ColorScheme(
      brightness: brightness,
      primary: palette.primary,
      onPrimary: palette.onPrimary,
      primaryContainer: palette.primaryContainer,
      onPrimaryContainer: palette.onPrimaryContainer,
      secondary: AppColors.primaryDark,
      onSecondary: AppColors.textOnPrimary,
      secondaryContainer: palette.surfaceElevated,
      onSecondaryContainer: palette.textPrimary,
      error: AppColors.error,
      onError: AppColors.textOnPrimary,
      errorContainer: isLight
          ? AppColors.lightErrorContainer
          : AppColors.error.withValues(alpha: 0.2),
      onErrorContainer: isLight
          ? AppColors.lightOnErrorContainer
          : AppColors.errorSoft,
      surface: palette.surface,
      onSurface: palette.textPrimary,
      onSurfaceVariant: palette.textSecondary,
      surfaceContainerLowest: palette.background,
      surfaceContainerLow: palette.surface,
      surfaceContainer: palette.surface,
      surfaceContainerHigh: palette.surfaceElevated,
      surfaceContainerHighest: palette.surfaceOverlay,
      outline: palette.border,
      outlineVariant: palette.border,
    );
  }

  static ThemeData darkTheme() {
    const scaffoldBg = AppColors.darkBackground;
    const cardBg = AppColors.surface;
    const dividerBg = AppColors.borderDark;
    const appBarBg = AppColors.darkBackground;
    const bottomNavBg = AppColors.darkBackground;

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: AppTextStyles.fontFamily,
      primaryColor: AppColors.primary,
      extensions: [StatusColors.dark, AppPalette.dark],
      scaffoldBackgroundColor: scaffoldBg,
      cardColor: cardBg,
      dividerColor: dividerBg,
      textTheme: ThemeData.dark().textTheme.apply(
        fontFamily: AppTextStyles.fontFamily,
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      ),
      colorScheme: _colorSchemeFromPalette(Brightness.dark, AppPalette.dark),
      appBarTheme: const AppBarTheme(
        backgroundColor: appBarBg,
        elevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
          systemNavigationBarColor: AppColors.darkBackground,
          systemNavigationBarIconBrightness: Brightness.light,
        ),
        iconTheme: IconThemeData(color: AppColors.textPrimary),
        titleTextStyle: TextStyle(
          fontSize: AppFontSize.lg,
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surfaceElevated,
        modalBackgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.md)),
        ),
      ),
      tabBarTheme: const TabBarThemeData(
        indicator: UnderlineTabIndicator(
          borderSide: BorderSide(color: AppColors.primary, width: 4.0),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: Colors.white,
        unselectedLabelColor: AppColors.textTertiary,
        labelStyle: TextStyle(
          fontSize: AppFontSize.sm,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.0,
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: bottomNavBg,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textTertiary,
        selectedLabelStyle: TextStyle(
          fontSize: AppFontSize.xs,
          fontWeight: FontWeight.w500,
        ),
        unselectedLabelStyle: TextStyle(fontSize: AppFontSize.xs),
        type: BottomNavigationBarType.fixed,
        elevation: 0.0,
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: 0.0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: const BorderSide(color: AppColors.borderDark, width: 1.0),
        ),
      ),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      actionIconTheme: _actionIcons,
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(48.0, 48.0),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48.0, 48.0),
          tapTargetSize: MaterialTapTargetSize.padded,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(48.0, 48.0),
          tapTargetSize: MaterialTapTargetSize.padded,
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.darkBackground,
          // Names the font too: a bare TextStyle here falls back to the
          // phone's own font.
          textStyle: AppTextStyles.smBold,
          padding: const EdgeInsets.symmetric(vertical: 14.0, horizontal: 24.0),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48.0, 48.0),
          tapTargetSize: MaterialTapTargetSize.padded,
          foregroundColor: AppColors.primary,
          textStyle: AppTextStyles.sm.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardBg,
        hintStyle: const TextStyle(color: AppColors.textTertiary),
        contentPadding: const EdgeInsets.symmetric(
          vertical: 16.0,
          horizontal: 16.0,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.borderDark, width: 1.0),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.borderDark, width: 1.0),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: ReducedMotionPageTransitionsBuilder(
            defaultBuilder: ZoomPageTransitionsBuilder(),
          ),
          TargetPlatform.iOS: ReducedMotionPageTransitionsBuilder(),
          TargetPlatform.macOS: ReducedMotionPageTransitionsBuilder(),
        },
      ),
    );
  }

  static ThemeData lightTheme() {
    const scaffoldBg = AppColors.lightBackground;
    const cardBg = AppColors.lightSurface;
    const dividerBg = AppColors.borderLight;
    const appBarBg = AppColors.lightSurface;
    const bottomNavBg = AppColors.lightSurface;

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: AppTextStyles.fontFamily,
      primaryColor: AppColors.lightPrimary,
      extensions: [StatusColors.light, AppPalette.light],
      scaffoldBackgroundColor: scaffoldBg,
      cardColor: cardBg,
      dividerColor: dividerBg,
      textTheme: ThemeData.light().textTheme.apply(
        fontFamily: AppTextStyles.fontFamily,
        bodyColor: AppColors.lightTextPrimary,
        displayColor: AppColors.lightTextPrimary,
      ),
      colorScheme: _colorSchemeFromPalette(Brightness.light, AppPalette.light),
      appBarTheme: const AppBarTheme(
        backgroundColor: appBarBg,
        elevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
          systemNavigationBarColor: AppColors.lightBackground,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        iconTheme: IconThemeData(color: AppColors.lightTextPrimary),
        titleTextStyle: TextStyle(
          fontSize: AppFontSize.lg,
          fontWeight: FontWeight.bold,
          color: AppColors.lightTextPrimary,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.lightSurfaceElevated,
        modalBackgroundColor: AppColors.lightSurfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.md)),
        ),
      ),
      tabBarTheme: const TabBarThemeData(
        indicator: UnderlineTabIndicator(
          borderSide: BorderSide(color: AppColors.lightPrimary, width: 3.0),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: AppColors.lightPrimary,
        unselectedLabelColor: AppColors.lightTextSecondary,
        labelStyle: TextStyle(
          fontSize: AppFontSize.sm,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: bottomNavBg,
        selectedItemColor: AppColors.lightPrimary,
        unselectedItemColor: AppColors.lightTextTertiary,
        selectedLabelStyle: TextStyle(
          fontSize: AppFontSize.xs,
          fontWeight: FontWeight.w500,
        ),
        unselectedLabelStyle: TextStyle(fontSize: AppFontSize.xs),
        type: BottomNavigationBarType.fixed,
        elevation: 0.0,
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: 0.0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: const BorderSide(color: AppColors.borderLight, width: 1.0),
        ),
      ),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      actionIconTheme: _actionIcons,
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(48.0, 48.0),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48.0, 48.0),
          tapTargetSize: MaterialTapTargetSize.padded,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(48.0, 48.0),
          tapTargetSize: MaterialTapTargetSize.padded,
          backgroundColor: AppColors.lightPrimary,
          foregroundColor: AppColors.textOnPrimary,
          // Names the font too: a bare TextStyle here falls back to the
          // phone's own font.
          textStyle: AppTextStyles.smBold,
          padding: const EdgeInsets.symmetric(vertical: 14.0, horizontal: 24.0),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48.0, 48.0),
          tapTargetSize: MaterialTapTargetSize.padded,
          foregroundColor: AppColors.lightPrimary,
          textStyle: AppTextStyles.sm.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.lightSurfaceElevated,
        hintStyle: const TextStyle(color: AppColors.lightTextTertiary),
        contentPadding: const EdgeInsets.symmetric(
          vertical: 16.0,
          horizontal: 16.0,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(
            color: AppColors.lightPrimary,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: ReducedMotionPageTransitionsBuilder(
            defaultBuilder: ZoomPageTransitionsBuilder(),
          ),
          TargetPlatform.iOS: ReducedMotionPageTransitionsBuilder(),
          TargetPlatform.macOS: ReducedMotionPageTransitionsBuilder(),
        },
      ),
    );
  }
}
