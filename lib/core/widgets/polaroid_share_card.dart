import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../services/app_haptics.dart';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';

import '../constants/app_assets.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

/// A pure presentation widget that renders a physical-looking, crisp gallery-white
/// Polaroid photograph floating on a colored blurred cinematic canvas.
///
/// Designed to be captured by a [RepaintBoundary] at high resolution for social sharing.
class PolaroidShareCard extends StatelessWidget {
  final String title;
  final String? milestoneLabel;
  final String? imageUrl;
  final double? rating; // 0.0 - 10.0 scale (TMDB or user rating)
  final DateTime? watchedDate;
  final bool showRating;
  final bool showDate;
  final double cardWidth;
  final double tiltX; // Roll (Y-axis 3D rotation)
  final double tiltY; // Pitch (X-axis 3D rotation)
  final bool
  showBackground; // Whether to render the 9:16 ambient story background canvas
  final double developProgress; // 0.0 = unexposed black film, 1.0 = full color
  final ValueChanged<double>?
  onRatingChanged; // Optional callback when stars are tapped

  const PolaroidShareCard({
    super.key,
    required this.title,
    this.milestoneLabel,
    this.imageUrl,
    this.rating,
    this.watchedDate,
    this.showRating = true,
    this.showDate = true,
    this.cardWidth = 320.0,
    this.tiltX = 0.0,
    this.tiltY = 0.0,
    this.showBackground = true,
    this.developProgress = 1.0,
    this.onRatingChanged,
  });

