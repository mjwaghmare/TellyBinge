import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_storage_keys.dart';
import '../../../../core/services/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../profile/presentation/cubit/settings_cubit.dart';
import '../../data/onboarding_storage.dart';

/// Single poster item for the genre matching collage.
class MatchingPosterItem {
  final String assetPath;
  final String title;
  final String genre;

  const MatchingPosterItem({
    required this.assetPath,
    required this.title,
    required this.genre,
  });
}

/// One well-known title per genre offered on the genre picker.
const List<MatchingPosterItem> kMatchingPosters = [
  // Row 1
  MatchingPosterItem(
    assetPath: 'assets/images/posters/brooklyn_nine_nine.webp',
    title: 'Brooklyn Nine-Nine',
    genre: 'Comedy',
  ),
  MatchingPosterItem(
    assetPath: 'assets/images/posters/crash_landing_on_you.webp',
    title: 'Crash Landing on You',
    genre: 'Romance',
  ),
  MatchingPosterItem(
    assetPath: 'assets/images/posters/the_shawshank_redemption.webp',
    title: 'The Shawshank Redemption',
    genre: 'Drama',
  ),
  MatchingPosterItem(
    assetPath: 'assets/images/posters/the_crown.webp',
    title: 'The Crown',
    genre: 'History',
  ),

  // Row 2
  MatchingPosterItem(
    assetPath: 'assets/images/posters/breaking_bad.webp',
    title: 'Breaking Bad',
    genre: 'Crime',
  ),
  MatchingPosterItem(
    assetPath: 'assets/images/posters/the_conjuring.webp',
    title: 'The Conjuring',
    genre: 'Horror',
  ),
  MatchingPosterItem(
    assetPath: 'assets/images/posters/masterchef_australia.webp',
    title: 'MasterChef Australia',
    genre: 'Reality',
  ),
  MatchingPosterItem(
    assetPath: 'assets/images/posters/john_wick_chapter_4.webp',
    title: 'John Wick: Chapter 4',
    genre: 'Action',
  ),

  // Row 3
  MatchingPosterItem(
    assetPath: 'assets/images/posters/avatar.webp',
    title: 'Avatar',
    genre: 'Adventure',
  ),
  MatchingPosterItem(
    assetPath: 'assets/images/posters/coco.webp',
    title: 'Coco',
    genre: 'Family',
  ),
  MatchingPosterItem(
    assetPath: 'assets/images/posters/the_mandalorian.webp',
    title: 'The Mandalorian',
    genre: 'Sci-Fi',
  ),
  MatchingPosterItem(
    assetPath: 'assets/images/posters/squid_game.webp',
    title: 'Squid Game',
    genre: 'Thriller',
  ),
];

/// Normalizes raw or legacy genre names (e.g. 'Science Fiction' -> 'Sci-Fi') to match [kMatchingPosters].
String normalizePosterGenre(String raw) {
  final clean = raw.trim().toLowerCase();
  if (clean == 'science fiction' || clean == 'sci fi') return 'Sci-Fi';
  for (final poster in kMatchingPosters) {
    if (poster.genre.toLowerCase() == clean) return poster.genre;
  }
  return raw;
}

/// Helper to toggle a poster index in synchronized [selectedIndices] and [selectedGenres] sets.
void togglePosterSelection({
  required int index,
  required Set<int> selectedIndices,
  required Set<String> selectedGenres,
  bool allowEmpty = true,
}) {
  final item = kMatchingPosters[index];
  if (selectedIndices.contains(index)) {
    if (allowEmpty || selectedGenres.length > 1) {
      selectedIndices.remove(index);
      selectedGenres.remove(item.genre);
    }
  } else {
    selectedIndices.add(index);
    selectedGenres.add(item.genre);
  }
}

/// Saves the genres picked during onboarding. With none picked nothing is
/// saved, so Explore can still offer the choice instead of acting as if one
/// had been made:
/// 1. Dispatches to [SettingsCubit]
/// 2. Persists to [OnboardingStorage]
/// 3. Marks [AppStorageKeys.pendingOnboardingGenresSync] as true for auth sync
Future<void> saveOnboardingGenres({
  required BuildContext context,
  required Set<String> selectedGenres,
}) async {
  if (selectedGenres.isEmpty) return;
  final genresToSave = selectedGenres.toList();

  final settingsCubit = context.read<SettingsCubit>();
  final prefs = context.read<SharedPreferences>();

  await settingsCubit.setPreferredGenres(genresToSave);
  await OnboardingStorage(prefs).savePreferredGenres(genresToSave);
  await prefs.setBool(AppStorageKeys.pendingOnboardingGenresSync, true);
}

/// The genres offered during onboarding, two rows of four, as indices into
/// [kMatchingPosters]. Preferred genres in Settings offers all of them.
const List<int> kOnboardingPosters = [
  0, 1, 2, 7, // Comedy, Romance, Drama, Action
  4, 5, 10, 11, // Crime, Horror, Sci-Fi, Thriller
];

