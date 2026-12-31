import 'dart:async';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../services/app_haptics.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../theme/status_colors.dart';
import 'status_badge.dart';

/// The list-view card of the Shows and Movies tabs, shaped like a ticket:
/// poster, details, and a stub behind a dashed tear line with a notch at
/// each end.
///
/// The stub holds the one fact that matters in that list (episode, running
/// time, days left) and the watched check. Set [isTearing] while something is
/// being marked watched: a rip runs down the dashed line, felt as light ticks,
/// then the stub snaps off with a firmer bump. When cleared, the next stub
/// slides in. With [swipe] the rip follows the finger first.
/// The card grows with the system font size instead of clipping.
class TicketCard extends StatefulWidget {
  const TicketCard({
    super.key,
    required this.imageUrl,
    required this.title,
    this.titleStyle,
    required this.lines,
    required this.stub,
    this.fallbackIcon = Icons.movie_outlined,
    this.badgeLabel,
    this.dimPoster = false,
    this.isTearing = false,
    this.isLoading = false,
    this.swipe,
    this.onTap,
  });

  static const double minHeight = 90;
  static const double posterWidth = 72;
  static const double stubWidth = 78;

  /// With large system fonts the poster gives up width and the text may use
  /// an extra line, so titles stay readable.
  static const double largeTextPosterWidth = 56;

  static double _textScaleOf(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(16) / 16;

  static bool _isLargeText(BuildContext context) => _textScaleOf(context) > 1.3;

  /// How long the stub takes to tear off. Wait this long before saving, so
  /// the card doesn't leave the list halfway through.
  static const Duration tearDuration = Duration(milliseconds: 800);

  /// One sweep of the shimmer across the card. Show [isLoading] at least this
  /// long, or it is over before it is seen.
  static const Duration shimmerDuration = Duration(milliseconds: 600);

  static const double _ripStart = 0.28;
  static const double _ripEnd = 0.68;

  /// Where in the tear a swipe has brought it; the stub never snaps off
  /// before the finger lets go.
  static double _tearAt(double swipe) =>
      swipe <= 0 ? 0 : _ripStart + (_ripEnd - 0.01 - _ripStart) * swipe;

  /// How long the rest of the tear takes when a swipe already did part of it.
  static Duration tearTimeFrom(double swipe) =>
      tearDuration * (1 - _tearAt(swipe));

  /// A network image, or an `assets/` path for a bundled poster.
  final String imageUrl;
  final String title;

  /// Optional override for the title style; defaults to [AppTextStyles.smBold].
  final TextStyle? titleStyle;

  /// What goes under the title, usually one or two [TicketLine]s.
  final List<Widget> lines;
  final Widget stub;
  final IconData fallbackIcon;

  /// The single badge on the poster (e.g. "Premiere", "New"); null for none.
  final String? badgeLabel;

  /// Fades the artwork, never the text, to mark the item as watched.
  final bool dimPoster;
  final bool isTearing;

  /// The stub is gone and the mark is being saved: the full ticket, stub
  /// included, shimmers until this is cleared. Use [TicketCheckBone] for the
  /// check meanwhile.
  final bool isLoading;

  /// How far a swipe has come towards marking this watched, 0 to 1. The rip
  /// follows it, and closes again if the swipe is let go early.
  final ValueListenable<double>? swipe;
  final VoidCallback? onTap;

  @override
  State<TicketCard> createState() => _TicketCardState();
}

class _TicketCardState extends State<TicketCard> with TickerProviderStateMixin {
  late final AnimationController _tear;
  late final AnimationController _return;

  /// Whether [_return] brings in a whole stub, or only what is printed on it.
  bool _returnsStub = true;

  /// How far down the dashed line the rip has come.
  late final CurvedAnimation _rip;

  /// The stub dropping away. Starts gently while the rip finishes, so the two
  /// run into one movement.
  late final CurvedAnimation _fall;

  /// Points of [_tear] where a light tick is felt; the snap comes
  /// when the rip is complete.
  static const List<double> _tickPoints = [0.32, 0.44, 0.56];
  int _hapticsPlayed = 0;

