import 'package:flutter/material.dart';

/// Custom-painted 24×24 bottom-navigation icons matching [PopcornIcon]'s
/// stroke weight, rounded joins, and outlined / active style.

/// A retro TV with rabbit-ear antennas and a play symbol for the Shows tab.
class ShowsNavIcon extends StatelessWidget {
  const ShowsNavIcon({
    super.key,
    required this.color,
    this.filled = false,
    this.size = 24,
  });

  final Color color;
  final bool filled;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _ShowsNavPainter(color: color, filled: filled)),
    );
  }
}

class _ShowsNavPainter extends CustomPainter {
  _ShowsNavPainter({required this.color, required this.filled});

  final Color color;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = filled ? 2.0 : 1.8
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final fill = Paint()..color = color;

    // Rabbit-ear antennas.
    canvas.drawLine(const Offset(8.6, 3.8), const Offset(12.0, 8.2), line);
    canvas.drawLine(const Offset(15.4, 3.8), const Offset(12.0, 8.2), line);

    // Subtle feet.
    canvas.drawLine(const Offset(7.0, 19.6), const Offset(6.2, 21.4), line);
    canvas.drawLine(const Offset(17.0, 19.6), const Offset(17.8, 21.4), line);

    final cabinet = RRect.fromRectAndRadius(
      const Rect.fromLTRB(3.0, 8.2, 21.0, 19.6),
      const Radius.circular(3.0),
    );
    final play = Path()
      ..moveTo(9.9, 10.9)
      ..lineTo(15.7, 13.9)
      ..lineTo(9.9, 16.9)
      ..close();

    if (filled) {
      canvas.saveLayer(const Rect.fromLTWH(0, 0, 24, 24), Paint());
      canvas.drawRRect(cabinet, fill);
      // Clear a slightly larger, softly rounded play triangle inside the screen.
      canvas.drawPath(
        play,
        Paint()
          ..blendMode = BlendMode.clear
          ..style = PaintingStyle.fill,
      );
      canvas.drawPath(
        play,
        Paint()
          ..blendMode = BlendMode.clear
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.restore();
    } else {
      canvas.drawRRect(cabinet, line);
      canvas.drawPath(
        play,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.65
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_ShowsNavPainter old) => old.color != color || old.filled != filled;
}

/// A hinged clapperboard for the Movies tab.
class MoviesNavIcon extends StatelessWidget {
  const MoviesNavIcon({
    super.key,
    required this.color,
    this.filled = false,
    this.size = 24,
  });

  final Color color;
  final bool filled;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _MoviesNavPainter(color: color, filled: filled)),
    );
  }
}

class _MoviesNavPainter extends CustomPainter {
  _MoviesNavPainter({required this.color, required this.filled});

  final Color color;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    const stroke = 1.8;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final fill = Paint()..color = color;

    // Main slate body (with clear breathing room below the top bar).
    final body = RRect.fromRectAndCorners(
      const Rect.fromLTRB(3.0, 10.6, 21.0, 20.6),
      bottomLeft: const Radius.circular(2.6),
      bottomRight: const Radius.circular(2.6),
      topLeft: const Radius.circular(0.8),
      topRight: const Radius.circular(1.2),
    );

    // Slightly cracked-open top clapper bar.
    final bar = RRect.fromRectAndCorners(
      const Rect.fromLTRB(3.0, 5.2, 21.0, 9.2),
      topLeft: const Radius.circular(2.0),
      topRight: const Radius.circular(2.0),
      bottomLeft: const Radius.circular(0.8),
      bottomRight: const Radius.circular(0.8),
    );

    void drawTopBar(Paint stripePaint, {required bool isFilled}) {
      canvas.save();
      canvas.translate(3.0, 9.4);
      canvas.rotate(-0.10);
      canvas.translate(-3.0, -9.4);
      if (isFilled) {
        canvas.drawRRect(bar, fill);
      } else {
        canvas.drawRRect(bar, line);
      }
      canvas.drawLine(const Offset(8.5, 4.9), const Offset(6.7, 9.5), stripePaint);
      canvas.drawLine(const Offset(13.4, 4.9), const Offset(11.6, 9.5), stripePaint);
      canvas.drawLine(const Offset(18.2, 4.9), const Offset(16.4, 9.5), stripePaint);
      canvas.restore();
    }

    if (filled) {
      canvas.saveLayer(const Rect.fromLTWH(0, 0, 24, 24), Paint());
      canvas.drawRRect(body, fill);
      final cut = Paint()
        ..blendMode = BlendMode.clear
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9
        ..strokeCap = StrokeCap.butt;
      drawTopBar(cut, isFilled: true);
      canvas.restore();
    } else {
      canvas.drawRRect(body, line);
      drawTopBar(
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round,
        isFilled: false,
      );
    }
  }

  @override
  bool shouldRepaint(_MoviesNavPainter old) => old.color != color || old.filled != filled;
}

/// A magnifying lens with a four-point sparkle for the Explore tab.
class ExploreNavIcon extends StatelessWidget {
  const ExploreNavIcon({
    super.key,
    required this.color,
    this.filled = false,
    this.size = 24,
  });

  final Color color;
  final bool filled;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _ExploreNavPainter(color: color, filled: filled)),
    );
  }
}

class _ExploreNavPainter extends CustomPainter {
  _ExploreNavPainter({required this.color, required this.filled});

  final Color color;
  final bool filled;

  Path _sparklePath(Offset center, double outer, double inner) {
    final cx = center.dx;
    final cy = center.dy;
    return Path()
      ..moveTo(cx, cy - outer)
      ..quadraticBezierTo(cx + inner * 0.4, cy - inner * 0.4, cx + outer, cy)
      ..quadraticBezierTo(cx + inner * 0.4, cy + inner * 0.4, cx, cy + outer)
      ..quadraticBezierTo(cx - inner * 0.4, cy + inner * 0.4, cx - outer, cy)
      ..quadraticBezierTo(cx - inner * 0.4, cy - inner * 0.4, cx, cy - outer)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    const center = Offset(10.6, 10.6);
    const radius = 6.7;

    final ringPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = filled ? 2.5 : 1.8
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final handlePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = filled ? 2.7 : 1.8
      ..strokeCap = StrokeCap.round;

    final sparkle = _sparklePath(center, filled ? 3.9 : 3.3, filled ? 1.45 : 1.2);

    canvas.drawLine(const Offset(15.6, 15.6), const Offset(20.3, 20.3), handlePaint);
    canvas.drawCircle(center, radius, ringPaint);
    canvas.drawPath(sparkle, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ExploreNavPainter old) => old.color != color || old.filled != filled;
}