/// Slightly fanned rows of genre posters, four to a row.
class GenrePosterCollage extends StatelessWidget {
  const GenrePosterCollage({
    super.key,
    required this.selectedIndices,
    required this.onToggle,
    this.posterIndices,
    this.maxScale = 1.15,
  });

  static const int _columns = 4;

  /// Card centre and tilt for each column, at [referenceWidth].
  static const List<double> _columnX = [50.0, 143.0, 237.0, 330.0];
  static const List<double> _columnTilt = [-0.025, -0.008, 0.008, 0.025];

  /// The outer cards of a row sit slightly lower than the inner ones.
  static const List<double> _columnY = [62.0, 60.0, 60.0, 62.0];
  static const double _rowStep = 119.0;
  static const double _singleRowHeight = 124.0;

  final Set<int> selectedIndices;
  final ValueChanged<int> onToggle;

  /// Which of [kMatchingPosters] to show, in order. All of them when null.
  final List<int>? posterIndices;
  final double maxScale;

  static const double referenceWidth = 380.0;

  @override
  Widget build(BuildContext context) {
    final posters = posterIndices ??
        [for (var i = 0; i < kMatchingPosters.length; i++) i];
    final rowCount = (posters.length / _columns).ceil();
    final referenceHeight = _singleRowHeight + _rowStep * (rowCount - 1);

    return LayoutBuilder(
      builder: (context, box) {
        final scaleX = box.maxWidth / referenceWidth;
        final scaleY = box.maxHeight.isFinite
            ? box.maxHeight / referenceHeight
            : scaleX;
        final scale = math.min(scaleX, scaleY).clamp(0.4, maxScale);
        final collageWidth = referenceWidth * scale;
        final collageHeight = referenceHeight * scale;

        final cardWidth = 92.0 * scale;
        final cardHeight = cardWidth * 1.25;

        final paintOrder = [for (var i = 0; i < posters.length; i++) i]
          ..sort((a, b) {
            final rowA = a ~/ _columns;
            final rowB = b ~/ _columns;
            // Always keep upper rows painted in front of lower rows so genre badges are never occluded
            if (rowA != rowB) {
              return rowB.compareTo(rowA);
            }
            // Within the same row, bring selected card forward so its glow/border is unobstructed
            final aSel = selectedIndices.contains(posters[a]);
            final bSel = selectedIndices.contains(posters[b]);
            if (aSel != bSel) {
              return aSel ? 1 : -1;
            }
            return a.compareTo(b);
          });

        return Center(
          child: SizedBox(
            width: collageWidth,
            height: collageHeight,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (final slot in paintOrder)
                  _buildPosterCard(
                    index: posters[slot],
                    slot: slot,
                    cardWidth: cardWidth,
                    cardHeight: cardHeight,
                    scale: scale,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPosterCard({
    required int index,
    required int slot,
    required double cardWidth,
    required double cardHeight,
    required double scale,
  }) {
    final column = slot % _columns;
    final centerY = _columnY[column] + _rowStep * (slot ~/ _columns);
    final item = kMatchingPosters[index];
    final isSelected = selectedIndices.contains(index);

    final left = (_columnX[column] * scale) - (cardWidth / 2.0);
    final top = (centerY * scale) - (cardHeight / 2.0);

    return Positioned(
      key: ValueKey(index),
      left: left,
      top: top,
      width: cardWidth,
      height: cardHeight,
      child: Transform.rotate(
        angle: _columnTilt[column],
        child: GestureDetector(
          onTap: () {
            unawaited(AppHaptics.selectionClick());
            onToggle(index);
          },
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12.0 * scale),
              border: Border.all(
                color: isSelected ? AppColors.primary : Colors.transparent,
                width: 2.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.65),
                  blurRadius: 7.0 * scale,
                  offset: Offset(0, 2.5 * scale),
                ),
                if (isSelected)
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.55),
                    blurRadius: 10.0 * scale,
                    spreadRadius: 2.0 * scale,
                  ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10.0 * scale),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    item.assetPath,
                    fit: BoxFit.cover,
                  ),
                  // Dark gradient scrim at the bottom of the card for the genre badge
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    height: 38.0 * scale,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.85),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Genre name badge
                  Positioned(
                    bottom: 4.0 * scale,
                    left: 2.0 * scale,
                    right: 2.0 * scale,
                    child: Text(
                      item.genre,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9.5 * scale,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                        shadows: const [
                          Shadow(
                            color: Colors.black,
                            blurRadius: 4.0,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (isSelected)
                    Positioned(
                      top: 4.0 * scale,
                      right: 4.0 * scale,
                      child: Container(
                        width: 17.0 * scale,
                        height: 17.0 * scale,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primary,
                        ),
                        child: Center(
                          child: Icon(
                            Icons.check_rounded,
                            color: AppColors.darkBackground,
                            size: 12.0 * scale,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
