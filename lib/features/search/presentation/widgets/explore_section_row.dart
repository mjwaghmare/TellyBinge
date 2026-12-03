import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../../core/services/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.posterHeader.copyWith(
                fontSize: 24,
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
            ),
          ),
          if (onSeeAll != null)
            TextButton(
              onPressed: () {
                AppHaptics.lightImpact();
                onSeeAll!();
              },
              style: TextButton.styleFrom(
                foregroundColor: context.primary,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                visualDensity: VisualDensity.compact,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('See All', style: AppTextStyles.smBold),
                  const Icon(Icons.chevron_right_rounded, size: 18),
                ],
              ),
            ),
        ],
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

/// Horizontal 16:9 backdrop card row for cinematic sections like "Coming Soon".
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

/// Netflix-style ranked row: a tall outlined rank number with the poster
/// pressed up against it, no title or rating underneath.
class ExploreTopWeekRow extends StatefulWidget {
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

  @override
  State<ExploreTopWeekRow> createState() => _ExploreTopWeekRowState();
}

class _ExploreTopWeekRowState extends State<ExploreTopWeekRow> {
  static const double _posterWidth = _cardWidth;
  static const double _posterHeight = _posterWidth * 1.5;

  /// Bold stroke thickness for the rank number outline.
  static const double _strokeWidth = 4.0;

  /// Sized so digits stand tall alongside the poster (~160px visual height)
  /// with comfortable breathing room so the bold stroke never clips.
  static const double _fontSize = 216.0;

  /// Share of each number's slot the poster covers, as in Netflix's row: the
  /// digit's right side disappears behind the poster.
  static const double _overlapRatio = 0.3;

  /// Laid-out rank numbers, reused across builds. Laying out five glyphs
  /// on every rebuild showed up as scroll jank.
  List<TextPainter>? _numbers;
  List<TextPainter>? _fillNumbers;
  Brightness? _numbersBrightness;

  @override
  void initState() {
    super.initState();
    // Bebas Neue is fetched at runtime, so the first layout may measure a
    // fallback font. Re-measure once real fonts arrive.
    PaintingBinding.instance.systemFonts.addListener(_invalidateNumbers);
  }

  @override
  void dispose() {
    PaintingBinding.instance.systemFonts.removeListener(_invalidateNumbers);
    _disposeNumbers();
    super.dispose();
  }

  void _invalidateNumbers() {
    if (!mounted) return;
    setState(_disposeNumbers);
  }

  void _disposeNumbers() {
    for (final painter in _numbers ?? const <TextPainter>[]) {
      painter.dispose();
    }
    for (final painter in _fillNumbers ?? const <TextPainter>[]) {
      painter.dispose();
    }
    _numbers = null;
    _fillNumbers = null;
  }

