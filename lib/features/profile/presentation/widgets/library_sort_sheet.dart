import 'package:flutter/material.dart';

import '../../../../core/services/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/selection_mark.dart';

/// Sort order and status filter for a Library grid, opened from the header's
/// filter button.
class LibrarySortSheet extends StatefulWidget {
  const LibrarySortSheet({
    super.key,
    required this.selectedSort,
    required this.selectedProgress,
    required this.defaultProgress,
    required this.progressOptions,
  });

  static const String defaultSort = 'Last added';

  /// The Library page compares these case-insensitively.
  static const List<String> options = ['Last added', 'Alphabetical', 'Last watched'];

  static const Map<String, String> _sortLabels = {
    'Last added': 'Last added',
    'Alphabetical': 'A to Z',
    'Last watched': 'Last watched',
  };

  final String selectedSort;
  final String selectedProgress;
  final String defaultProgress;
  final List<String> progressOptions;

  /// Returns the chosen sort & progress, or null when dismissed.
  static Future<({String sort, String progress})?> show(
    BuildContext context, {
    required String selectedSort,
    required String selectedProgress,
    required String defaultProgress,
    required List<String> progressOptions,
  }) {
    return showModalBottomSheet<({String sort, String progress})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => LibrarySortSheet(
        selectedSort: selectedSort,
        selectedProgress: selectedProgress,
        defaultProgress: defaultProgress,
        progressOptions: progressOptions,
      ),
    );
  }

  @override
  State<LibrarySortSheet> createState() => _LibrarySortSheetState();
}

class _LibrarySortSheetState extends State<LibrarySortSheet> {
  late String _sort;
  late String _progress;

  @override
  void initState() {
    super.initState();
    _sort = _normalizeSort(widget.selectedSort);
    _progress = widget.selectedProgress;
  }

  String _normalizeSort(String value) {
    final lower = value.trim().toLowerCase();
    for (final option in LibrarySortSheet.options) {
      if (option.toLowerCase() == lower) return option;
    }
    return LibrarySortSheet.defaultSort;
  }

  void _reset() {
    AppHaptics.selectionClick();
    setState(() {
      _sort = LibrarySortSheet.defaultSort;
      _progress = widget.defaultProgress;
    });
  }

  void _apply() {
    AppHaptics.selectionClick();
    Navigator.pop(context, (sort: _sort, progress: _progress));
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = context.palette.border;

    return Material(
      color: AppBottomSheet.backgroundColor(context),
      borderRadius: AppBottomSheet.borderRadius,
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.85,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: AppSheetHandle()),
                AppSpacing.gapH16,
                Semantics(
                  header: true,
                  child: Text(
                    'Sort and filter',
                    style: AppTextStyles.xl.copyWith(
                      color: context.textPrimary,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
                AppSpacing.gapH16,

                // Sort by chips
                Text(
                  'Sort by',
                  style: AppTextStyles.smBold.copyWith(color: context.textPrimary),
                ),
                AppSpacing.gapH12,
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final option in LibrarySortSheet.options) _buildSortChip(context, option),
                  ],
                ),
                AppSpacing.gapH20,

                // Progress radio list
                Text(
                  'Progress',
                  style: AppTextStyles.smBold.copyWith(color: context.textPrimary),
                ),
                AppSpacing.gapH8,
                for (int i = 0; i < widget.progressOptions.length; i++) ...[
                  _buildProgressRow(context, widget.progressOptions[i]),
                  Divider(color: borderColor, height: 1),
                ],
                AppSpacing.gapH20,

                // Reset & Apply buttons
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 48,
                        child: OutlinedButton(
                          onPressed: _reset,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: context.textPrimary,
                            side: BorderSide(color: borderColor),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                          ),
                          child: Text('Reset', style: AppTextStyles.smBold),
                        ),
                      ),
                    ),
                    AppSpacing.gapW12,
                    Expanded(
                      flex: 3,
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _apply,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: context.primary,
                            foregroundColor: context.onPrimary,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                          ),
                          child: Text('Apply', style: AppTextStyles.smBold),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSortChip(BuildContext context, String option) {
    final isSelected = option == _sort;
    final label = LibrarySortSheet._sortLabels[option] ?? option;
    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: isSelected ? context.textPrimary : context.palette.surface,
        shape: StadiumBorder(
          side: BorderSide(
            color: isSelected ? context.textPrimary : context.palette.border,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () {
            AppHaptics.selectionClick();
            setState(() => _sort = option);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: Text(
              label,
              style: (isSelected ? AppTextStyles.xsBold : AppTextStyles.xsMedium).copyWith(
                color: isSelected ? context.palette.background : context.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProgressRow(BuildContext context, String option) {
    final isSelected = option == _progress;
    return MergeSemantics(
      child: Semantics(
        checked: isSelected,
        inMutuallyExclusiveGroup: true,
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          visualDensity: const VisualDensity(vertical: -1),
          title: Text(
            option,
            style: AppTextStyles.md.copyWith(color: context.textPrimary),
          ),
          trailing: SelectionMark(selected: isSelected),
          onTap: () {
            AppHaptics.selectionClick();
            setState(() => _progress = option);
          },
        ),
      ),
    );
  }
}
