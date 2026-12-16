import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/cubit/theme_cubit.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/selection_mark.dart';
import '../../../../core/theme/app_radius.dart';

/// User-facing name of each theme mode, shared with the Settings row.
String themeModeLabel(ThemeMode mode) => switch (mode) {
  ThemeMode.light => 'Lights on',
  ThemeMode.dark => 'Lights off',
  ThemeMode.system => 'Match phone',
};

/// Modal bottom sheet for choosing the app theme: a short list of
/// cinema-style options (Lights on, Lights off, Match phone).
class ThemeSelectionBottomSheet extends StatelessWidget {
  const ThemeSelectionBottomSheet({super.key});

  /// Displays the theme selection bottom sheet.
  static Future<void> show(BuildContext context) {
    AppHaptics.selectionClick();

    return showModalBottomSheet<void>(
      context: context,
      shape: AppBottomSheet.shape,
      isScrollControlled: true,
      builder: (_) => BlocProvider.value(
        value: context.read<ThemeCubit>(),
        child: const ThemeSelectionBottomSheet(),
      ),
    );
  }

  static const _options = [
    (ThemeMode.light, Icons.lightbulb_outline_rounded),
    (ThemeMode.dark, Icons.movie_outlined),
    (ThemeMode.system, Icons.smartphone_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeState>(
      builder: (context, themeState) {
        final currentMode = themeState.themeMode;
        final isDark = switch (currentMode) {
          ThemeMode.dark => true,
          ThemeMode.light => false,
          ThemeMode.system =>
            MediaQuery.platformBrightnessOf(context) == Brightness.dark,
        };
        final divider = isDark ? AppColors.borderDark : AppColors.borderLight;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          decoration: BoxDecoration(
            color: isDark
                ? AppColors.surfaceElevated
                : AppColors.lightSurfaceElevated,
            borderRadius: AppBottomSheet.borderRadius,
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Drag handle
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: divider,
                          borderRadius: BorderRadius.circular(AppRadius.full),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Semantics(
                      header: true,
                      child: Text(
                        'Theme',
                        style: AppTextStyles.lg.copyWith(
                          fontWeight: FontWeight.bold,
                          color: isDark
                              ? AppColors.textPrimary
                              : AppColors.lightTextPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    for (final (i, (mode, icon)) in _options.indexed) ...[
                      if (i > 0)
                        Divider(
                          height: 1,
                          thickness: 1,
                          indent: 40,
                          color: divider,
                        ),
                      _ThemeOptionTile(
                        icon: icon,
                        label: themeModeLabel(mode),
                        isSelected: currentMode == mode,
                        isDark: isDark,
                        onTap: () => _handleSelect(context, mode),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _handleSelect(BuildContext context, ThemeMode mode) {
    AppHaptics.selectionClick();
    context.read<ThemeCubit>().setThemeMode(mode);
  }
}

/// One row of the theme list: icon, label and a check when selected.
class _ThemeOptionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final bool isDark;
  final VoidCallback onTap;

  const _ThemeOptionTile({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final primaryText = isDark
        ? AppColors.textPrimary
        : AppColors.lightTextPrimary;
    final mutedIcon = isDark
        ? AppColors.textSecondary
        : AppColors.lightTextSecondary;

    return Semantics(
      button: true,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Row(
              children: [
                SizedBox(
                  width: 28,
                  child: Icon(
                    icon,
                    size: 22,
                    color: isSelected ? primaryText : mutedIcon,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.sm,
                    ),
                    child: Text(
                      label,
                      style:
                          (isSelected
                                  ? AppTextStyles.mdBold
                                  : AppTextStyles.mdMedium)
                              .copyWith(color: primaryText),
                    ),
                  ),
                ),
                SelectionMark(
                  selected: isSelected,
                  color: primaryText,
                  onColor: isDark
                      ? AppColors.darkBackground
                      : AppColors.lightSurfaceElevated,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
