import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/meta_dot.dart';
import 'library_filter_sheet.dart';

/// The row above a Profile library: what is showing and in which order.
/// Tapping it opens [LibraryFilterSheet]; a changed filter also gets a clear
/// button. It scrolls with the list, so it never covers a poster.
class LibraryFilterBar extends StatelessWidget {
  const LibraryFilterBar({
    super.key,
    required this.progress,
    required this.sort,
    required this.onTap,
    required this.onClear,
  });

  final String progress;
  final String sort;
  final VoidCallback onTap;
  final VoidCallback onClear;

  bool get _isActive =>
      progress != LibraryFilterSheet.defaultProgress ||
      sort.toLowerCase() != LibraryFilterSheet.defaultSort.toLowerCase();

  @override
  Widget build(BuildContext context) {
    final color = _isActive ? context.textPrimary : context.textSecondary;
    final line = '$progress • $sort';

    return Material(
      type: MaterialType.transparency,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              container: true,
              button: true,
              label: 'Filter and sort: ${spokenMeta(line)}',
              onTap: onTap,
              excludeSemantics: true,
              child: InkWell(
                onTap: onTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.tune_rounded, size: 18, color: color),
                        AppSpacing.gapW8,
                        Flexible(
                          child: Text(
                            line,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _isActive
                                ? AppTextStyles.smBold.copyWith(color: color)
                                : AppTextStyles.smMedium.copyWith(color: color),
                          ),
                        ),
                        AppSpacing.gapW4,
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 18,
                          color: color,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_isActive)
            IconButton(
              tooltip: 'Clear filters',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Icon(
                Icons.close_rounded,
                size: 18,
                color: context.textSecondary,
              ),
              onPressed: onClear,
            ),
        ],
      ),
    );
  }
}
