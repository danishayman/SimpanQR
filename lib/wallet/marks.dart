import 'dart:math';
import 'package:flutter/material.dart';
import 'banks.dart';

/// Simple symbols drawn for SimpanQR. They are not the banks' official logos.
enum Shape {
  disc,
  arrow,
  diamond,
  hexagon,
  ring,
  crescent,
  burst,
  wave,
  arch,
  peak,
  chevron,
  knot,
  leaf,
  bars,
  sail,
  bowtie,
  loops,
  spark,
  oval,
  swoosh,
  drop,
  arcs,
  lanes,
  bolt,
}

class Mark {
  final String word;
  final Shape shape;
  final Color ink, accent;
  final FontWeight weight;
  final bool italic, after;
  final double spacing;
  const Mark(
    this.word,
    this.shape, {
    this.ink = Colors.white,
    this.accent = Colors.white,
    this.weight = FontWeight.w800,
    this.italic = false,
    this.after = false,
    this.spacing = -2,
  });
}

/// Paints the symbol and lettering centered in [box], as large as fits.
void paintMark(Canvas canvas, Rect box, Mark mark) {
  final text = TextPainter(
    text: TextSpan(
      text: mark.word,
      style: TextStyle(
        fontFamily: 'Roboto',
        fontSize: 100,
        height: 1,
        color: mark.ink,
        fontWeight: mark.weight,
        fontStyle: mark.italic ? FontStyle.italic : FontStyle.normal,
        letterSpacing: mark.spacing,
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  const symbol = 88.0, gap = 20.0;
  final width = text.width + symbol + gap;
  final scale = min(box.width / width, box.height / 100);
  canvas
    ..save()
    ..translate(box.center.dx - width * scale / 2, box.center.dy - 50 * scale)
    ..scale(scale);
  text.paint(canvas, Offset(mark.after ? 0 : symbol + gap, 0));
  canvas
    ..translate(mark.after ? text.width + gap : 0, 6)
    ..scale(symbol / 100);
  paintShape(canvas, mark);
  canvas.restore();
  text.dispose();
}

/// Draws within a 100 by 100 square.
void paintShape(Canvas canvas, Mark mark) {
  final fill = Paint()..color = mark.accent;
  final second = Paint()..color = mark.ink;
  Paint pen(double width, [Color? color]) =>
      Paint()
        ..color = color ?? mark.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = width;
  Path poly(List<double> p) =>
      Path()..addPolygon([
        for (var i = 0; i < p.length; i += 2) Offset(p[i], p[i + 1]),
      ], true);
  Path cut(Path a, Path b) => Path.combine(PathOperation.difference, a, b);
  Path circle(double x, double y, double r) =>
      Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r));
  const middle = Offset(50, 50);
  switch (mark.shape) {
    case Shape.disc:
      canvas.drawPath(
        cut(
          circle(50, 50, 48),
          poly([
            26,
            74,
            26,
            30,
            50,
            56,
            74,
            30,
            74,
            74,
            62,
            74,
            62,
            56,
            50,
            70,
            38,
            56,
            38,
            74,
          ]),
        ),
        fill,
      );
    case Shape.arrow:
      canvas.drawPath(poly([8, 8, 58, 8, 96, 50, 58, 92, 8, 92, 46, 50]), fill);
    case Shape.diamond:
      canvas.drawPath(poly([50, 4, 96, 50, 50, 96, 4, 50]), fill);
    case Shape.hexagon:
      canvas.drawPath(
        cut(
          poly([50, 2, 92, 26, 92, 74, 50, 98, 8, 74, 8, 26]),
          poly([50, 28, 69, 39, 69, 61, 50, 72, 31, 61, 31, 39]),
        ),
        fill,
      );
    case Shape.ring:
      canvas.drawCircle(middle, 40, pen(14));
      canvas.drawCircle(middle, 14, fill);
    case Shape.crescent:
      canvas.drawPath(cut(circle(46, 50, 44), circle(64, 42, 36)), fill);
    case Shape.burst:
      for (var i = 0; i < 4; i++) {
        canvas
          ..save()
          ..translate(50, 50)
          ..rotate(i * pi / 2);
        canvas.drawPath(poly([0, -6, 20, -27, 0, -48, -20, -27]), fill);
        canvas.restore();
      }
    case Shape.wave:
      for (final y in const [28.0, 52.0, 76.0]) {
        canvas.drawPath(
          Path()
            ..moveTo(6, y)
            ..cubicTo(34, y - 34, 62, y + 28, 94, y - 10),
          pen(13)..strokeCap = StrokeCap.round,
        );
      }
    case Shape.arch:
      canvas.drawArc(
        const Rect.fromLTWH(10, 14, 80, 130),
        pi,
        pi,
        false,
        pen(16),
      );
      canvas.drawArc(
        const Rect.fromLTWH(36, 44, 28, 72),
        pi,
        pi,
        false,
        pen(14, mark.ink),
      );
    case Shape.peak:
      canvas.drawPath(poly([4, 88, 40, 12, 58, 50, 40, 88]), fill);
      canvas.drawPath(poly([50, 88, 74, 38, 98, 88]), second);
    case Shape.chevron:
      canvas.drawPath(
        poly([50, 8, 96, 60, 70, 60, 50, 37, 30, 60, 4, 60]),
        fill,
      );
      canvas.drawPath(poly([50, 52, 82, 90, 18, 90]), fill);
    case Shape.knot:
      const square = Rect.fromLTWH(20, 20, 60, 60);
      canvas.drawRect(square, pen(9));
      canvas
        ..save()
        ..translate(50, 50)
        ..rotate(pi / 4)
        ..translate(-50, -50)
        ..drawRect(square, pen(9))
        ..restore();
    case Shape.leaf:
      canvas.drawPath(
        Path()
          ..moveTo(10, 92)
          ..cubicTo(0, 36, 40, 6, 94, 8)
          ..cubicTo(96, 62, 66, 100, 10, 92),
        fill,
      );
      canvas.drawLine(
        const Offset(10, 92),
        const Offset(66, 36),
        pen(6, mark.ink),
      );
    case Shape.bars:
      for (var i = 0; i < 4; i++) {
        canvas.drawRect(
          Rect.fromLTWH(
            10 + i * 22,
            i.isEven ? 10 : 22,
            13,
            i.isEven ? 80 : 56,
          ),
          fill,
        );
      }
    case Shape.sail:
      canvas.drawPath(
        cut(
          circle(50, 50, 47),
          Path()
            ..moveTo(56, 14)
            ..quadraticBezierTo(80, 50, 56, 82)
            ..lineTo(22, 82)
            ..quadraticBezierTo(50, 56, 56, 14),
        ),
        fill,
      );
    case Shape.bowtie:
      canvas.drawPath(poly([0, 50, 26, 24, 26, 76]), fill);
      canvas.drawPath(poly([100, 50, 74, 24, 74, 76]), fill);
      canvas.drawPath(poly([26, 24, 74, 24, 50, 50]), fill);
      canvas.drawPath(poly([26, 76, 74, 76, 50, 50]), fill);
    case Shape.loops:
      canvas.drawOval(const Rect.fromLTWH(22, 8, 44, 54), pen(13));
      canvas.drawOval(const Rect.fromLTWH(34, 38, 44, 54), pen(13, mark.ink));
    case Shape.spark:
      canvas.drawPath(
        poly([50, 0, 62, 38, 100, 50, 62, 62, 50, 100, 38, 62, 0, 50, 38, 38]),
        fill,
      );
    case Shape.oval:
      canvas.drawOval(const Rect.fromLTWH(4, 22, 92, 56), pen(12));
      canvas.drawCircle(middle, 9, fill);
    case Shape.swoosh:
      canvas.drawPath(
        Path()
          ..moveTo(4, 70)
          ..quadraticBezierTo(48, 78, 96, 14)
          ..quadraticBezierTo(74, 100, 4, 70),
        fill,
      );
    case Shape.drop:
      canvas.drawPath(
        Path()
          ..moveTo(50, 2)
          ..cubicTo(74, 34, 86, 50, 86, 64)
          ..arcToPoint(const Offset(14, 64), radius: const Radius.circular(36))
          ..cubicTo(14, 50, 26, 34, 50, 2),
        fill,
      );
    case Shape.arcs:
      canvas.drawCircle(const Offset(16, 50), 11, fill);
      for (final r in const [34.0, 56.0, 78.0]) {
        canvas.drawArc(
          Rect.fromCircle(center: const Offset(12, 50), radius: r),
          -pi / 4,
          pi / 2,
          false,
          pen(11)..strokeCap = StrokeCap.round,
        );
      }
    case Shape.lanes:
      for (final x in const [0.0, 30.0]) {
        canvas.drawPath(
          Path()
            ..moveTo(14 + x, 92)
            ..cubicTo(16 + x, 50, 52 + x, 52, 54 + x, 8),
          pen(14),
        );
      }
    case Shape.bolt:
      canvas.drawPath(
        poly([60, 2, 14, 58, 46, 58, 36, 98, 86, 38, 54, 38]),
        fill,
      );
  }
}

class BankMark extends StatelessWidget {
  const BankMark(this.style, {super.key, this.height = 30, this.width});
  final BankStyle style;
  final double height;
  final double? width;
  @override
  Widget build(BuildContext context) => Semantics(
    label: style.name,
    child: CustomPaint(
      painter: _MarkPainter(style.mark!),
      size: Size(width ?? double.infinity, height),
    ),
  );
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.mark);
  final Mark mark;
  @override
  void paint(Canvas canvas, Size size) =>
      paintMark(canvas, Offset.zero & size, mark);
  @override
  bool shouldRepaint(_MarkPainter old) => old.mark != mark;
}

/// The small card face used in lists.
class BankChip extends StatelessWidget {
  const BankChip(this.style, {super.key});
  final BankStyle style;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipRRect(
      borderRadius: BorderRadius.circular(9),
      child: CustomPaint(
        painter: Backdrop(style),
        child: SizedBox(
          width: 72,
          height: 44,
          child:
              style.mark == null
                  ? null
                  : Center(child: BankMark(style, width: 60, height: 18)),
        ),
      ),
    ),
  );
}
