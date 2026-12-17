import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../theme/status_colors.dart';
import 'ticket_card.dart';

/// Swipe actions for a [TicketCard]. Swiping left rips the stub along with
/// the finger: let go past [markThreshold] and it is marked watched, sooner
/// and the rip closes again. Swiping right runs [onSwipeRight].
class TicketSwipe extends StatefulWidget {
  const TicketSwipe({
    super.key,
    required this.canMark,
    required this.onMark,
    required this.onSwipeRight,
    required this.rightLabel,
    required this.rightIcon,
    required this.builder,
    this.onMarkSwipeStart,
  });

  /// Share of the card's width to drag before letting go marks it.
  static const double markThreshold = 0.3;

  /// A quick flick marks it after a shorter drag.
  static const double _flickThreshold = 0.1;
  static const double _flickVelocity = 700;

  /// False when already watched or being marked: no swipe to the left.
  final bool canMark;

  /// Called on release. `tearTime` is how long the rest of the tear takes.
  final void Function(Duration tearTime) onMark;

  /// The finger started towards marking; a chance to prepare what's next.
  final VoidCallback? onMarkSwipeStart;

  final Future<void> Function() onSwipeRight;
  final String rightLabel;
  final IconData rightIcon;

  /// Pass the given value on as [TicketCard.swipe].
  final Widget Function(BuildContext context, ValueListenable<double> swipe)
  builder;

  @override
  State<TicketSwipe> createState() => _TicketSwipeState();
}

class _TicketSwipeState extends State<TicketSwipe> {
  final ValueNotifier<double> _swipe = ValueNotifier(0);
  VelocityTracker? _velocity;
  double _progress = 0;

  /// Released to mark: the card slides back while the tear finishes.
  bool _marked = false;

  @override
  void dispose() {
    _swipe.dispose();
    super.dispose();
  }

  void _onUpdate(DismissUpdateDetails details) {
    final marking = details.direction == DismissDirection.endToStart;
    final before = _progress;
    _progress = marking ? details.progress : 0;
    if (_marked) {
      if (details.progress > 0) return;
      _marked = false;
    }
    if (before == 0 && _progress > 0) widget.onMarkSwipeStart?.call();
    _swipe.value = (_progress / TicketSwipe.markThreshold).clamp(0.0, 1.0);
  }

  void _onPointerUp(PointerUpEvent event) {
    if (!widget.canMark || _marked || _progress == 0) return;
    final flicked =
        (_velocity?.getVelocity().pixelsPerSecond.dx ?? 0) <
        -TicketSwipe._flickVelocity;
    if (_progress < TicketSwipe.markThreshold &&
        !(flicked && _progress >= TicketSwipe._flickThreshold)) {
      return;
    }
    _marked = true;
    widget.onMark(TicketCard.tearTimeFrom(_swipe.value));
  }

  Widget _background({
    required Color color,
    required IconData icon,
    required String label,
    required bool atStart,
  }) {
    final iconWidget = Icon(icon, color: AppColors.textOnPrimary, size: 28);
    final text = Text(
      label,
      style: AppTextStyles.smBold.copyWith(color: AppColors.textOnPrimary),
    );
    return Container(
      margin: AppSpacing.cardMargin,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      alignment: atStart ? Alignment.centerLeft : Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: atStart
            ? [iconWidget, AppSpacing.gapW8, text]
            : [text, AppSpacing.gapW8, iconWidget],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (event) =>
          _velocity = VelocityTracker.withKind(event.kind)
            ..addPosition(event.timeStamp, event.position),
      onPointerMove: (event) =>
          _velocity?.addPosition(event.timeStamp, event.position),
      onPointerUp: _onPointerUp,
      child: Dismissible(
        key: const ValueKey('ticket_swipe'),
        direction: widget.canMark
            ? DismissDirection.horizontal
            : DismissDirection.startToEnd,
        // Marking happens on release, so the card only ever springs back
        // instead of sliding off the screen and returning.
        movementDuration: const Duration(milliseconds: 260),
        dismissThresholds: const {DismissDirection.endToStart: 1.0},
        confirmDismiss: (_) async {
          unawaited(widget.onSwipeRight());
          return false;
        },
        onUpdate: _onUpdate,
        background: _background(
          color: AppColors.error,
          icon: widget.rightIcon,
          label: widget.rightLabel,
          atStart: true,
        ),
        secondaryBackground: _background(
          color: context.statusColors.completeFill,
          icon: Icons.check_circle_outline_rounded,
          label: 'Watched',
          atStart: false,
        ),
        child: widget.builder(context, _swipe),
      ),
    );
  }
}
