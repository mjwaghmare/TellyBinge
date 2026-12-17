import 'package:flutter/material.dart';

import '../../../../core/services/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_action_sheet.dart';
import '../../data/explore_sources.dart';
import '../../../../core/widgets/selection_mark.dart';
import '../../../../core/theme/app_radius.dart';

/// Plain "All ▾" text button and bottom sheet for language selection. A picked
/// language shows as its letter ("हि"), so a long name never takes more room.
///
/// Used across Explore and Surprise Me sections.
class ExploreLanguageFilterButton extends StatelessWidget {
  const ExploreLanguageFilterButton({
    super.key,
    required this.selectedLanguage,
    required this.onLanguageChanged,
    this.sheetTitle = 'Filter by Language',
    this.sheetSubtitle,
    this.languages = kExploreLanguages,
  });

  /// The active BCP-47 language code (e.g. 'hi', 'en', 'mr'), or `null` for all.
  final String? selectedLanguage;

  /// Callback when a language is selected (or `null` when 'All' is picked).
  final ValueChanged<String?> onLanguageChanged;

  /// Title displayed in the language bottom sheet.
  final String sheetTitle;

  /// Optional contextual subtitle displayed in the language bottom sheet.
  final String? sheetSubtitle;

  /// List of languages offered. Defaults to [kExploreLanguages].
  final List<ExploreLanguageOption> languages;

  /// Programmatically opens the language selection action sheet.
  static void showLanguageBottomSheet({
    required BuildContext context,
    required String? currentLanguage,
    required ValueChanged<String?> onLanguageSelected,
    String title = 'Filter by Language',
    String? subtitle,
    List<ExploreLanguageOption> languages = kExploreLanguages,
  }) {
    AppHaptics.lightImpact();
    final activeCode = currentLanguage ?? 'all';

    AppActionSheetAction buildOption(
      String label,
      String? subtitleText,
      String value, {
      String? glyph,
    }) {
      final isSelected = value == activeCode;
      return AppActionSheetAction(
        label: label,
        subtitle: subtitleText,
        iconWidget: glyph != null
            ? ExcludeSemantics(
                child: Text(
                  glyph,
                  style: AppTextStyles.mdBold.copyWith(
                    color: context.palette.accentText,
                  ),
                ),
              )
            : null,
        icon: glyph == null ? Icons.public_rounded : null,
        trailing: SelectionMark(
          selected: isSelected,
          showUnselected: false,
        ),
        onTap: () {
          if (isSelected) return;
          AppHaptics.lightImpact();
          onLanguageSelected(value == 'all' ? null : value);
        },
      );
    }

    AppActionSheet.show(
      context,
      title: title,
      subtitle: subtitle,
      actions: [
        buildOption('All', 'Every available language', 'all'),
        for (final l in languages)
          buildOption(
            l.label,
            l.nativeName == l.label ? null : l.nativeName,
            l.code,
            glyph: l.glyph,
          ),
      ],
    );
  }

  void _showSheet(BuildContext context) {
    showLanguageBottomSheet(
      context: context,
      currentLanguage: selectedLanguage,
      onLanguageSelected: onLanguageChanged,
      title: sheetTitle,
      subtitle: sheetSubtitle,
      languages: languages,
    );
  }

  @override
  Widget build(BuildContext context) {
    final selected = selectedLanguage != null
        ? languages.cast<ExploreLanguageOption?>().firstWhere(
            (l) => l?.code == selectedLanguage,
            orElse: () => null,
          )
        : null;
    final isFiltered = selected != null;
    final color = isFiltered ? context.textPrimary : context.textSecondary;

    return Semantics(
      button: true,
      excludeSemantics: true,
      onTap: () => _showSheet(context),
      label: isFiltered
          ? 'Language filter, currently ${selected.label}'
          : 'Language filter, currently all languages',
      child: Tooltip(
        message: 'Filter by Language',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _showSheet(context),
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              child: Padding(
                padding: const EdgeInsets.only(
                  left: AppSpacing.xs,
                  right: AppSpacing.xxs,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      selected?.glyph ?? 'All',
                      style: (isFiltered
                              ? AppTextStyles.mdBold
                              : AppTextStyles.xsBold)
                          .copyWith(color: color),
                    ),
                    Icon(Icons.arrow_drop_down_rounded, size: 20, color: color),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