  @override
  Widget build(BuildContext context) {
    // 3D-tilting crisp white Polaroid photo card
    final polaroidContent = Transform(
      alignment: FractionalOffset.center,
      transform: Matrix4.identity()
        ..setEntry(3, 2, 0.0014) // Playful 3D perspective depth
        ..rotateY(tiltX) // Gyro roll
        ..rotateX(-tiltY), // Gyro pitch
      child: Container(
        width: cardWidth,
        decoration: BoxDecoration(
          color: Colors.white, // Crisp gallery-white photo paper
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: AppColors.borderLight.withValues(alpha: 0.8),
            width: 0.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.60),
              blurRadius: 36,
              offset: Offset(-tiltX * 90, 18 - tiltY * 90),
              spreadRadius: 2,
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 12,
              offset: Offset(-tiltX * 45, 5 - tiltY * 45),
            ),
          ],
        ),
        // Classic Polaroid proportions: equal top/sides, tall bottom chin
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Vertical Cinematic Photo Still (slightly taller aspect ratio for posters)
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: AspectRatio(
                aspectRatio: 0.84, // Taller photo area
                child: Stack(
                  fit: StackFit.expand,
                  children: [_buildDevelopingPhoto(), _buildTiltSheen()],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Wide Bottom Chin Annotations
            _buildPolaroidChin(),
          ],
        ),
      ),
    );

    // If used directly inside an existing blurred screen, render just the polaroid
    if (!showBackground) {
      return Center(child: polaroidContent);
    }

    // 9:16 vertical canvas for social stories export (Instagram Stories, WhatsApp, TikTok)
    final canvasWidth = cardWidth + 60.0;
    final canvasHeight = canvasWidth * (16 / 9);

    return Container(
      width: canvasWidth,
      height: canvasHeight,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Colored Blurred Ambient Background from movie still
          _buildBlurredBackground(),

          // 2. Cinematic dark vignette gradient overlay
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.45),
                  Colors.black.withValues(alpha: 0.70),
                ],
              ),
            ),
          ),

          // 3. Floating Crisp White Polaroid with 3D Perspective Motion
          Center(child: polaroidContent),
        ],
      ),
    );
  }

  Widget _buildBlurredBackground() {
    if (imageUrl == null || imageUrl!.isEmpty) {
      return Container(color: AppColors.background);
    }

    return ImageFiltered(
      imageFilter: ui.ImageFilter.blur(sigmaX: 30, sigmaY: 30),
      child: Transform.scale(
        scale: 1.25, // Prevents edge clipping artifacts from gaussian blur
        child: CachedNetworkImage(
          imageUrl: imageUrl!,
          fit: BoxFit.cover,
          errorWidget: (context, url, error) =>
              Container(color: AppColors.background),
        ),
      ),
    );
  }

  /// Soft diagonal glare that slides against the tilt direction.
  /// Fades out completely at zero tilt, so exported images stay clean.
  Widget _buildTiltSheen() {
    const fullTilt = 0.09; // Matches the modal's max gyro tilt
    final magnitude = math.sqrt(tiltX * tiltX + tiltY * tiltY);
    final intensity = (magnitude / fullTilt).clamp(0.0, 1.0);
    if (intensity == 0) return const SizedBox.shrink();

    final shift = -((tiltX + tiltY) / fullTilt) * 0.6;
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment(-1 + shift, -1 + shift),
            end: Alignment(1 + shift, 1 + shift),
            stops: const [0.35, 0.5, 0.65],
            colors: [
              Colors.white.withValues(alpha: 0),
              Colors.white.withValues(alpha: 0.14 * intensity),
              Colors.white.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDevelopingPhoto() {
    final t = developProgress.clamp(0.0, 1.0);
    if (t >= 0.999) return _buildPhotoImage();

    // Real Polaroid film progression: starts deep black, reveals monochrome
    // silhouettes first, then blooms into full contrast and color.
    final sat = ((t - 0.18) / 0.82).clamp(0.0, 1.0);
    final exposure = 0.25 + 0.75 * Curves.easeOut.transform(t);
    final invS = 1.0 - sat;
    final r = 0.2126 * invS * exposure;
    final g = 0.7152 * invS * exposure;
    final b = 0.0722 * invS * exposure;
    final sExp = sat * exposure;

    final veilProgress = Curves.easeOutCubic.transform(
      (t / 0.72).clamp(0.0, 1.0),
    );
    final veilAlpha = ((1.0 - veilProgress) * 0.96).clamp(0.0, 1.0);
    final chemicalTintAlpha = (math.sin(t * math.pi) * 0.08).clamp(0.0, 0.08);

    return Stack(
      fit: StackFit.expand,
      children: [
        ColorFiltered(
          colorFilter: ColorFilter.matrix(<double>[
            r + sExp,
            g,
            b,
            0,
            0,
            r,
            g + sExp,
            b,
            0,
            0,
            r,
            g,
            b + sExp,
            0,
            0,
            0,
            0,
            0,
            1,
            0,
          ]),
          child: _buildPhotoImage(),
        ),
        if (chemicalTintAlpha > 0.002)
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFF2D2318)
                    .withValues(alpha: chemicalTintAlpha),
              ),
            ),
          ),
        if (veilAlpha > 0.002)
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFF0A0A0D).withValues(alpha: veilAlpha),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPhotoImage() {
    if (imageUrl == null || imageUrl!.isEmpty) {
      return Container(
        color: AppColors.surfaceElevated,
        child: const Center(
          child: Icon(
            Icons.movie_filter_rounded,
            size: 48,
            color: AppColors.textTertiary,
          ),
        ),
      );
    }

    return CachedNetworkImage(
      imageUrl: imageUrl!,
      imageBuilder: (context, imageProvider) =>
          _AdaptivePhotoImage(imageProvider: imageProvider),
      placeholder: (context, url) => Container(
        color: AppColors.surfaceElevated,
        child: const Center(
          child: SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
        ),
      ),
      errorWidget: (context, url, error) => Container(
        color: AppColors.surfaceElevated,
        child: const Center(
          child: Icon(
            Icons.broken_image_rounded,
            size: 44,
            color: AppColors.textTertiary,
          ),
        ),
      ),
    );
  }

  Widget _buildPolaroidChin() {
    final hasDate = showDate && watchedDate != null;
    final formattedDate = hasDate
        ? DateFormat('MMM d').format(watchedDate!)
        : null;

    // Convert 0-10 rating to 0-5 stars
    final double starScore = rating != null
        ? (rating! / 2.0).clamp(0.0, 5.0)
        : 0.0;

    final milestone = milestoneLabel?.trim();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (milestone != null && milestone.isNotEmpty) ...[
          Text(
            milestone.toUpperCase(),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: AppColors.lightTextSecondary,
            ),
          ),
          const SizedBox(height: 2),
        ],

        // Handwritten Title
        Text(
          title,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: 'Caveat',
            fontSize: 24,
            fontWeight: FontWeight.w700,
            fontVariations: [FontVariation('wght', 700)],
            height: 1.1,
            color: AppColors.lightTextPrimary, // Dark ink
          ),
        ),

        const SizedBox(height: 4),

        // Stars + Date row
        if (showRating || hasDate) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (showRating) _buildStarRow(starScore),
              if (showRating && hasDate) const SizedBox(width: 8),
              if (hasDate && formattedDate != null)
                Text(
                  formattedDate,
                  style: const TextStyle(
                    fontFamily: 'Caveat',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    fontVariations: [FontVariation('wght', 600)],
                    color: AppColors.lightTextSecondary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
        ],

        // Bottom Stamp Row: Clean [ PopVerse 🍿 ] in the bottom right corner
        Align(alignment: Alignment.centerRight, child: _buildPopVerseStamp()),
      ],
    );
  }

  Widget _buildStarRow(double score) {
    final scoreText = score == score.roundToDouble()
        ? score.toStringAsFixed(0)
        : score.toStringAsFixed(1);
    final ratingLabel = score > 0 ? 'Rating: $scoreText out of 5 stars' : 'Not rated';
    final interactive = onRatingChanged != null;

    return Semantics(
      container: true,
      label: ratingLabel,
      child: Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final double fill = score - index;
        final IconData icon;
        if (fill >= 0.75) {
          icon = Icons.star_rounded;
        } else if (fill >= 0.25) {
          icon = Icons.star_half_rounded;
        } else {
          icon = Icons.star_outline_rounded;
        }

        final starWidget = Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Icon(
            icon,
            size: 18,
            color: AppColors.lightTextPrimary, // Ink style stars
          ),
        );

        if (interactive) {
          final stars = index + 1;
          return Semantics(
            container: true,
            button: true,
            selected: stars == score,
            label: 'Rate $stars ${stars == 1 ? 'star' : 'stars'}',
            child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              unawaited(AppHaptics.selectionClick());
              // 0-10 scale (star 1..5 maps to 2.0..10.0)
              final newRating = (index + 1) * 2.0;
              onRatingChanged!(newRating);
            },
            child: starWidget,
            ),
          );
        }

        return starWidget;
      }),
      ),
    );
  }

  Widget _buildPopVerseStamp() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: AppColors.lightTextPrimary.withValues(alpha: 0.55),
          width: 0.8,
        ),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            'PopVerse',
            style: const TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
              color: AppColors.lightTextPrimary,
            ),
          ),
          AppSpacing.gapW4,
          // PopVerse Popcorn App Icon to the right of text (transparent background)
          Image.asset(
            AppAssets.splashLogo,
            width: 14,
            height: 14,
            filterQuality: FilterQuality.high,
          ),
        ],
      ),
    );
  }
}

