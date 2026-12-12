import 'package:flutter/material.dart';

import 'app_colors.dart';

/// The one meaning each status hue carries, app-wide.
///
/// | Tone        | Hue   | Used for                                              |
/// |-------------|-------|-------------------------------------------------------|
/// | `airing`    | blue  | Returning / new / upcoming / in-production shows,     |
/// |             |       | upcoming movies â€” new content is still coming.        |
/// | `complete`  | green | Watched, Finished, Up to Date â€” nothing left to watch.|
/// | `inactive`  | grey  | Ended, Haven't Started, unknown â€” neutral, no action. |
/// | `paused`    | amber | Stopped watching â€” the user's choice, not an error.   |
/// | `cancelled` | red   | Cancelled shows only. Never for user states.          |
///
/// Don't pick a hue for a status directly; map the status to a tone and read
/// its colors from [StatusColors].
enum StatusTone { airing, complete, inactive, paused, cancelled }

/// Status colors per theme. Read with `context.statusColors`.
///
/// [foreground] is for text, dots and icons on [container] (and on the
/// normal surfaces of the theme). Both pairs meet WCAG AA for small text.
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({
    required this.airing,
    required this.airingContainer,
    required this.complete,
    required this.completeContainer,
    required this.completeFill,
    required this.inactive,
    required this.inactiveContainer,
    required this.paused,
    required this.pausedContainer,
    required this.cancelled,
    required this.cancelledContainer,
  });

  final Color airing;
  final Color airingContainer;
  final Color complete;
  final Color completeContainer;

  /// Solid fill for completion controls (watched check, finished progress,
  /// swipe-to-watch background). Always carries white ([AppColors.textOnPrimary])
  /// on top: 5.0:1. Same green family as [complete].
  final Color completeFill;
  final Color inactive;
  final Color inactiveContainer;
  final Color paused;
  final Color pausedContainer;
  final Color cancelled;
  final Color cancelledContainer;

  /// The one completion green for solid fills, in both themes.
  static const Color completeFillGreen = Color(0xFF15803D);

  static const StatusColors dark = StatusColors(
    airing: AppColors.skyBlue,
    airingContainer: Color(0x332196F3),
    complete: Color(0xFF4ADE80),
    completeContainer: Color(0x3322C55E),
    completeFill: completeFillGreen,
    inactive: AppColors.textSecondary,
    inactiveContainer: Color(0xBF242424),
    paused: Color(0xFFFBBF24),
    pausedContainer: Color(0x33F59E0B),
    cancelled: AppColors.errorSoft,
    cancelledContainer: Color(0x33E53935),
  );

  static const StatusColors light = StatusColors(
    airing: AppColors.lightOnAiringContainer,
    airingContainer: AppColors.lightAiringContainer,
    complete: AppColors.lightOnSuccessContainer,
    completeContainer: AppColors.lightSuccessContainer,
    completeFill: completeFillGreen,
    inactive: AppColors.lightOnEndedContainer,
    inactiveContainer: AppColors.lightEndedContainer,
    paused: Color(0xFF92400E),
    pausedContainer: Color(0xFFFEF3C7),
    cancelled: AppColors.lightOnErrorContainer,
    cancelledContainer: AppColors.lightErrorContainer,
  );

  Color foreground(StatusTone tone) => switch (tone) {
        StatusTone.airing => airing,
        StatusTone.complete => complete,
        StatusTone.inactive => inactive,
        StatusTone.paused => paused,
        StatusTone.cancelled => cancelled,
      };

  Color container(StatusTone tone) => switch (tone) {
        StatusTone.airing => airingContainer,
        StatusTone.complete => completeContainer,
        StatusTone.inactive => inactiveContainer,
        StatusTone.paused => pausedContainer,
        StatusTone.cancelled => cancelledContainer,
      };

  @override
  StatusColors copyWith({
    Color? airing,
    Color? airingContainer,
    Color? complete,
    Color? completeContainer,
    Color? completeFill,
    Color? inactive,
    Color? inactiveContainer,
    Color? paused,
    Color? pausedContainer,
    Color? cancelled,
    Color? cancelledContainer,
  }) {
    return StatusColors(
      airing: airing ?? this.airing,
      airingContainer: airingContainer ?? this.airingContainer,
      complete: complete ?? this.complete,
      completeContainer: completeContainer ?? this.completeContainer,
      completeFill: completeFill ?? this.completeFill,
      inactive: inactive ?? this.inactive,
      inactiveContainer: inactiveContainer ?? this.inactiveContainer,
      paused: paused ?? this.paused,
      pausedContainer: pausedContainer ?? this.pausedContainer,
      cancelled: cancelled ?? this.cancelled,
      cancelledContainer: cancelledContainer ?? this.cancelledContainer,
    );
  }

  @override
  StatusColors lerp(ThemeExtension<StatusColors>? other, double t) {
    if (other is! StatusColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return StatusColors(
      airing: l(airing, other.airing),
      airingContainer: l(airingContainer, other.airingContainer),
      complete: l(complete, other.complete),
      completeContainer: l(completeContainer, other.completeContainer),
      completeFill: l(completeFill, other.completeFill),
      inactive: l(inactive, other.inactive),
      inactiveContainer: l(inactiveContainer, other.inactiveContainer),
      paused: l(paused, other.paused),
      pausedContainer: l(pausedContainer, other.pausedContainer),
      cancelled: l(cancelled, other.cancelled),
      cancelledContainer: l(cancelledContainer, other.cancelledContainer),
    );
  }
}

extension StatusColorsX on BuildContext {
  /// Status colors for the active theme (falls back by brightness if the
  /// extension is missing, e.g. in an isolated widget test).
  StatusColors get statusColors =>
      Theme.of(this).extension<StatusColors>() ??
      (Theme.of(this).brightness == Brightness.light
          ? StatusColors.light
          : StatusColors.dark);
}