  @override
  void initState() {
    super.initState();
    _tear = AnimationController(
      vsync: this,
      duration: TicketCard.tearDuration,
    );
    _return = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
      value: 1,
    );
    // Holds still first, so the check is seen turning green.
    _rip = CurvedAnimation(
      parent: _tear,
      curve: const Interval(
        TicketCard._ripStart,
        TicketCard._ripEnd,
        curve: Curves.easeInOut,
      ),
    );
    _fall = CurvedAnimation(
      parent: _tear,
      curve: const Interval(0.58, 1, curve: Curves.easeInCubic),
    );
    _tear.addListener(_playHaptics);
    widget.swipe?.addListener(_followSwipe);
    if (widget.isTearing) _tear.forward();
  }

  void _followSwipe() {
    if (widget.isTearing || widget.isLoading) return;
    _tear.value = TicketCard._tearAt(widget.swipe!.value);
  }

  /// Vibration follows the rip. With reduced motion there is no rip to
  /// follow, so only the final bump is felt.
  void _playHaptics() {
    final t = _tear.value;
    // A swipe going back can rip again, with some slack so a finger resting
    // on one spot doesn't buzz.
    while (_hapticsPlayed > 0 &&
        _hapticsPlayed <= _tickPoints.length &&
        t < _tickPoints[_hapticsPlayed - 1] - 0.04) {
      _hapticsPlayed--;
    }
    if (_hapticsPlayed > _tickPoints.length) return;
    if (t >= TicketCard._ripEnd) {
      _hapticsPlayed = _tickPoints.length + 1;
      unawaited(AppHaptics.mediumImpact());
    } else if (_hapticsPlayed < _tickPoints.length &&
        t >= _tickPoints[_hapticsPlayed]) {
      _hapticsPlayed++;
      if (!AppMotion.isReducedMotion(context)) {
        unawaited(AppHaptics.selectionClick());
      }
    }
  }

