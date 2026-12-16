import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_empty_state.dart';

/// Shown when a title search finds nothing. Names the search, and offers the
/// two likely fixes: the other media type, or dropping the language filter.
///
/// Sits at the top rather than the centre, so the keyboard doesn't cover it.
class SearchEmptyState extends StatelessWidget {
  const SearchEmptyState({
    super.key,
    required this.query,
    required this.isTv,
    required this.onSearchOtherType,
    required this.onSearchAllLanguages,
    this.languageName,
  });

  final String query;
  final bool isTv;

  /// Opens the other tab with the same search.
  final VoidCallback onSearchOtherType;

  /// Drops the language filter and searches again.
  final VoidCallback onSearchAllLanguages;

  /// The active language filter, or null when all languages are shown.
  final String? languageName;

  static const int _maxQueryLength = 40;

  @override
  Widget build(BuildContext context) {
    final language = languageName;
    final shown = query.characters.length > _maxQueryLength
        ? '${query.characters.take(_maxQueryLength)}…'
        : query;
    final kind = isTv ? 'shows' : 'movies';
    final otherLabel = isTv ? 'Search movies' : 'Search shows';

    return SingleChildScrollView(
      // Lets pull-to-refresh work on a short page.
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.only(
        top: AppSpacing.md,
        bottom: AppSpacing.bottomTabPadding,
      ),
      child: AppEmptyState(
        icon: Icons.search_off_rounded,
        title: language == null
            ? 'No $kind for “$shown”'
            : 'No $language $kind for “$shown”',
        body: language == null
            ? 'Check the spelling, or look in ${isTv ? 'movies' : 'shows'}.'
            : 'You’re only seeing $language titles.',
        primaryLabel: language == null ? otherLabel : 'Search all languages',
        onPrimary: language == null ? onSearchOtherType : onSearchAllLanguages,
        secondaryLabel: language == null ? null : otherLabel,
        onSecondary: language == null ? null : onSearchOtherType,
        compact: true,
      ),
    );
  }
}
