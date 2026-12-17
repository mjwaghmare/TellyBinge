import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/ticket_card.dart';
import 'explore_backdrop_card.dart';
import 'explore_poster_card.dart';

/// Card geometry shared by standard vertical Explore rows, matching the grid's 0.52 aspect.
const double _cardWidth = 112;
const double _rowHeight = _cardWidth / 0.52;

/// Card geometry for prominent widescreen backdrop rows.
const double _backdropCardWidth = 290.0;
const double _backdropRowHeight = 170.0;

/// Every row shows at most this many titles; See All appears when there are
/// more behind them.
const int exploreRowMaxItems = 5;

class ExploreSectionHeader extends StatelessWidget {
  const ExploreSectionHeader({super.key, required this.title, this.onSeeAll});

  final String title;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    return SectionHeader(
      title: title,
      onSeeAll: onSeeAll,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
    );
  }
}

/// Header plus a horizontal poster row. Shows a skeleton while [isLoading].
/// Callers skip building it entirely for an empty, loaded row.
class ExploreSectionRow extends StatelessWidget {
  const ExploreSectionRow({
    super.key,
    required this.title,
    required this.items,
    required this.defaultType,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.onSeeAll,
    this.storageId,
  });

  /// Keys the row's horizontal scroll offset. Without a distinct key every row
  /// shares one PageStorage slot, so a row scrolled back into view would
  /// restore another row's offset. Defaults to [title].
  final String? storageId;

  final String title;
  final List<dynamic> items;
  final String defaultType;
  final bool isLoading;

  /// Adds a spinner after the last poster while the row tops itself up.
  final bool isLoadingMore;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    final shown = isLoading
        ? _skeletonItems(defaultType)
        : items.take(exploreRowMaxItems).toList(growable: false);
    final showSpinner =
        isLoadingMore && !isLoading && items.length < exploreRowMaxItems;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ExploreSectionHeader(
          title: title,
          onSeeAll: !isLoading && items.length > exploreRowMaxItems
              ? onSeeAll
              : null,
        ),
        Skeletonizer(
          enabled: isLoading,
          child: SizedBox(
            height: _rowHeight,
            child: ListView.separated(
              key: PageStorageKey<String>(
                'explore_row_${defaultType}_${storageId ?? title}',
              ),
              scrollDirection: Axis.horizontal,
              physics: isLoading
                  ? const NeverScrollableScrollPhysics()
                  : const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              itemCount: shown.length + (showSpinner ? 1 : 0),
              separatorBuilder: (_, _) => AppSpacing.gapW8,
              itemBuilder: (context, index) {
                if (index == shown.length) {
                  return const SizedBox(
                    key: ValueKey('loading_more'),
                    width: _cardWidth / 2,
                    child: Center(child: CircularProgressIndicator.adaptive()),
                  );
                }
                final item = shown[index];
                return SizedBox(
                  key: ValueKey('${defaultType}_${item['id']}'),
                  width: _cardWidth,
                  child: ExplorePosterCard(
                    item: item,
                    defaultType: defaultType,
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Horizontal 16:9 backdrop card row for cinematic sections like "Coming soon".
class ExploreBackdropSectionRow extends StatelessWidget {
  const ExploreBackdropSectionRow({
    super.key,
    required this.title,
    required this.items,
    required this.defaultType,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.onSeeAll,
    this.storageId,
  });

  /// Keys the row's horizontal scroll offset. Without a distinct key every row
  /// shares one PageStorage slot. Defaults to [title].
  final String? storageId;

  final String title;
  final List<dynamic> items;
  final String defaultType;
  final bool isLoading;

  /// Adds a spinner after the last card while the row tops itself up.
  final bool isLoadingMore;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    final shown = isLoading
        ? _skeletonItems(defaultType)
        : items.take(exploreRowMaxItems).toList(growable: false);
    final showSpinner =
        isLoadingMore && !isLoading && items.length < exploreRowMaxItems;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ExploreSectionHeader(
          title: title,
          onSeeAll: !isLoading && items.length > exploreRowMaxItems
              ? onSeeAll
              : null,
        ),
        Skeletonizer(
          enabled: isLoading,
          child: SizedBox(
            height: _backdropRowHeight,
            child: ListView.separated(
              key: PageStorageKey<String>(
                'explore_row_backdrop_${defaultType}_${storageId ?? title}',
              ),
              scrollDirection: Axis.horizontal,
              physics: isLoading
                  ? const NeverScrollableScrollPhysics()
                  : const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              itemCount: shown.length + (showSpinner ? 1 : 0),
              separatorBuilder: (_, _) => AppSpacing.gapW12,
              itemBuilder: (context, index) {
                if (index == shown.length) {
                  return const SizedBox(
                    key: ValueKey('loading_more'),
                    width: _backdropCardWidth / 4,
                    child: Center(child: CircularProgressIndicator.adaptive()),
                  );
                }
                final item = shown[index];
                return SizedBox(
                  key: ValueKey('${defaultType}_backdrop_${item['id']}'),
                  width: _backdropCardWidth,
                  child: ExploreBackdropCard(
                    item: item,
                    defaultType: defaultType,
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// The top five as numbered tickets: rank on the stub, then the poster. No
/// title or rating underneath.
class ExploreTopWeekRow extends StatelessWidget {
  const ExploreTopWeekRow({
    super.key,
    required this.title,
    required this.items,
    required this.defaultType,
    this.isLoading = false,
  });

  final String title;
  final List<dynamic> items;
  final String defaultType;
  final bool isLoading;

  static const double _posterWidth = 104;

  @override
  Widget build(BuildContext context) {
    final shown = isLoading
        ? _skeletonItems(defaultType, count: exploreRowMaxItems)
        : items.take(exploreRowMaxItems).toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ExploreSectionHeader(title: title),
        Skeletonizer(
          enabled: isLoading,
          child: SizedBox(
            height: _posterWidth * 1.5,
            child: ListView.separated(
              key: PageStorageKey<String>('explore_row_${defaultType}_top'),
              scrollDirection: Axis.horizontal,
              physics: isLoading
                  ? const NeverScrollableScrollPhysics()
                  : const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              itemCount: shown.length,
              separatorBuilder: (_, _) => AppSpacing.gapW8,
              itemBuilder: (context, index) {
                final item = shown[index];
                final name = item['name'] ?? item['title'] ?? '';
                return SizedBox(
                  key: ValueKey('top_${defaultType}_${item['id']}'),
                  width: RankTicket.stubWidth + _posterWidth,
                  // The title isn't shown here, so it goes in the label.
                  child: Semantics(
                    container: true,
                    label: isLoading ? null : 'Rank ${index + 1}, $name',
                    child: ExplorePosterCard(
                      item: item,
                      defaultType: defaultType,
                      rank: index + 1,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

List<Map<String, dynamic>> _skeletonItems(
  String defaultType, {
  int count = exploreRowMaxItems,
}) {
  return List.generate(
    count,
    (index) => {
      if (defaultType == 'tv') 'name': 'Loading Title',
      if (defaultType != 'tv') 'title': 'Loading Title',
      'vote_average': 9.9,
      'id': -1 - index,
    },
  );
}