  @override
  void didUpdateWidget(TicketCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.swipe != oldWidget.swipe) {
      oldWidget.swipe?.removeListener(_followSwipe);
      widget.swipe?.addListener(_followSwipe);
    }
    if (widget.isTearing && !oldWidget.isTearing) {
      // Goes on from where a swipe left it.
      _tear.forward();
    } else if (oldWidget.isTearing && !widget.isTearing) {
      // While loading the torn card stays as it is, under the shimmering
      // ticket that fades in over it.
      if (!widget.isLoading) {
        _hapticsPlayed = 0;
        _tear.value = 0;
        _returnsStub = true;
        _return.forward(from: 0);
      }
    } else if (oldWidget.isLoading && !widget.isLoading) {
      _hapticsPlayed = 0;
      _tear.value = 0;
      _returnsStub = false;
      _return.forward(from: 0);
    }
  }

  @override
  void dispose() {
    widget.swipe?.removeListener(_followSwipe);
    _rip.dispose();
    _fall.dispose();
    _tear.dispose();
    _return.dispose();
    super.dispose();
  }

  Widget _poster(BuildContext context) {
    final placeholder = Container(
      color: context.palette.surfaceElevated,
      alignment: Alignment.center,
      child: Skeleton.ignore(
        child: Icon(widget.fallbackIcon, color: context.textTertiary),
      ),
    );
    final url = widget.imageUrl;
    if (url.isEmpty) return placeholder;
    if (url.startsWith('assets/')) {
      return Image.asset(
        url,
        fit: BoxFit.cover,
        cacheWidth: 300,
        errorBuilder: (_, _, _) => placeholder,
      );
    }
    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      memCacheWidth: 300,
      errorWidget: (_, _, _) => placeholder,
      placeholder: (_, _) => placeholder,
    );
  }

  Widget _details(BuildContext context) {
    final largeText = TicketCard._isLargeText(context);
    final posterWidth = largeText
        ? TicketCard.largeTextPosterWidth
        : TicketCard.posterWidth;

    return Stack(
      fit: StackFit.passthrough,
      children: [
        // Fills the card's full height, whatever the text needs.
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: posterWidth,
          child: Opacity(
            opacity: widget.dimPoster ? 0.6 : 1.0,
            child: _poster(context),
          ),
        ),
        if (widget.badgeLabel != null)
          Positioned(
            left: AppSpacing.xxs,
            top: AppSpacing.xxs,
            width: posterWidth - AppSpacing.xs,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.topLeft,
              child: StatusBadge(
                label: widget.badgeLabel!,
                tone: StatusTone.airing,
                variant: StatusBadgeVariant.solid,
              ),
            ),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            posterWidth + AppSpacing.sm,
            AppSpacing.xs,
            AppSpacing.sm,
            AppSpacing.xs,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                widget.title,
                maxLines: largeText ? 3 : 2,
                overflow: TextOverflow.ellipsis,
                style: (widget.titleStyle ?? AppTextStyles.smBold).copyWith(
                  color: context.textPrimary,
                  height: 1.25,
                ),
              ),
              // The next episode's details arrive together with its stub.
              _slideIn(
                distance: 24,
                enabled: !widget.isLoading,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final line in widget.lines)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xxs),
                        child: line,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Moves [child] in from the right while [_return] runs.
  Widget _slideIn({
    required double distance,
    required Widget child,
    bool enabled = true,
  }) {
    final reduced = AppMotion.isReducedMotion(context);
    return AnimatedBuilder(
      animation: _return,
      child: child,
      builder: (context, child) {
        final t = enabled
            ? Curves.easeOutCubic.transform(_return.value)
            : 1.0;
        return Transform.translate(
          offset: Offset(reduced ? 0 : distance * (1 - t), 0),
          child: Opacity(opacity: t, child: child),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Wider with large system fonts, but never so wide it squeezes the title.
    final stubWidth =
        TicketCard.stubWidth *
        TicketCard._textScaleOf(context).clamp(1.0, 1.35);
    final reduced = AppMotion.isReducedMotion(context);
    // The shimmering ticket is whole, whatever the card under it looks like.
    final loading = widget.isLoading;
    final Animation<double> tearRip = loading ? kAlwaysDismissedAnimation : _rip;
    final Animation<double> tearFall = loading
        ? kAlwaysDismissedAnimation
        : _fall;
    final ripped = reduced ? kAlwaysDismissedAnimation : tearRip;

    final stub = CustomPaint(
      foregroundPainter: _TearLinePainter(
        context.textTertiary.withValues(alpha: 0.55),
        ripped,
      ),
      child: _TicketPiece(
        side: _TicketSide.stub,
        ripped: ripped,
        // Grey on the stub's own grey would hide its shimmer.
        color: widget.isLoading
            ? Theme.of(context).cardColor
            : context.palette.surfaceElevated,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Center(
            child: _slideIn(
              distance: 24,
              enabled: !_returnsStub && !loading,
              child: widget.stub,
            ),
          ),
        ),
      ),
    );

    final card = Padding(
      padding: AppSpacing.cardMargin,
      child: GestureDetector(
        onTap: widget.onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: TicketCard.minHeight),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _TicketPiece(
                    side: _TicketSide.details,
                    ripped: ripped,
                    color: Theme.of(context).cardColor,
                    child: _details(context),
                  ),
                ),
                SizedBox(
                  width: stubWidth,
                  child: IgnorePointer(
                    ignoring: widget.isTearing || widget.isLoading,
                    child: AnimatedBuilder(
                      animation: _tear,
                      child: _slideIn(
                        distance: 56,
                        enabled: _returnsStub && !loading,
                        child: stub,
                      ),
                      builder: (context, child) {
                        // Reduced motion: the stub fades, nothing moves.
                        if (reduced) {
                          return Opacity(
                            opacity: 1 - tearRip.value,
                            child: child,
                          );
                        }
                        final rip = tearRip.value;
                        final fall = tearFall.value;
                        // Hinged at the bottom, the stub leans away as the
                        // rip opens from the top, then drops.
                        return Transform(
                          alignment: Alignment.bottomLeft,
                          transform: Matrix4.translationValues(
                            4 * rip + 28 * fall,
                            26 * fall,
                            0,
                          )..rotateZ(0.09 * rip + 0.3 * fall),
                          child: Opacity(
                            opacity: 1 - fall,
                            child: child,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    // A list that is itself loading already draws its cards as a skeleton.
    if (Skeletonizer.maybeOf(context)?.enabled ?? false) return card;
    return Skeletonizer(
      enabled: widget.isLoading,
      enableSwitchAnimation: true,
      switchAnimationConfig: const SwitchAnimationConfig(
        duration: AppMotion.normal,
        switchInCurve: Curves.easeInOut,
        // The old look stays solid underneath until the new one covers it, so
        // the card never turns see-through in between.
        switchOutCurve: Threshold(0.01),
      ),
      // The default sweep is slow, faint and starts part-way across: in the
      // moment this is on screen it would look like a blank card. Here the
      // band starts just left of the card and crosses all of it once.
      effect: ShimmerEffect.raw(
        colors: [
          for (final alpha in const [0.3, 0.06, 0.3])
            context.textTertiary.withValues(alpha: alpha),
        ],
        stops: const [0.3, 0.65, 1],
        begin: const Alignment(-3, -0.3),
        end: const Alignment(-1, 0.3),
        lowerBound: 0,
        upperBound: 1.7,
        duration: TicketCard.shimmerDuration,
      ),
      child: card,
    );
  }
}

/// One line of small text under a ticket's title.
class TicketLine extends StatelessWidget {
  const TicketLine(this.text, {super.key, this.strong = false});

  final String text;

  /// Primary colour and semi-bold, for the fact worth noticing.
  final bool strong;

  static TextStyle style(BuildContext context, {bool strong = false}) => strong
      ? AppTextStyles.xs.copyWith(
          color: context.textPrimary,
          fontWeight: FontWeight.w600,
        )
      : AppTextStyles.xs.copyWith(color: context.textSecondary);

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: TicketCard._isLargeText(context) ? 2 : 1,
    overflow: TextOverflow.ellipsis,
    style: style(context, strong: strong),
  );
}

/// Stub content: a small [label] over a [value], with the check below.
class TicketStubFact extends StatelessWidget {
  const TicketStubFact({
    super.key,
    this.label = '',
    this.value = '',
    this.semanticsLabel,
    this.compact = false,
    this.action,
  });

  /// Splits an episode code such as "S03 | E02" over the two lines.
  factory TicketStubFact.episode(
    String code, {
    Key? key,
    bool compact = false,
    Widget? action,
  }) {
    final parts = code.split('|').map((p) => p.trim()).toList();
    if (parts.length != 2) {
      return TicketStubFact(
        key: key,
        value: code,
        compact: compact,
        action: action,
      );
    }
    int? number(String part) =>
        part.length > 1 ? int.tryParse(part.substring(1)) : null;
    final season = number(parts[0]), episode = number(parts[1]);
    return TicketStubFact(
      key: key,
      label: parts[0],
      value: parts[1],
      compact: compact,
      semanticsLabel: season == null || episode == null
          ? null
          : 'Season $season episode $episode',
      action: action,
    );
  }

  final String label;
  final String value;
  final String? semanticsLabel;

  /// Smaller text, for wider facts such as a movie's runtime.
  final bool compact;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (value.isNotEmpty)
          Semantics(
            label: semanticsLabel,
            excludeSemantics: semanticsLabel != null,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (label.isNotEmpty)
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: AppTextStyles.xxsBold.copyWith(
                        color: context.textSecondary,
                        letterSpacing: compact ? 0.3 : 1.0,
                      ),
                    ),
                  ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    style: (compact ? AppTextStyles.xs : AppTextStyles.sm)
                        .copyWith(
                      color: context.textPrimary,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ?action,
      ],
    );
  }
}

/// Stands in for the check while its card shimmers; same size as the button.
class TicketCheckBone extends StatelessWidget {
  const TicketCheckBone({super.key});

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 48,
    child: Center(
      child: Skeleton.leaf(
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: context.textTertiary,
          ),
        ),
      ),
    ),
  );
}

/// Stub content for Upcoming: days left in large numbers, or "TBA".
class TicketStubCountdown extends StatelessWidget {
  const TicketStubCountdown({
    super.key,
    required this.daysLeft,
    this.verb = 'Airs',
  });

  /// Null when no date is announced.
  final int? daysLeft;

  /// Starts the spoken label: "Airs in 6 days", "Releases in 6 days".
  final String verb;

  @override
  Widget build(BuildContext context) {
    final days = daysLeft;
    return Semantics(
      label: days == null
          ? 'Date not announced'
          : '$verb in $days ${days == 1 ? 'day' : 'days'}',
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              days == null ? 'TBA' : '$days',
              style: (days == null ? AppTextStyles.lg : AppTextStyles.xxl)
                  .copyWith(
                    color: context.textPrimary,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
            ),
            if (days != null)
              Text(
                days == 1 ? 'DAY' : 'DAYS',
                style: AppTextStyles.xxsBold.copyWith(
                  color: context.textSecondary,
                  letterSpacing: 1.0,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A poster as a numbered ticket: [rank] on a slim stub, a tear line, then
/// [child]. Same paper as [TicketCard], but it never tears.
class RankTicket extends StatelessWidget {
  const RankTicket({super.key, required this.rank, required this.child})
    : assert(rank >= 1 && rank <= 5);

  /// 1 to 5: the numerals that [_RankPainter] can draw.
  final int rank;
  final Widget child;

  static const double stubWidth = 40;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: stubWidth,
          child: _TicketPiece(
            side: _TicketSide.details,
            ripped: kAlwaysDismissedAnimation,
            color: context.palette.surfaceElevated,
            // Nothing to read out here: callers give the whole ticket a label
            // such as "Rank 1, Dune".
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 14),
              child: Skeletonizer.maybeOf(context)?.enabled ?? false
                  ? null
                  : CustomPaint(
                      painter: _RankPainter(rank, context.textPrimary),
                    ),
            ),
          ),
        ),
        Expanded(
          child: CustomPaint(
            foregroundPainter: _TearLinePainter(
              context.textTertiary.withValues(alpha: 0.55),
              kAlwaysDismissedAnimation,
            ),
            child: _TicketPiece(
              side: _TicketSide.stub,
              ripped: kAlwaysDismissedAnimation,
              color: context.palette.surfaceElevated,
              child: child,
            ),
          ),
        ),
      ],
    );
  }
}