/// Renders portrait images edge-to-edge ([BoxFit.cover]) and landscape images
/// uncropped ([BoxFit.contain]) over a blurred fill so wide backdrops are never
/// sliced inside the portrait Polaroid frame.
class _AdaptivePhotoImage extends StatefulWidget {
  const _AdaptivePhotoImage({required this.imageProvider});

  final ImageProvider imageProvider;

  @override
  State<_AdaptivePhotoImage> createState() => _AdaptivePhotoImageState();
}

class _AdaptivePhotoImageState extends State<_AdaptivePhotoImage> {
  ImageStream? _stream;
  ImageStreamListener? _listener;
  bool? _isLandscape;

  @override
  void initState() {
    super.initState();
    _resolveImage();
  }

  @override
  void didUpdateWidget(_AdaptivePhotoImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageProvider != widget.imageProvider) {
      _detachListener();
      _isLandscape = null;
      _resolveImage();
    }
  }

  void _resolveImage() {
    final stream = widget.imageProvider.resolve(ImageConfiguration.empty);
    final listener = ImageStreamListener((ImageInfo info, bool synchronousCall) {
      final isLandscape = info.image.width > info.image.height;
      if (_isLandscape == isLandscape) return;
      if (synchronousCall) {
        _isLandscape = isLandscape;
      } else if (mounted) {
        setState(() => _isLandscape = isLandscape);
      }
    });
    _stream = stream;
    _listener = listener;
    stream.addListener(listener);
  }

  void _detachListener() {
    if (_stream != null && _listener != null) {
      _stream!.removeListener(_listener!);
    }
    _stream = null;
    _listener = null;
  }

  @override
  void dispose() {
    _detachListener();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLandscape == true) {
      return Stack(
        fit: StackFit.expand,
        children: [
          ImageFiltered(
            imageFilter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Transform.scale(
              scale: 1.2,
              child: Image(
                image: widget.imageProvider,
                fit: BoxFit.cover,
              ),
            ),
          ),
          ColoredBox(color: Colors.black.withValues(alpha: 0.25)),
          Image(
            image: widget.imageProvider,
            fit: BoxFit.contain,
          ),
        ],
      );
    }

    return Image(
      image: widget.imageProvider,
      fit: BoxFit.cover,
    );
  }
}
