import 'package:flutter/material.dart';

/// A popcorn tub in the outlined style of Material icons, filled when
/// [filled]. Material has no popcorn glyph; this one marks the Library tab.
class PopcornIcon extends StatelessWidget {
  const PopcornIcon({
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
      child: CustomPaint(painter: _PopcornPainter(color: color, filled: filled)),
    );
  }
}

class _PopcornPainter extends CustomPainter {
  _PopcornPainter({required this.color, required this.filled});

  final Color color;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 24 x 24 grid, like Material icons.
    canvas.scale(size.width / 24, size.height / 24);
    const stroke = 1.8;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final fill = Paint()..color = color;

    // Tub: flared, wider at the rim than at the base.
    const rim = 11.0;
    final tub = Path()
      ..moveTo(3.8, rim)
      ..lineTo(20.2, rim)
      ..lineTo(17.6, 22)
      ..lineTo(6.4, 22)
      ..close();

    // Kernels: an uneven heap of small puffs over the rim.
    const puffs = [
      (6.4, 9.4, 2.5),
      (9.6, 7.0, 2.7),
      (13.4, 5.9, 2.8),
      (16.9, 7.8, 2.5),
      (18.6, 10.2, 1.7),
    ];
    // A base under the puffs, so the heap sits on the rim without gaps.
    var kernels = Path()..addRect(const Rect.fromLTRB(6, 7, 18, rim));
    for (final (x, y, r) in puffs) {
      kernels = Path.combine(
        PathOperation.union,
        kernels,
        Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r)),
      );
    }
    final aboveRim = Path()..addRect(const Rect.fromLTRB(0, 0, 24, rim));
    kernels = Path.combine(PathOperation.intersect, kernels, aboveRim);

    if (filled) {
      canvas.saveLayer(const Rect.fromLTWH(0, 0, 24, 24), Paint());
      canvas.drawPath(kernels, fill);
      canvas.drawPath(tub, fill);
      canvas.drawPath(tub, line);
      // Stripes and the rim gap are cut out, so the tub still reads as one.
      final cut = Paint()
        ..blendMode = BlendMode.clear
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(10.0, 13.5), const Offset(10.5, 20), cut);
      canvas.drawLine(const Offset(14.0, 13.5), const Offset(13.5, 20), cut);
      canvas.drawLine(const Offset(4.8, rim), const Offset(19.2, rim), cut..strokeWidth = 1.0);
      canvas.restore();
    } else {
      canvas.drawPath(kernels, line);
      canvas.drawPath(tub, line);
      canvas.drawLine(const Offset(10.0, 14), const Offset(10.5, 19.5), line);
      canvas.drawLine(const Offset(14.0, 14), const Offset(13.5, 19.5), line);
    }
  }

  @override
  bool shouldRepaint(_PopcornPainter old) => old.color != color || old.filled != filled;
}