/// Tall, narrow numerals that fill the stub from top to bottom. Drawn, because
/// stretching the app's font that far makes its strokes uneven.
class _RankPainter extends CustomPainter {
  const _RankPainter(this.rank, this.color);

  final int rank;
  final Color color;

  static const double _stroke = 7;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // The middle of the stroke along each edge, and the round ends' radius.
    const left = _stroke / 2;
    const top = _stroke / 2;
    final right = w - left;
    final bottom = h - top;
    final r = (right - left) / 2;
    final arc = Radius.circular(r);
    final tail = h * 0.04;

    final path = Path();
    switch (rank) {
      case 1:
        path
          ..moveTo(w * 0.12, top + w * 0.42)
          ..lineTo(w * 0.62, top + 1)
          ..lineTo(w * 0.62, h);
      case 2:
        path
          ..moveTo(left, top + r + tail)
          ..lineTo(left, top + r)
          ..arcToPoint(Offset(right, top + r), radius: arc)
          ..lineTo(right, h * 0.36)
          ..cubicTo(right, h * 0.56, left, h * 0.66, left, bottom)
          ..lineTo(w, bottom);
      case 3:
        final middle = h * 0.47;
        path
          ..moveTo(left, top + r + tail)
          ..lineTo(left, top + r)
          ..arcToPoint(Offset(right, top + r), radius: arc)
          ..lineTo(right, middle - r)
          ..arcToPoint(Offset(right - r, middle), radius: arc)
          ..lineTo(w * 0.36, middle)
          ..moveTo(right - r, middle)
          ..arcToPoint(Offset(right, middle + r), radius: arc)
          ..lineTo(right, bottom - r)
          ..arcToPoint(Offset(left, bottom - r), radius: arc)
          ..lineTo(left, bottom - r - tail);
      case 4:
        path
          ..moveTo(w * 0.72, h)
          ..lineTo(w * 0.72, top)
          ..lineTo(w * 0.6, top)
          ..lineTo(left, h * 0.7)
          ..lineTo(w, h * 0.7);
      case 5:
        final bowl = h * 0.38;
        path
          ..moveTo(w, top)
          ..lineTo(left, top)
          ..lineTo(left, h * 0.45)
          ..moveTo(left, bowl + r)
          ..arcToPoint(Offset(right, bowl + r), radius: arc)
          ..lineTo(right, bottom - r)
          ..arcToPoint(Offset(left, bottom - r), radius: arc)
          ..lineTo(left, bottom - r - tail);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = _stroke,
    );
  }

  @override
  bool shouldRepaint(_RankPainter oldDelegate) =>
      oldDelegate.rank != rank || oldDelegate.color != color;
}

