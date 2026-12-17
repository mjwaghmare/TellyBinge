import 'package:flutter/material.dart';

import '../theme/app_radius.dart';

/// How much of a show has been watched, drawn along the bottom of its poster.
///
/// White on its own dark backing, set in from the poster's edge: it has to
/// read on any artwork, and must not blend into a white page below it.
class PosterProgressBar extends StatelessWidget {
  const PosterProgressBar({super.key, required this.value});

  /// Watched share, 0 to 1.
  final double value;

  static const double height = 8;
  static const double _padding = 2;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.full);
    return Container(
      height: height,
      padding: const EdgeInsets.all(_padding),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.7),
        borderRadius: radius,
      ),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: height - 2 * _padding,
        borderRadius: radius,
        backgroundColor: Colors.white.withValues(alpha: 0.25),
        valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
      ),
    );
  }
}
