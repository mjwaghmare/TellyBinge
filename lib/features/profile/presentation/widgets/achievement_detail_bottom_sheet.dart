import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/services/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_formats.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../domain/models/achievement.dart';
import '../../../../core/theme/app_radius.dart';

/// Shows one achievement: its badge, what it is for and how far along it is.
class AchievementDetailBottomSheet extends StatelessWidget {
  final Achievement achievement;

  const AchievementDetailBottomSheet({super.key, required this.achievement});

  static Future<void> show(BuildContext context, Achievement achievement) {
    return AppBottomSheet.show<void>(
      context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => AchievementDetailBottomSheet(achievement: achievement),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tier = achievement.tier;
    final isUnlocked = achievement.isUnlocked;
    final tierColor = _tierColor(context, tier, isUnlocked);
    final tierText = _tierTextColor(context, tier, isUnlocked);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppSheetHandle(),
            AppSpacing.gapH24,
            _BadgeEmblem(
              achievement: achievement,
              tierColor: tierColor,
              size: 100,
            ),
            AppSpacing.gapH16,
            if (tier != AchievementTier.none) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xxs,
                ),
                decoration: BoxDecoration(
                  color: tierColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  border: Border.all(color: tierText.withValues(alpha: 0.45)),
                ),
                child: Text(
                  '${tier.label.toUpperCase()} TIER'
                  '${achievement.isMaxTier ? ' (MAX)' : ''}',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.xxsBold.copyWith(
                    color: tierText,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
              AppSpacing.gapH12,
            ],
            Text(
              achievement.title,
              textAlign: TextAlign.center,
              style: AppTextStyles.lg.copyWith(
                color: context.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            AppSpacing.gapH8,
            Text(
              achievement.description,
              textAlign: TextAlign.center,
              style: AppTextStyles.sm.copyWith(
                color: context.textSecondary,
                height: 1.4,
              ),
            ),
            if (achievement.hasTiers) ...[
              AppSpacing.gapH24,
              _TierMilestoneStepper(achievement: achievement),
              AppSpacing.gapH16,
              _TierNextProgress(achievement: achievement),
            ] else if (!isUnlocked) ...[
              AppSpacing.gapH24,
              _AchievementProgress(achievement: achievement),
            ],
            if (isUnlocked && achievement.unlockedAt != null) ...[
              AppSpacing.gapH16,
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.verified_rounded, size: 14, color: tierText),
                  AppSpacing.gapW4,
                  Flexible(
                    child: Text(
                      'Unlocked ${DateFormats.full(achievement.unlockedAt!)}',
                      style: AppTextStyles.xs.copyWith(
                        color: context.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// The metal itself: badge, tints and outlines.
  static Color _tierColor(
    BuildContext context,
    AchievementTier tier,
    bool isUnlocked,
  ) {
    if (!isUnlocked) return AppColors.textTertiary;
    return switch (tier) {
      AchievementTier.none => context.primary,
      AchievementTier.bronze => AppColors.bronze,
      AchievementTier.silver => AppColors.silver,
      AchievementTier.gold => AppColors.gold,
      AchievementTier.diamond => AppColors.diamond,
    };
  }

  /// The same tier, readable as text or a small icon on the sheet.
  static Color _tierTextColor(
    BuildContext context,
    AchievementTier tier,
    bool isUnlocked,
  ) {
    if (!isUnlocked) return context.textSecondary;
    final isLight = context.isLight;
    return switch (tier) {
      AchievementTier.none => context.primary,
      AchievementTier.bronze =>
        isLight ? AppColors.lightBronzeText : AppColors.bronzeText,
      AchievementTier.silver =>
        isLight ? AppColors.lightSilverText : AppColors.silver,
      AchievementTier.gold =>
        isLight ? AppColors.lightGoldText : AppColors.gold,
      AchievementTier.diamond =>
        isLight ? AppColors.lightDiamondText : AppColors.diamond,
    };
  }
}

/// Displays the connected milestone progression track for multi-tier badges.
class _TierMilestoneStepper extends StatelessWidget {
  final Achievement achievement;

  const _TierMilestoneStepper({required this.achievement});

  @override
  Widget build(BuildContext context) {
    final isLight = context.isLight;
    final tiers = achievement.tierTargets;
    if (tiers == null || tiers.isEmpty) return const SizedBox.shrink();

    final entries = tiers.entries.toList();
    final currentVal = achievement.currentValue;

    Widget line(int index) => Expanded(
      child: Container(
        height: 2.5,
        // The line into tier [index]; none before the first or after the last.
        color: index <= 0 || index >= entries.length
            ? Colors.transparent
            : currentVal >= entries[index].value
            ? context.palette.accentText
            : context.palette.border,
      ),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < entries.length; i++)
          Expanded(
            child: _buildMilestone(
              context,
              entries[i],
              currentVal,
              isLight,
              before: line(i),
              after: line(i + 1),
            ),
          ),
      ],
    );
  }

  Widget _buildMilestone(
    BuildContext context,
    MapEntry<AchievementTier, int> entry,
    int currentVal,
    bool isLight, {
    required Widget before,
    required Widget after,
  }) {
    final tier = entry.key;
    final target = entry.value;
    final isReached = currentVal >= target;
    final isNext = achievement.nextTier == tier;
    final tierColor = AchievementDetailBottomSheet._tierColor(
      context,
      tier,
      true,
    );
    final tierText = AchievementDetailBottomSheet._tierTextColor(
      context,
      tier,
      true,
    );

    final Color nodeBg;
    final Color nodeBorder;
    final Widget nodeContent;

    if (isReached) {
      nodeBg = tierColor.withValues(alpha: isLight ? 0.16 : 0.26);
      nodeBorder = isLight ? tierText : tierColor;
      nodeContent = Icon(
        Icons.check_rounded,
        size: 13,
        color: isLight ? tierText : AppColors.textOnPrimary,
      );
    } else if (isNext) {
      nodeBg = context.primary.withValues(alpha: isLight ? 0.14 : 0.22);
      nodeBorder = context.primary;
      nodeContent = Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: context.primary,
        ),
      );
    } else {
      nodeBg = context.palette.surfaceElevated;
      nodeBorder = context.palette.border;
      nodeContent = Icon(
        Icons.lock_rounded,
        size: 10,
        color: context.textTertiary,
      );
    }

    final targetLabel = target >= 1000
        ? '${(target / 1000).toStringAsFixed(target % 1000 == 0 ? 0 : 1)}k'
        : '$target';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            before,
            Container(
              width: 24,
              height: 24,
              margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: nodeBg,
                border: Border.all(color: nodeBorder, width: 1.5),
              ),
              child: Center(child: nodeContent),
            ),
            after,
          ],
        ),
        const SizedBox(height: 4),
        _fit(
          tier.label,
          AppTextStyles.xxs.copyWith(
            fontWeight: isNext
                ? FontWeight.bold
                : (isReached ? FontWeight.w600 : FontWeight.normal),
            color: isReached
                ? (context.textPrimary)
                : (isNext
                    ? context.primary
                    : (context.textTertiary)),
          ),
        ),
        _fit(
          targetLabel,
          AppTextStyles.xxs.copyWith(
            fontWeight: FontWeight.w500,
            color: isReached
                ? (isLight ? tierText : AppColors.primaryLight)
                : (context.textTertiary),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  /// Four names share the row, so a long one shrinks rather than being cut.
  Widget _fit(String text, TextStyle style) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.micro),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(text, style: style),
    ),
  );
}

