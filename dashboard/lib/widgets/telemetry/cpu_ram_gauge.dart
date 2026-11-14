import 'dart:math';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

// ---------------------------------------------------------------------------
// MetricRadialGauge
// ---------------------------------------------------------------------------

class MetricRadialGauge extends StatefulWidget {
  const MetricRadialGauge({
    super.key,
    required this.value,
    required this.label,
    required this.sublabel,
    this.accentColor = AppColors.cyan,
    this.size = 110.0,
  });

  final double value;
  final String label;
  final String sublabel;
  final Color accentColor;
  final double size;

  @override
  State<MetricRadialGauge> createState() => _MetricRadialGaugeState();
}

class _MetricRadialGaugeState extends State<MetricRadialGauge>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _valueAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _valueAnim = Tween<double>(begin: 0, end: widget.value).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOutCubic),
    );
    _animController.forward();
  }

  @override
  void didUpdateWidget(covariant MetricRadialGauge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      final currentValue = _valueAnim.value;
      _valueAnim = Tween<double>(
        begin: currentValue,
        end: widget.value,
      ).animate(
        CurvedAnimation(parent: _animController, curve: Curves.easeInOutCubic),
      );
      _animController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _valueAnim,
        builder: (ctx, _) => CustomPaint(
          painter: _GaugePainter(
            value: _valueAnim.value,
            accentColor: widget.accentColor,
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.label,
                  style: AppTheme.monoStyle(
                    AppColors.textSecondaryDark,
                    size: 10,
                  ),
                ),
                Text(
                  widget.sublabel,
                  style: AppTheme.monoStyle(
                    widget.accentColor,
                    size: 11,
                    weight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// _GaugePainter
// ---------------------------------------------------------------------------

class _GaugePainter extends CustomPainter {
  const _GaugePainter({required this.value, required this.accentColor});

  final double value;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide / 2) - 8;

    const double startAngle = pi * 0.75; // 135°
    const double fullSweep = 1.5 * pi;   // 270°

    // --- Background arc ---
    final bgPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..color = AppColors.slateBorder;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      fullSweep,
      false,
      bgPaint,
    );

    // --- Value arc ---
    if (value > 0) {
      final double sweep = fullSweep * (value / 100.0);

      final valuePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round
        ..color = accentColor
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 6);

      // Glow layer
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweep,
        false,
        valuePaint,
      );

      // Solid layer on top
      final solidPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round
        ..color = accentColor;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweep,
        false,
        solidPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GaugePainter oldDelegate) =>
      oldDelegate.value != value || oldDelegate.accentColor != accentColor;
}

// ---------------------------------------------------------------------------
// DualRingGauge
// ---------------------------------------------------------------------------

class DualRingGauge extends StatelessWidget {
  const DualRingGauge({
    super.key,
    required this.cpuPercent,
    required this.ramPercent,
  });

  final double cpuPercent;
  final double ramPercent;

  @override
  Widget build(BuildContext context) {
    final ramColor =
        ramPercent > 80 ? AppColors.amber : AppColors.emerald;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.flatPanel(radius: 14),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          MetricRadialGauge(
            value: cpuPercent,
            label: 'CPU',
            sublabel: '${cpuPercent.toStringAsFixed(1)}%',
            accentColor: AppColors.cyan,
          ),
          const SizedBox(width: 16),
          MetricRadialGauge(
            value: ramPercent,
            label: 'RAM',
            sublabel: '${ramPercent.toStringAsFixed(1)}%',
            accentColor: ramColor,
          ),
        ],
      ),
    );
  }
}
