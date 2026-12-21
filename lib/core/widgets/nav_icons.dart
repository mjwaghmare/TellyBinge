import 'package:flutter/material.dart';

/// Custom-painted 24×24 bottom-navigation icons matching [PopcornIcon]'s
/// visual weight, rounded joins, and outlined / filled-with-cutout style.

/// A sleek modern display on a minimal stand for the Shows tab.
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
      ..strokeWidth = 1.8
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final standLine = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = filled ? 2.0 : 1.8
      ..strokeCap = StrokeCap.round;
    final fill = Paint()..color = color;

    final screen = RRect.fromRectAndRadius(
      const Rect.fromLTRB(2.8, 5.2, 21.2, 16.6),
      const Radius.circular(2.6),
    );
    final play = Path()
      ..moveTo(10.1, 8.3)
      ..lineTo(15.2, 10.9)
      ..lineTo(10.1, 13.5)
      ..close();

    // Minimal center stand & base.
    canvas.drawLine(const Offset(12.0, 16.6), const Offset(12.0, 19.6), standLine);
    canvas.drawLine(const Offset(8.2, 19.6), const Offset(15.8, 19.6), standLine);

    if (filled) {
      canvas.saveLayer(const Rect.fromLTWH(0, 0, 24, 24), Paint());
      canvas.drawRRect(screen, fill);
      // Slightly soften the cut-out play symbol corners.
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
          ..strokeWidth = 0.85
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.restore();
    } else {
      canvas.drawRRect(screen, line);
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

/// A horizontal cinema ticket with notched sides for the Movies tab.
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

  Path _ticketPath() {
    final base = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(2.6, 5.6, 21.4, 18.4),
          const Radius.circular(2.2),
        ),
      );
    final leftNotch = Path()
      ..addOval(Rect.fromCircle(center: const Offset(2.4, 12.0), radius: 2.3));
    final rightNotch = Path()
      ..addOval(Rect.fromCircle(center: const Offset(21.6, 12.0), radius: 2.3));
    var ticket = Path.combine(PathOperation.difference, base, leftNotch);
    ticket = Path.combine(PathOperation.difference, ticket, rightNotch);
    return ticket;
  }

  void _drawPerforation(Canvas canvas, Paint paint) {
    const x = 15.0;
    canvas.drawLine(const Offset(x, 7.6), const Offset(x, 9.2), paint);
    canvas.drawLine(const Offset(x, 11.2), const Offset(x, 12.8), paint);
    canvas.drawLine(const Offset(x, 14.8), const Offset(x, 16.4), paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final fill = Paint()..color = color;

    final ticket = _ticketPath();

    if (filled) {
      canvas.saveLayer(const Rect.fromLTWH(0, 0, 24, 24), Paint());
      canvas.drawPath(ticket, fill);
      final cut = Paint()
        ..blendMode = BlendMode.clear
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round;
      _drawPerforation(canvas, cut);
      canvas.restore();
    } else {
      canvas.drawPath(ticket, line);
      _drawPerforation(
        canvas,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_MoviesNavPainter old) => old.color != color || old.filled != filled;
}

/// A clean compass dial with a tilted diamond needle for the Explore tab.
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

  Path _needlePath() {
    // Diagonal diamond needle pointing NE–SW inside the dial.
    return Path()
      ..moveTo(15.7, 8.3)
      ..lineTo(13.5, 13.5)
      ..lineTo(8.3, 15.7)
      ..lineTo(10.5, 10.5)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    const center = Offset(12.0, 12.0);
    const radius = 8.6;

    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final fill = Paint()..color = color;
    final needle = _needlePath();

    if (filled) {
      canvas.saveLayer(const Rect.fromLTWH(0, 0, 24, 24), Paint());
      canvas.drawCircle(center, radius, fill);
      canvas.drawPath(
        needle,
        Paint()
          ..blendMode = BlendMode.clear
          ..style = PaintingStyle.fill,
      );
      canvas.drawPath(
        needle,
        Paint()
          ..blendMode = BlendMode.clear
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6
          ..strokeJoin = StrokeJoin.round,
      );
      // Small center pin dot inside the clear diamond needle.
      canvas.drawCircle(center, 1.0, fill);
      canvas.restore();
    } else {
      canvas.drawCircle(center, radius, line);
      canvas.drawPath(
        needle,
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
  bool shouldRepaint(_ExploreNavPainter old) => old.color != color || old.filled != filled;
}
