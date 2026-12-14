import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Compact person card for the "Cast & crew" rows on show and movie details:
/// a 4:5 headshot with the name and role underneath (not over the face).
///
/// Use [CastCard.rowHeight] for the height of the horizontal list so the row
/// grows with the system font size instead of clipping.
class CastCard extends StatelessWidget {
  static const double width = 88;
  static const double photoHeight = 110;
  static const double _gap = 6;

  // Each text line is exactly this tall (font size x line height x text
  // scale), whatever text style the card inherits or font a name falls back
  // to, so [rowHeight] always matches the card.
  static const double _fontSize = 12;
  static const double _lineHeight = 1.4;
  static const StrutStyle _strut = StrutStyle(
    fontFamily: AppTextStyles.fontFamily,
    fontSize: _fontSize,
    height: _lineHeight,
    forceStrutHeight: true,
  );

  final String imageUrl;
  final String name;
  final String role;
  final bool isCrew;
  final VoidCallback? onTap;

  const CastCard({
    super.key,
    required this.imageUrl,
    required this.name,
    required this.role,
    this.isCrew = false,
    this.onTap,
  });

  /// Photo + gap + one line of name + one line of role, at the current text scale.
  static double rowHeight(BuildContext context) {
    final line = MediaQuery.textScalerOf(context).scale(_fontSize) * _lineHeight;
    return (photoHeight + _gap + 2 * line).ceilToDouble();
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      color: context.adaptiveColor(
        light: AppColors.lightSurfaceElevated,
        dark: AppColors.surfaceElevated,
      ),
      alignment: Alignment.center,
      child: Icon(Icons.person, color: context.textTertiary, size: 36),
    );

    return Semantics(
      button: onTap != null,
      label: role.isEmpty ? name : '$name, $role',
      // excludeSemantics drops the detector's own tap action, so expose it
      // here for screen readers.
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: width,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: width,
                  height: photoHeight,
                  child: imageUrl.isEmpty
                      ? placeholder
                      : CachedNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          // Headshots are 2:3; keep the face when cropping to 4:5.
                          alignment: Alignment.topCenter,
                          memCacheWidth: (width * 3).round(),
                          placeholder: (_, _) => placeholder,
                          errorWidget: (_, _, _) => placeholder,
                        ),
                ),
              ),
              const SizedBox(height: _gap),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                strutStyle: _strut,
                style: AppTextStyles.xsBold.copyWith(
                  color: context.textPrimary,
                  height: _lineHeight,
                ),
              ),
              Text(
                role,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                strutStyle: _strut,
                style: AppTextStyles.xs.copyWith(
                  color: isCrew ? context.primary : context.textSecondary,
                  fontWeight: isCrew ? FontWeight.w600 : null,
                  height: _lineHeight,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