/// Renders the next tier milestone goal and progress indicator.
class _TierNextProgress extends StatelessWidget {
  final Achievement achievement;

  const _TierNextProgress({required this.achievement});

  @override
  Widget build(BuildContext context) {

    if (achievement.isMaxTier || achievement.nextTier == null) {
      final color = context.isLight
          ? AppColors.lightOnSuccessContainer
          : AppColors.success;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xxs),
        decoration: BoxDecoration(
          color: AppColors.success.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(
            color: AppColors.success.withValues(alpha: 0.35),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.stars_rounded, color: color, size: 15),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                'ALL TIERS COMPLETED',
                style: AppTextStyles.xxsBold.copyWith(
                  color: color,
                  letterSpacing: 0.6,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final nextTier = achievement.nextTier;
    final nextTarget = achievement.nextTierTarget ?? achievement.targetValue;
    final current = achievement.currentValue;
    final remaining = (nextTarget - current).clamp(0, nextTarget);
    final progress =
        nextTarget > 0 ? (current / nextTarget).clamp(0.0, 1.0) : 0.0;

    return _LabelledProgress(
      label: 'Next: ${nextTier?.label} ($current / $nextTarget)',
      remaining: remaining,
      value: progress,
    );
  }
}

/// Renders the progress bar and completed / remaining indicators for pending achievements.
class _AchievementProgress extends StatelessWidget {
  final Achievement achievement;

  const _AchievementProgress({required this.achievement});

  @override
  Widget build(BuildContext context) {
    final current = achievement.currentValue;
    final target = achievement.targetValue;
    final remaining = (target - current).clamp(0, target);

    return _LabelledProgress(
      label: '$current / $target completed',
      remaining: remaining,
      value: achievement.progress,
    );
  }
}

/// A progress bar under "how far" on the left and "how many left" on the
/// right, which wraps below when the text is large.
class _LabelledProgress extends StatelessWidget {
  final String label;
  final int remaining;
  final double value;

  const _LabelledProgress({
    required this.label,
    required this.remaining,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyles.xsMedium.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: AppSpacing.sm,
          children: [
            Text(label, style: style.copyWith(color: context.textSecondary)),
            Text(
              '$remaining remaining',
              style: style.copyWith(
                color: context.palette.accentText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        AppSpacing.gapH8,
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.full),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 6,
            backgroundColor: context.palette.border,
            valueColor: AlwaysStoppedAnimation<Color>(context.primary),
          ),
        ),
      ],
    );
  }
}

/// Renders the circular badge emblem with custom artwork, tier styling,
/// and a realistic 3D coin flip (3D perspective pitch tilt, dual-face metal back,
/// dynamic specular lighting, and metallic gleam shimmer).
class _BadgeEmblem extends StatefulWidget {
  final Achievement achievement;
  final Color tierColor;
  final double size;

