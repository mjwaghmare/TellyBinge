import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/status_colors.dart';
import '../../../../core/widgets/status_badge.dart';

/// Shared body of the Watch List and Upcoming episode cards.
///
/// Hierarchy: show title first (up to 2 lines), then one secondary line with
/// the episode code and episode title, then at most one badge. The card grows
/// with its text (large system font sizes) and the image stretches to match,
/// instead of clipping inside a fixed height.
class EpisodeCardLayout extends StatelessWidget {
  const EpisodeCardLayout({
    super.key,
    required this.imageUrl,
    required this.imageWidth,
    required this.showTitle,
    required this.episodeCode,
    required this.episodeTitle,
    this.extraCount,
    this.scheduleLine,
    this.badgeLabel,
    this.trailing,
    this.isDummy = false,
  });

  static const double minHeight = 96.0;

  /// A TMDB image URL, or an `assets/` path for a bundled poster.
  final String imageUrl;
  final double imageWidth;
  final String showTitle;
  final String episodeCode;
  final String episodeTitle;

  /// e.g. "+3" more episodes to catch up on, shown after the code.
  final String? extraCount;

  /// When it airs, e.g. "Fri 12 Dec · Apple TV" (Upcoming cards).
  final String? scheduleLine;

  /// The single badge (e.g. "Premiere", "New"); null for none.
  final String? badgeLabel;

  /// Right-hand control: the watched check, or the countdown / network.
  final Widget? trailing;
  final bool isDummy;

  @override
  Widget build(BuildContext context) {
    final secondary = context.textSecondary;
    final placeholder = Container(
      color: context.adaptiveColor(
        light: AppColors.lightSurfaceElevated,
        dark: AppColors.surfaceLight,
      ),
      alignment: Alignment.center,
      child: Icon(Icons.tv, color: context.textTertiary),
    );

    final meta = [
      if (episodeCode.isNotEmpty) episodeCode,
      if (extraCount != null && extraCount!.isNotEmpty) extraCount!,
    ].join(' ');
    final title = episodeTitle.isNotEmpty ? episodeTitle : 'TBA';

    return Stack(
      children: [
        // Image fills the card's full height, whatever the text needs.
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: imageWidth,
          child: imageUrl.startsWith('assets/')
              ? Image.asset(
                  imageUrl,
                  fit: BoxFit.cover,
                  cacheWidth: (imageWidth * 3).round(),
                  errorBuilder: (_, _, _) => placeholder,
                )
              : imageUrl.isNotEmpty
              ? CachedNetworkImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.cover,
                  memCacheWidth: (imageWidth * 3).round(),
                  errorWidget: (_, _, _) => placeholder,
                  placeholder: (_, _) => placeholder,
                )
              : placeholder,
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: minHeight),
          child: Row(
            children: [
              SizedBox(width: imageWidth + AppSpacing.sm),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.sm,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        showTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.smBold.copyWith(
                          color: context.textPrimary,
                          height: 1.25,
                        ),
                      ),
                      AppSpacing.gapH4,
                      Text.rich(
                        TextSpan(
                          children: [
                            if (meta.isNotEmpty)
                              TextSpan(
                                text: meta,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            if (meta.isNotEmpty) const TextSpan(text: '  ·  '),
                            TextSpan(text: title),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.xs.copyWith(color: secondary),
                      ),
                      if (scheduleLine != null && scheduleLine!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(
                              Icons.event_outlined,
                              size: 13,
                              color: secondary,
                            ),
                            AppSpacing.gapW4,
                            Expanded(
                              child: Text(
                                scheduleLine!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.xs.copyWith(
                                  color: context.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (badgeLabel != null && !isDummy) ...[
                        AppSpacing.gapH8,
                        StatusBadge(
                          label: badgeLabel!,
                          tone: StatusTone.airing,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (trailing != null)
                Padding(
                  padding: const EdgeInsets.only(
                    left: AppSpacing.xs,
                    right: AppSpacing.md,
                  ),
                  child: trailing,
                ),
              if (trailing == null) AppSpacing.gapW16,
            ],
          ),
        ),
      ],
    );
  }
}
