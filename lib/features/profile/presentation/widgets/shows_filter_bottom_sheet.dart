import 'package:flutter/material.dart';
import '../../../../core/services/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';

class ShowsFilterBottomSheet extends StatefulWidget {
  final String initialSort;
  final String initialProgress;

  const ShowsFilterBottomSheet({
    super.key,
    required this.initialSort,
    required this.initialProgress,
  });

  @override
  State<ShowsFilterBottomSheet> createState() => _ShowsFilterBottomSheetState();
}

class _ShowsFilterBottomSheetState extends State<ShowsFilterBottomSheet> {
  late String _selectedSort;
  late String _selectedProgress;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialSort.trim().toLowerCase();
    _selectedSort = _sortOptions.firstWhere(
      (opt) => opt.toLowerCase() == initial,
      orElse: () => _sortOptions.first,
    );
    _selectedProgress = widget.initialProgress;
  }

  static const List<String> _sortOptions = [
    'Last added',
    'Alphabetical',
    'Last watched',
  ];

  final List<String> _progressOptions = [
    'All',
    'Watching',
    "Haven't started",
    'Up to date',
    'Finished',
    'Stopped',
    'Favorites',
  ];

  Widget _buildSortChip(String label) {
    final isSelected = _selectedSort.toLowerCase() == label.toLowerCase();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Expanded(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: label,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppSpacing.xl),
          child: InkWell(
            onTap: () {
              AppHaptics.selectionClick();
              setState(() {
                _selectedSort = label;
              });
            },
            borderRadius: BorderRadius.circular(AppSpacing.xl),
            focusColor: context.primary.withValues(alpha: 0.25),
            hoverColor: context.primary.withValues(alpha: 0.1),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(
                vertical: AppSpacing.sm,
                horizontal: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: isSelected
                    ? context.primary
                    : (isDark
                        ? AppColors.surfaceElevated
                        : AppColors.lightSurfaceElevated),
                borderRadius: BorderRadius.circular(AppSpacing.xl),
                border: Border.all(
                  color: isSelected
                      ? context.primary
                      : context.adaptiveColor(
                          light: AppColors.borderLight,
                          dark: AppColors.borderDark,
                        ),
                  width: 1.0,
                ),
              ),
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.xsBold.copyWith(
                  color: isSelected
                      ? context.onPrimary
                      : context.adaptiveColor(
                          light: AppColors.lightTextPrimary,
                          dark: AppColors.textPrimary,
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      heightFactor: 0.66,
      child: Material(
        color: AppBottomSheet.backgroundColor(context),
        borderRadius: AppBottomSheet.borderRadius,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppSpacing.sm),
            const AppSheetHandle(),
            const SizedBox(height: AppSpacing.md),

            // Sort Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Text(
                'Sort by',
                style: AppTextStyles.mdBold.copyWith(
                  color: Theme.of(context).textTheme.bodyLarge?.color,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Row(
                children: [
                  for (int i = 0; i < _sortOptions.length; i++) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.xs),
                    _buildSortChip(_sortOptions[i]),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Divider(
              color: Theme.of(context).dividerColor,
              height: 1,
            ),
            const SizedBox(height: AppSpacing.sm),

            // Progress Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Text(
                'Progress',
                style: AppTextStyles.mdBold.copyWith(
                  color: Theme.of(context).textTheme.bodyLarge?.color,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            // Progress List
            Flexible(
              child: ListView.separated(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                itemCount: _progressOptions.length,
                separatorBuilder: (context, index) => Divider(
                  color: Theme.of(context).dividerColor,
                  height: 1,
                  indent: AppSpacing.md,
                  endIndent: AppSpacing.md,
                ),
                itemBuilder: (context, index) {
                  final option = _progressOptions[index];
                  final isSelected = _selectedProgress == option;

                  return ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 0,
                    ),
                    title: Text(
                      option,
                      style: AppTextStyles.sm.copyWith(
                        color: Theme.of(context).textTheme.bodyLarge?.color,
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    trailing: isSelected
                        ? Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: context.primary,
                            ),
                            padding: AppSpacing.allXXS,
                            child: Icon(
                              Icons.check,
                              size: 16,
                              color: context.onPrimary,
                            ),
                          )
                        : Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: context.adaptiveColor(
                                  light: AppColors.lightTextTertiary,
                                  dark: AppColors.textTertiary,
                                ),
                                width: 1.5,
                              ),
                            ),
                          ),
                    onTap: () {
                      AppHaptics.selectionClick();
                      setState(() {
                        _selectedProgress = option;
                      });
                    },
                  );
                },
              ),
            ),

            // Bottom Action Bar
            Divider(color: Theme.of(context).dividerColor, height: 1),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          AppHaptics.selectionClick();
                          setState(() {
                            _selectedSort = 'Last added'; // Reset default
                            _selectedProgress = 'All';
                          });
                          Navigator.pop(context, {
                            'sort': 'Last added',
                            'progress': 'All',
                          });
                        },
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: context.adaptiveColor(
                              light: AppColors.borderLight,
                              dark: AppColors.borderDark,
                            ),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppSpacing.xl),
                          ),
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.sm,
                          ),
                        ),
                        child: Text(
                          'RESET',
                          style: AppTextStyles.smBold.copyWith(
                            color: context.adaptiveColor(
                              light: AppColors.lightTextPrimary,
                              dark: AppColors.textSecondary,
                            ),
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          AppHaptics.selectionClick();
                          Navigator.pop(context, {
                            'sort': _selectedSort,
                            'progress': _selectedProgress,
                          });
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: context.primary,
                          foregroundColor: context.onPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.sm,
                          ),
                        ),
                        child: Text(
                          'APPLY',
                          style: AppTextStyles.smBold.copyWith(
                            color: context.onPrimary,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