enum _TicketSide { details, stub }

/// Half of a ticket: rounded outer corners, quarter-circle notches where it
/// meets the other half. Outlined, because the card and the page are too close
/// in colour, in light and dark alike, to show the shape on their own.
class _TicketPiece extends StatelessWidget {
  const _TicketPiece({
    required this.side,
    required this.ripped,
    required this.color,
    required this.child,
  });

  final _TicketSide side;
  final Animation<double> ripped;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final clipped = ClipPath(
      clipper: _TicketClipper(side, ripped),
      child: ColoredBox(color: color, child: child),
    );
    return CustomPaint(
      foregroundPainter: _OutlinePainter(
        side,
        context.textTertiary.withValues(alpha: context.isLight ? 0.35 : 0.5),
        ripped,
      ),
      child: clipped,
    );
  }
}

const double _notchRadius = 10;

/// The edge of one piece, from the top notch round the outside to the bottom
/// notch. Left open along the tear line; filling it closes that side.
Path _ticketPath(Size size, _TicketSide side) {
  const corner = Radius.circular(AppRadius.sm);
  const notch = Radius.circular(_notchRadius);
  final path = Path()
    ..moveTo(size.width, _notchRadius)
    ..arcToPoint(Offset(size.width - _notchRadius, 0), radius: notch)
    ..lineTo(AppRadius.sm, 0)
    ..arcToPoint(
      const Offset(0, AppRadius.sm),
      radius: corner,
      clockwise: false,
    )
    ..lineTo(0, size.height - AppRadius.sm)
    ..arcToPoint(
      Offset(AppRadius.sm, size.height),
      radius: corner,
      clockwise: false,
    )
    ..lineTo(size.width - _notchRadius, size.height)
    ..arcToPoint(Offset(size.width, size.height - _notchRadius), radius: notch);
  return side == _TicketSide.details ? path : _mirrored(path, size);
}

