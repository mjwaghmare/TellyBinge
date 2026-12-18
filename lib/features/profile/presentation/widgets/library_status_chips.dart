import 'package:flutter/material.dart';

import '../../../../core/services/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';

/// The statuses a show can be filtered to, in chip order. The Library page
/// matches these strings exactly.
const List<String> libraryShowStatuses = [
  'Watching',
  "Haven't started",
  'Up to date',
  'Finished',
  'Stopped',
  'Favorites',
];

/// The statuses a movie can be filtered to, in chip order.
const List<String> libraryMovieStatuses = [
  'Not watched',
  'Upcoming',
  'Watched',
  'Favorites',
];

/// A scrolling row of status chips above a Library grid. The chosen chip is
/// filled and shows how many titles it holds ("Watching 6").
class LibraryStatusChips extends StatefulWidget {
  const LibraryStatusChips({
    super.key,
    required this.options,
    required this.selected,
    required this.selectedCount,
    required this.onSelected,
  });

  final List<String> options;
  final String selected;
  final int selectedCount;
  final ValueChanged<String> onSelected;

  @override
  State<LibraryStatusChips> createState() => _LibraryStatusChipsState();
}

class _LibraryStatusChipsState extends State<LibraryStatusChips> {
  final Map<String, GlobalKey> _chipKeys = {};

  GlobalKey _keyFor(String option) => _chipKeys.putIfAbsent(option, GlobalKey.new);

  @override
  void initState() {
    super.initState();
    _revealSelected(animate: false);
  }

  @override
  void didUpdateWidget(LibraryStatusChips oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) _revealSelected(animate: true);
  }

  /// A remembered choice may sit past the screen edge; bring it into view.
  void _revealSelected({required bool animate}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final chip = _chipKeys[widget.selected]?.currentContext;
      if (chip == null || !mounted) return;
      Scrollable.ensureVisible(
        chip,
        alignment: 0.5,
        alignmentPolicy: ScrollPositionAlignmentPolicy.explicit,
        duration: animate ? const Duration(milliseconds: 250) : Duration.zero,
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 34,
      child: SingleChildScrollView(
        key: PageStorageKey('library_status_chips_${widget.options.firstOrNull ?? ''}'),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: Row(
          children: [
            for (final option in widget.options) ...[
              if (option != widget.options.first) AppSpacing.gapW12,
              _chip(context, option),
            ],
          ],
        ),
      ),
    );
  }

  Widget _chip(BuildContext context, String option) {
    final isSelected = option == widget.selected;
    final label = isSelected && widget.selectedCount > 0 ? '$option ${widget.selectedCount}' : option;
    return Semantics(
      key: _keyFor(option),
      button: true,
      selected: isSelected,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.full),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: isSelected ? context.palette.surfaceOverlay : context.palette.surfaceInset,
          shape: StadiumBorder(
            side: BorderSide(
              color: isSelected
                  ? context.palette.border
                  : context.palette.border.withValues(alpha: 0.7),
            ),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () {
              AppHaptics.selectionClick();
              widget.onSelected(option);
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 28),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    label,
                    style: (isSelected ? AppTextStyles.xsBold : AppTextStyles.xsMedium).copyWith(
                      color: isSelected
                          ? context.textPrimary
                          : context.textPrimary.withValues(alpha: 0.72),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
