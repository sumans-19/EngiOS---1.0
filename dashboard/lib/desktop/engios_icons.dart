import 'package:flutter/material.dart';
 
/// Custom EngiOS glyphs drawn on a 24 x 24 grid, so they match the mockup.
enum EngiGlyph { vscode, git, engin }
 
class EngiIcon extends StatelessWidget {
  final EngiGlyph glyph;
  final double size;
  final Color color;
 
  const EngiIcon(this.glyph, {super.key, this.size = 24, required this.color});
 
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GlyphPainter(glyph, color)),
    );
  }
}
 
class _GlyphPainter extends CustomPainter {
  final EngiGlyph glyph;
  final Color color;
  const _GlyphPainter(this.glyph, this.color);
 
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
 
    switch (glyph) {
      case EngiGlyph.vscode:
        final p = Path()
          ..fillType = PathFillType.evenOdd
          ..moveTo(16.6, 2.4)
          ..lineTo(21.2, 4.6)
          ..lineTo(21.2, 19.4)
          ..lineTo(16.6, 21.6)
          ..lineTo(8.1, 13.7)
          ..lineTo(4.4, 16.6)
          ..lineTo(2.8, 15.8)
          ..lineTo(2.8, 8.2)
          ..lineTo(4.4, 7.4)
          ..lineTo(8.1, 10.3)
          ..close()
          ..moveTo(16.6, 7.4)
          ..lineTo(11.3, 12)
          ..lineTo(16.6, 16.6)
          ..close()
          ..moveTo(4.9, 9.9)
          ..lineTo(4.9, 14.1)
          ..lineTo(7, 12)
          ..close();
        canvas.drawPath(p, fill);
        break;
 
      case EngiGlyph.git:
        canvas.drawPath(
          Path()
            ..moveTo(12, 2.6)
            ..lineTo(21.4, 12)
            ..lineTo(12, 21.4)
            ..lineTo(2.6, 12)
            ..close(),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(8.2, 7.4)
            ..lineTo(12.2, 11.4)
            ..lineTo(12.2, 16.2)
            ..moveTo(12.2, 11.4)
            ..lineTo(15.4, 12.3),
          stroke,
        );
        canvas.drawCircle(const Offset(12.2, 16.4), 1.4, fill);
        canvas.drawCircle(const Offset(15.6, 12.4), 1.4, fill);
        break;
 
      case EngiGlyph.engin:
        canvas.drawPath(
          Path()
            ..moveTo(12, 2.4)
            ..lineTo(20.3, 7.2)
            ..lineTo(20.3, 16.8)
            ..lineTo(12, 21.6)
            ..lineTo(3.7, 16.8)
            ..lineTo(3.7, 7.2)
            ..close(),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(12, 7)
            ..lineTo(13.45, 10.55)
            ..lineTo(17, 12)
            ..lineTo(13.45, 13.45)
            ..lineTo(12, 17)
            ..lineTo(10.55, 13.45)
            ..lineTo(7, 12)
            ..lineTo(10.55, 10.55)
            ..close(),
          fill,
        );
        break;
    }
  }
 
  @override
  bool shouldRepaint(covariant _GlyphPainter old) => old.glyph != glyph || old.color != color;
}
 