/// The stub is the same shape as the details, mirrored.
Path _mirrored(Path path, Size size) {
  final mirror = Matrix4.translationValues(size.width, 0, 0)
    ..multiply(Matrix4.diagonal3Values(-1, 1, 1));
  return path.transform(mirror.storage);
}

/// How deep each tooth of the torn edge cuts into the paper.
const List<double> _teeth = [1, 4, 1.5, 5, 2, 3.5, 0.5, 4.5];
const double _toothHeight = 4;

/// The ragged edge, from the top notch down to where the rip has come.
/// Empty while there is no rip.
List<Offset> _ripPoints(Size size, _TicketSide side, double ripped) {
  if (ripped <= 0) return const [];
  final isStub = side == _TicketSide.stub;
  Offset at(double depth, double y) =>
      Offset(isStub ? depth : size.width - depth, y);
  const top = _notchRadius;
  final end = top + (size.height - 2 * _notchRadius) * ripped;
  final points = [at(0, top)];
  var i = 0;
  for (var y = top + _toothHeight; y < end; y += _toothHeight) {
    final tooth = _teeth[i++ % _teeth.length];
    // Where one side loses paper the other keeps it, so the edges match.
    points.add(at(isStub ? 5 - tooth : tooth, y));
  }
  return points..add(at(0, end));
}

class _TicketClipper extends CustomClipper<Path> {
  const _TicketClipper(this.side, this.ripped) : super(reclip: ripped);

  final _TicketSide side;
  final Animation<double> ripped;

  @override
  Path getClip(Size size) {
    final piece = _ticketPath(size, side);
    // Back up along the torn edge. Cheaper than cutting one path out of
    // another on every frame of the tear.
    for (final point in _ripPoints(size, side, ripped.value).reversed) {
      piece.lineTo(point.dx, point.dy);
    }
    return piece..close();
  }

  @override
  bool shouldReclip(_TicketClipper oldClipper) =>
      oldClipper.side != side || oldClipper.ripped != ripped;
}

class _OutlinePainter extends CustomPainter {
  const _OutlinePainter(this.side, this.color, this.ripped)
    : super(repaint: ripped);

  final _TicketSide side;
  final Color color;
  final Animation<double> ripped;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawPath(_ticketPath(size, side), paint);
    final rip = _ripPoints(size, side, ripped.value);
    if (rip.isNotEmpty) canvas.drawPath(Path()..addPolygon(rip, false), paint);
  }

  @override
  bool shouldRepaint(_OutlinePainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.side != side ||
      oldDelegate.ripped != ripped;
}

/// The dashes down the stub's inner edge, between the notches. The rip uses
/// them up from the top.
class _TearLinePainter extends CustomPainter {
  const _TearLinePainter(this.color, this.ripped) : super(repaint: ripped);

  final Color color;
  final Animation<double> ripped;

  @override
  void paint(Canvas canvas, Size size) {
    const dash = 5.0;
    const gap = 4.0;
    const inset = _notchRadius + 4;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    final end = size.height - inset;
    final ripEnd =
        _notchRadius + (size.height - 2 * _notchRadius) * ripped.value;
    for (var y = inset; y < end; y += dash + gap) {
      if (ripped.value > 0 && y < ripEnd) continue;
      canvas.drawLine(
        Offset(0.75, y),
        Offset(0.75, math.min(y + dash, end)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_TearLinePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.ripped != ripped;
}
