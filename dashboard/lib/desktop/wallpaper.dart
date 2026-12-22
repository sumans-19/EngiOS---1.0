import 'dart:math' as math;
import 'dart:ui' as ui;
 
import 'package:flutter/material.dart';
 
import 'desktop_theme.dart';
 
/// The two wallpapers a user can pick in the System panel.
enum DesktopWallpaper { aurora, stardust }
 
/// -----------------------------------------------------------------------
/// DesktopWallpaperView
/// -----------------------------------------------------------------------
/// Full-screen wallpaper. The design is fixed; only its colours change with
/// the theme. Everything is painted once and cached (RepaintBoundary), so
/// it costs nothing while the desktop is in use.
/// -----------------------------------------------------------------------
class DesktopWallpaperView extends StatelessWidget {
  final DesktopColors colors;
  final DesktopWallpaper wallpaper;
 
  const DesktopWallpaperView({
    super.key,
    required this.colors,
    required this.wallpaper,
  });
 
  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: wallpaper == DesktopWallpaper.aurora
                ? _AuroraPainter(colors)
                : _StardustPainter(colors),
          ),
          const CustomPaint(painter: _GrainPainter()),
          CustomPaint(painter: _VignettePainter(colors.isLight ? 0.15 : 1)),
        ],
      ),
    );
  }
}
 
/// A soft elliptical glow, defined on a 1440 x 900 design grid.
class _Blob {
  final double x, y, rx, ry, opacity;
  final Color color;
  const _Blob(this.x, this.y, this.rx, this.ry, this.color, this.opacity);
}
 
void _paintBlob(Canvas canvas, Size size, _Blob b) {
  final sx = size.width / 1440, sy = size.height / 900;
  final rx = b.rx * sx, ry = b.ry * sy;
  final c = b.color;
  final circle = Rect.fromCircle(center: Offset.zero, radius: rx);
  final paint = Paint()
    ..shader = RadialGradient(
      colors: [
        c.withValues(alpha: c.a * b.opacity),
        c.withValues(alpha: c.a * b.opacity * 0.55),
        c.withValues(alpha: 0),
      ],
      stops: const [0, 0.45, 1],
    ).createShader(circle);
  // Paint a circle in a vertically squashed space so the glow is elliptical.
  canvas.save();
  canvas.translate(b.x * sx, b.y * sy);
  canvas.scale(1, ry / rx);
  canvas.drawCircle(Offset.zero, rx, paint);
  canvas.restore();
}
 
/// -----------------------------------------------------------------------
/// Aurora mesh
/// -----------------------------------------------------------------------
class _AuroraPainter extends CustomPainter {
  final DesktopColors c;
  const _AuroraPainter(this.c);
 
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = c.mBase);
 
    final g = c.glowAmount;
    final glows = <_Blob>[
      _Blob(150, 30, 760, 520, c.m1, 1 * g),
      _Blob(300, 150, 420, 300, c.m3, 0.5 * g),
      _Blob(1290, 90, 520, 400, c.m2, 0.85 * g),
      _Blob(1110, 900, 800, 480, c.m1, 0.9 * g),
      _Blob(1260, 820, 380, 260, c.m3, 0.55 * g),
      _Blob(120, 930, 600, 380, c.m2, 0.8 * g),
    ];
    for (final b in glows) {
      _paintBlob(canvas, size, b);
    }
 
    if (c.shadeAmount > 0) {
      const black = Color(0xFF000000);
      final s = c.shadeAmount;
      for (final b in <_Blob>[
        _Blob(780, 330, 560, 360, black, s),
        _Blob(1440, 520, 380, 420, black, s),
        _Blob(-40, 560, 420, 330, black, s),
        _Blob(560, 990, 500, 240, black, s),
      ]) {
        _paintBlob(canvas, size, b);
      }
    }
 
    if (c.highlightAmount > 0) {
      const white = Color(0xFFFFFFFF);
      final h = c.highlightAmount;
      _paintBlob(canvas, size, _Blob(720, 300, 680, 380, white, h));
      _paintBlob(canvas, size, _Blob(1100, 560, 420, 300, white, h));
    }
  }
 
  @override
  bool shouldRepaint(covariant _AuroraPainter old) => old.c != c;
}
 
/// -----------------------------------------------------------------------
/// Stardust: a fine dot grid that fades out toward the edges.
/// -----------------------------------------------------------------------
class _StardustPainter extends CustomPainter {
  final DesktopColors c;
  const _StardustPainter(this.c);
 
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = c.mBase);
 
    // Soft glow behind the greeting.
    final glowRect = Rect.fromCenter(
      center: Offset(size.width * 0.5, size.height * 0.38),
      width: size.width * 1.0,
      height: size.height * 1.1,
    );
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(
          colors: [c.m1.withValues(alpha: c.isLight ? 0.6 : 0.45), c.m1.withValues(alpha: 0)],
          stops: const [0, 0.7],
        ).createShader(glowRect),
    );
 
    // Dot grid.
    const spacing = 20.0;
    final center = Offset(size.width * 0.5, size.height * 0.4);
    final reach = math.max(size.width, size.height) * 0.58;
    final paint = Paint();
    for (double y = spacing / 2; y < size.height; y += spacing) {
      for (double x = spacing / 2; x < size.width; x += spacing) {
        final d = (Offset(x, y) - center).distance / reach;
        if (d >= 1) continue;
        // 0.7 at the centre, 0.16 at 60 %, 0 at the edge.
        final a = d < 0.6 ? 0.7 - (0.54 * d / 0.6) : 0.16 * (1 - (d - 0.6) / 0.4);
        paint.color = c.dot.withValues(alpha: a);
        canvas.drawCircle(Offset(x, y), 0.95, paint);
      }
    }
  }
 
  @override
  bool shouldRepaint(covariant _StardustPainter old) => old.c != c;
}
 
/// -----------------------------------------------------------------------
/// Film grain: very fine noise so gradients never look flat or banded.
/// -----------------------------------------------------------------------
class _GrainPainter extends CustomPainter {
  const _GrainPainter();
 
  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(7); // fixed seed: the grain never "crawls"
    final count = (size.width * size.height / 40).round();
    final light = <Offset>[], dark = <Offset>[];
    for (var i = 0; i < count; i++) {
      final p = Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height);
      (i.isEven ? light : dark).add(p);
    }
    final paint = Paint()
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.square;
    canvas.drawPoints(ui.PointMode.points, light, paint..color = const Color(0x0FFFFFFF));
    canvas.drawPoints(ui.PointMode.points, dark, paint..color = const Color(0x12000000));
  }
 
  @override
  bool shouldRepaint(covariant _GrainPainter old) => false;
}
 
/// Darkens the corners slightly to focus the centre of the screen.
class _VignettePainter extends CustomPainter {
  final double strength;
  const _VignettePainter(this.strength);
 
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.1),
          radius: 0.95,
          colors: [const Color(0x00000000), Color.fromRGBO(0, 0, 0, 0.5 * strength)],
          stops: const [0.6, 1],
        ).createShader(rect),
    );
  }
 
  @override
  bool shouldRepaint(covariant _VignettePainter old) => old.strength != strength;
}
 