  ({List<TextPainter> stroke, List<TextPainter> fill}) _numbersFor(
    Brightness brightness,
  ) {
    if (_numbers != null &&
        _fillNumbers != null &&
        _numbersBrightness == brightness) {
      return (stroke: _numbers!, fill: _fillNumbers!);
    }
    _disposeNumbers();
    final isLight = brightness == Brightness.light;
    final strokeStyle = AppTextStyles.posterTitle.copyWith(
      fontSize: _fontSize,
      height: 1,
      letterSpacing: 0,
      foreground: Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _strokeWidth * 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..color = isLight
            ? AppColors.lightTextPrimary.withValues(alpha: 0.60)
            : AppColors.textPrimary.withValues(alpha: 0.70),
    );
    // Solid background-colored fill masks the inner half of the stroke and any
    // overlapping variable-font contour seams inside digits like "4" and "5".
    final fillStyle = AppTextStyles.posterTitle.copyWith(
      fontSize: _fontSize,
      height: 1,
      letterSpacing: 0,
      color: isLight ? AppColors.lightBackground : AppColors.darkBackground,
    );
    final strokeNumbers = [
      for (var rank = 1; rank <= exploreRowMaxItems; rank++)
        TextPainter(
          text: TextSpan(text: '$rank', style: strokeStyle),
          textDirection: TextDirection.ltr,
          textScaler: TextScaler.noScaling,
          maxLines: 1,
        )..layout(),
    ];
    final fillNumbers = [
      for (var rank = 1; rank <= exploreRowMaxItems; rank++)
        TextPainter(
          text: TextSpan(text: '$rank', style: fillStyle),
          textDirection: TextDirection.ltr,
          textScaler: TextScaler.noScaling,
          maxLines: 1,
        )..layout(),
    ];
    _numbersBrightness = brightness;
    _numbers = strokeNumbers;
    _fillNumbers = fillNumbers;
    return (stroke: strokeNumbers, fill: fillNumbers);
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = widget.isLoading;
    final defaultType = widget.defaultType;
    final shown = isLoading
        ? _skeletonItems(defaultType, count: exploreRowMaxItems)
        : widget.items.take(exploreRowMaxItems).toList(growable: false);
    final numbers = _numbersFor(Theme.of(context).brightness);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ExploreSectionHeader(title: widget.title),
        Skeletonizer(
          enabled: isLoading,
          child: SizedBox(
            height: _posterHeight,
            child: ListView.separated(
              key: PageStorageKey<String>('explore_row_${defaultType}_top'),
              clipBehavior: Clip.none,
              scrollDirection: Axis.horizontal,
              physics: isLoading
                  ? const NeverScrollableScrollPhysics()
                  : const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              itemCount: shown.length,
              separatorBuilder: (_, _) => AppSpacing.gapW8,
              itemBuilder: (context, index) {
                final item = shown[index];
                final rank = '${index + 1}';
                final name = item['name'] ?? item['title'] ?? '';
                final numberWidth = numbers.stroke[index].width;
                final overlap = numberWidth * _overlapRatio;
                return SizedBox(
                  key: ValueKey('top_${defaultType}_${item['id']}'),
                  width: numberWidth - overlap + _posterWidth,
                  // The title isn't shown here, so it goes in the label.
                  child: Semantics(
                    container: true,
                    label: isLoading ? null : 'Rank $rank, $name',
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // Left out while loading: the outline would tower over
                        // the shimmering poster placeholders.
                        if (!isLoading)
                          Positioned.fill(
                            child: ExcludeSemantics(
                              child: CustomPaint(
                                painter: _RankNumberPainter(
                                  strokeNumber: numbers.stroke[index],
                                  fillNumber: numbers.fill[index],
                                  fontSize: _fontSize,
                                ),
                              ),
                            ),
                          ),
                        Positioned(
                          top: 0,
                          right: 0,
                          bottom: 0,
                          width: _posterWidth,
                          child: ExplorePosterCard(
                            item: item,
                            defaultType: defaultType,
                            posterOnly: true,
                          ),
                        ),
                      ],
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

/// Paints a rank number right-aligned in its slot, vertically centered against
/// the poster so the bold outline is never clipped at the top or bottom.
class _RankNumberPainter extends CustomPainter {
  _RankNumberPainter({
    required this.strokeNumber,
    required this.fillNumber,
    required this.fontSize,
  });

  final TextPainter strokeNumber;
  final TextPainter fillNumber;
  final double fontSize;

  @override
  void paint(Canvas canvas, Size size) {
    final baseline = strokeNumber.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    // In Bebas Neue, the visual glyph center sits 0.35 * fontSize above the
    // alphabetic baseline (cap height is ~0.71, descender overshoot ~0.01).
    // Placing the visual center at size.height / 2 positions all digits on
    // an identical baseline with balanced top and bottom clearance.
    final baselineY = (size.height / 2) + (0.35 * fontSize);
    final offset = Offset(0, baselineY - baseline);
    strokeNumber.paint(canvas, offset);
    fillNumber.paint(canvas, offset);
  }

  /// Numbers are cached, so an unchanged one is the identical painter.
  @override
  bool shouldRepaint(_RankNumberPainter oldDelegate) =>
      oldDelegate.fontSize != fontSize ||
      !identical(oldDelegate.strokeNumber, strokeNumber) ||
      !identical(oldDelegate.fillNumber, fillNumber);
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