  const _BadgeEmblem({
    required this.achievement,
    required this.tierColor,
    required this.size,
  });

  @override
  State<_BadgeEmblem> createState() => _BadgeEmblemState();
}

class _BadgeEmblemState extends State<_BadgeEmblem>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnim;
  late Animation<double> _flipAnim;
  late Animation<double> _shimmerAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );

    _scaleAnim = Tween<double>(begin: 0.65, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.85, curve: Curves.easeOutBack),
      ),
    );

    _flipAnim = Tween<double>(begin: math.pi * 2, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.82, curve: Curves.easeOutCubic),
      ),
    );

    _shimmerAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.65, 1.0, curve: Curves.easeInOut),
      ),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapSpin() {
    if (_controller.isAnimating || AppMotion.isReducedMotion(context)) return;
    AppHaptics.lightImpact();
    _controller.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final achievement = widget.achievement;
    final primaryTierColor = widget.tierColor;

    return RepaintBoundary(
      child: GestureDetector(
        onTap: _onTapSpin,
        behavior: HitTestBehavior.opaque,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final isReduced = AppMotion.isReducedMotion(context);
            final flipVal = isReduced ? 0.0 : _flipAnim.value;
            final scaleVal = isReduced ? 1.0 : _scaleAnim.value;
            final shimmerVal = isReduced ? 0.0 : _shimmerAnim.value;

            final cosVal = math.cos(flipVal);
            final isFront = cosVal >= 0;
            // Shading intensity: darkest when edge-on (cosVal ~ 0)
            final edgeDarkness = (1.0 - cosVal.abs()).clamp(0.0, 1.0);
            // 3D edge thickness offset in pixels
            final edgeOffset = math.sin(flipVal) * 3.5;

            return Transform.scale(
              scale: scaleVal,
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0018) // realistic camera perspective
                  ..rotateX(-0.14) // pitch tilt down so circular disc shows 3D elliptical depth
                  ..rotateY(flipVal), // 3D spin
                child: SizedBox(
                  width: size,
                  height: size,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // 3D Coin Rim / Thickness (shows when medal is turned in 3D)
                      if (edgeOffset.abs() > 0.4)
                        Transform.translate(
                          offset: Offset(edgeOffset, 0),
                          child: Container(
                            width: size,
                            height: size,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: primaryTierColor.withValues(alpha: 0.5),
                              border: Border.all(
                                color: Colors.black.withValues(alpha: 0.3),
                                width: 2,
                              ),
                            ),
                          ),
                        ),

                      // Front and Back faces of the medal (Opacity maintains Image in tree)
                      ClipOval(
                        child: Stack(
                          children: [
                            // Back face (brushed metallic engraved medal back)
                            Opacity(
                              opacity: isFront ? 0.0 : 1.0,
                              child: _buildBackFace(
                                context,
                                size,
                                primaryTierColor,
                              ),
                            ),

                            // Front face (badge artwork)
                            Opacity(
                              opacity: isFront ? 1.0 : 0.0,
                              child: _buildFrontFace(context, size),
                            ),

                            // Dynamic 3D lighting shadow based on rotation angle
                            if (edgeDarkness > 0.05)
                              Positioned.fill(
                                child: Container(
                                  color: Colors.black.withValues(
                                    alpha: edgeDarkness * 0.45,
                                  ),
                                ),
                              ),

                            // Metallic gleam sweep when front face settles
                            if (isFront &&
                                achievement.isUnlocked &&
                                shimmerVal > 0.0 &&
                                shimmerVal < 1.0)
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: Transform.rotate(
                                    angle: -math.pi / 4,
                                    child: Transform.translate(
                                      offset: Offset(
                                        -size + (shimmerVal * size * 2.5),
                                        0,
                                      ),
                                      child: Container(
                                        width: size * 0.45,
                                        height: size * 2.2,
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              Colors.white.withValues(alpha: 0.0),
                                              Colors.white.withValues(alpha: 0.45),
                                              Colors.white.withValues(alpha: 0.0),
                                            ],
                                            stops: const [0.0, 0.5, 1.0],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),

                      // Locked badge overlay indicator
                      if (!achievement.isUnlocked && isFront)
                        Container(
                          width: size * 0.38,
                          height: size * 0.38,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black.withValues(alpha: 0.65),
                            border: Border.all(
                              color: AppColors.borderDark,
                              width: 1.5,
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.lock_rounded,
                              color: AppColors.textOnPrimary,
                              size: 16,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildFrontFace(BuildContext context, double size) {
    final achievement = widget.achievement;

    final imageContent = Image.asset(
      achievement.assetPath,
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => Container(
        width: size,
        height: size,
        color: context.palette.surfaceInset,
        child: Icon(
          achievement.icon,
          size: size * 0.4,
          color: widget.tierColor,
        ),
      ),
    );

    if (achievement.isUnlocked) {
      return imageContent;
    }

    return ColorFiltered(
      colorFilter: const ColorFilter.matrix(<double>[
        0.2126, 0.7152, 0.0722, 0, 0,
        0.2126, 0.7152, 0.0722, 0, 0,
        0.2126, 0.7152, 0.0722, 0, 0,
        0,      0,      0,      0.4, 0,
      ]),
      child: imageContent,
    );
  }

  Widget _buildBackFace(
    BuildContext context,
    double size,
    Color tierColor,
  ) {
    return Transform.flip(
      flipX: true,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              tierColor.withValues(alpha: 0.85),
              tierColor.withValues(alpha: 0.4),
              Colors.black87,
            ],
            stops: const [0.3, 0.75, 1.0],
          ),
          border: Border.all(
            color: tierColor.withValues(alpha: 0.6),
            width: 3.0,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Inner concentric engraved medal ring
            Container(
              width: size * 0.75,
              height: size * 0.75,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.25),
                  width: 1.5,
                ),
              ),
            ),
            // Embossed star emblem on the back
            Icon(
              Icons.stars_rounded,
              size: size * 0.38,
              color: Colors.white.withValues(alpha: 0.65),
            ),
          ],
        ),
      ),
    );
  }
}
