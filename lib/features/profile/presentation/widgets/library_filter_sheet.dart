import 'package:flutter/material.dart';
import '../../../../core/services/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';

/// The Sort / Progress filter sheet for the Shows and Movies libraries on
/// the profile page.
///
/// Pops a `{'sort': ..., 'progress': ...}` map on Apply or Clear, and null
/// when dismissed. The progress values are compared exactly by the profile
/// page, so the option strings below must not change without updating it.
class LibraryFilterSheet extends StatefulWidget {
  final List<String> sortOptions;
  final List<String> progressOptions;
  final String initialSort;
  final String initialProgress;

  const LibraryFilterSheet({
    super.key,
    required this.sortOptions,
    required this.progressOptions,
    required this.initialSort,
    required this.initialProgress,
  });

  const LibraryFilterSheet.shows({
    super.key,
    required this.initialSort,
    required this.initialProgress,
  })  : sortOptions = librarySortOptions,
        progressOptions = showProgressOptions;

  const LibraryFilterSheet.movies({
    super.key,
    required this.initialSort,
    required this.initialProgress,
  })  : sortOptions = librarySortOptions,
        progressOptions = movieProgressOptions;

  static const String defaultSort = 'Last added';
  static const String defaultProgress = 'All';

  /// Shared by both libraries. The profile page compares sort values
  /// case-insensitively.
  static const List<String> librarySortOptions = [
    'Last added',
    'Alphabetical',
    'Last watched',
  ];

  static const List<String> showProgressOptions = [
    'All',
    'Watching',
    "Haven't started",
    'Up to date',
    'Finished',
    'Stopped',
    'Favorites',
  ];

  static const List<String> movieProgressOptions = [
    'All',
    'Not watched',
    'Upcoming',
    'Watched',
    'Favorites',
  ];

  /// The tallest the sheet may grow, as a share of the screen height. Below
  /// this it is exactly as tall as its content.
  static const double maxHeightFactor = 0.85;

  @override
  State<LibraryFilterSheet> createState() => _LibraryFilterSheetState();
}

class _LibraryFilterSheetState extends State<LibraryFilterSheet> {
  late String _selectedSort;
  late String _selectedProgress;
  final ScrollController _progressController = ScrollController();

  @override
  void initState() {
    super.initState();
    final initialSort = widget.initialSort.trim().toLowerCase();
    _selectedSort = widget.sortOptions.firstWhere(
      (opt) => opt.toLowerCase() == initialSort,
      orElse: () => widget.sortOptions.first,
    );
    _selectedProgress = widget.progressOptions.contains(widget.initialProgress)
        ? widget.initialProgress
        : LibraryFilterSheet.defaultProgress;
  }

  @override
  void dispose() {
    _progressController.dispose();
    super.dispose();
  }

  void _selectSort(String option) {
    AppHaptics.selectionClick();
    setState(() => _selectedSort = option);
  }

  void _selectProgress(String option) {
    AppHaptics.selectionClick();
    setState(() => _selectedProgress = option);
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: AppTextStyles.mdBold.copyWith(
            color: Theme.of(context).textTheme.bodyLarge?.color,
          ),
        ),
      ),
    );
  }

  Widget _buildSortChip(String label) {
    final isSelected = _selectedSort == label;

    return Expanded(
      // One node per chip: the label is read once, with its selected state,
      // instead of once by this Semantics and again by the Text inside.
      child: Semantics(
        button: true,
        selected: isSelected,
        inMutuallyExclusiveGroup: true,
        label: label,
        onTap: () => _selectSort(label),
        excludeSemantics: true,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppSpacing.xl),
          child: InkWell(
            onTap: () => _selectSort(label),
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
                    : context.adaptiveColor(
                        light: AppColors.lightSurfaceElevated,
                        dark: AppColors.surfaceElevated,
                      ),
                borderRadius: BorderRadius.circular(AppSpacing.xl),
                border: Border.all(
                  color: isSelected
                      ? context.primary
                      : context.adaptiveColor(
                          light: AppColors.borderLight,
                          dark: AppColors.borderDark,
                        ),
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

  Widget _buildProgressRow(String option) {
    final isSelected = _selectedProgress == option;

    // Announced as a radio button: "Watching, checked/not checked, 3 of 7".
    return MergeSemantics(
      child: Semantics(
        checked: isSelected,
        inMutuallyExclusiveGroup: true,
        child: ListTile(
          dense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
          ),
          title: Text(
            option,
            style: AppTextStyles.sm.copyWith(
              color: Theme.of(context).textTheme.bodyLarge?.color,
              fontSize: 15,
              fontWeight: FontWeight.w400,
            ),
          ),
          trailing: ExcludeSemantics(
            child: isSelected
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
          ),
          onTap: () => _selectProgress(option),
        ),
      ),
    );
  }

  Widget _buildActions() {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSpacing.xl),
    );
    const padding = EdgeInsets.symmetric(vertical: AppSpacing.sm);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  AppHaptics.selectionClick();
                  Navigator.pop(context, {
                    'sort': LibraryFilterSheet.defaultSort,
                    'progress': LibraryFilterSheet.defaultProgress,
                  });
                },
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: context.adaptiveColor(
                      light: AppColors.borderLight,
                      dark: AppColors.borderDark,
                    ),
                  ),
                  shape: shape,
                  padding: padding,
                ),
                child: Text(
                  'CLEAR',
                  semanticsLabel: 'Clear filters',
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
                  shape: shape,
                  padding: padding,
                ),
                child: Text(
                  'APPLY',
                  semanticsLabel: 'Apply filters',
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final divider = Divider(color: Theme.of(context).dividerColor, height: 1);
    final maxHeight =
        MediaQuery.sizeOf(context).height * LibraryFilterSheet.maxHeightFactor;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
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
            _buildSectionTitle('Sort by'),
            const SizedBox(height: AppSpacing.xs),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Row(
                children: [
                  for (int i = 0; i < widget.sortOptions.length; i++) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.xs),
                    _buildSortChip(widget.sortOptions[i]),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            divider,
            const SizedBox(height: AppSpacing.sm),
            _buildSectionTitle('Progress'),
            const SizedBox(height: AppSpacing.sm),
            // Sized to its rows. Only when the sheet hits its max height
            // (large fonts, small screens) does the list scroll, and the
            // always-visible scrollbar then shows there is more below.
            Flexible(
              child: Scrollbar(
                controller: _progressController,
                thumbVisibility: true,
                child: ListView.separated(
                  controller: _progressController,
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  itemCount: widget.progressOptions.length,
                  separatorBuilder: (context, index) => Divider(
                    color: Theme.of(context).dividerColor,
                    height: 1,
                    indent: AppSpacing.md,
                    endIndent: AppSpacing.md,
                  ),
                  itemBuilder: (context, index) =>
                      _buildProgressRow(widget.progressOptions[index]),
                ),
              ),
            ),
            divider,
            _buildActions(),
          ],
        ),
      ),
    );
  }
}
