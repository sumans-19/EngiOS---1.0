import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../models/system_telemetry.dart';
import 'desktop_theme.dart';
import 'engios_icons.dart';

/// -----------------------------------------------------------------------
/// Glass: the translucent, blurred surface used for every desktop panel.
/// -----------------------------------------------------------------------
class Glass extends StatelessWidget {
  final DesktopColors colors;
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final double blur;

  const Glass({
    super.key,
    required this.colors,
    required this.child,
    this.radius = 11,
    this.padding,
    this.blur = 22,
  });

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 30,
            offset: Offset(0, 10),
            spreadRadius: -18,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: r,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: colors.glass,
              borderRadius: r,
              border: Border.all(color: colors.line),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// -----------------------------------------------------------------------
/// DesktopTopBar
/// -----------------------------------------------------------------------
/// Left: EngiOS mark + current domain. Centre: clock with the date below.
/// Right: live telemetry (opens the System panel) and the lock button.
/// -----------------------------------------------------------------------
class DesktopTopBar extends StatelessWidget {
  final DesktopColors colors;
  final DateTime now;
  final SystemMetrics metrics;
  final List<double> cpuHistory;
  final bool dockerActive;

  /// Hard-coded for now: there is no Ollama check in the backend yet.
  final bool aiConnected;

  final bool systemPanelOpen;
  final int unreadNotifications;
  final VoidCallback onBellTap;
  final VoidCallback onDomainTap;
  final VoidCallback onTelemetryTap;
  final VoidCallback onLockTap;

  const DesktopTopBar({
    super.key,
    required this.colors,
    required this.now,
    required this.metrics,
    required this.cpuHistory,
    required this.dockerActive,
    required this.aiConnected,
    required this.systemPanelOpen,
    required this.unreadNotifications,
    required this.onBellTap,
    required this.onDomainTap,
    required this.onTelemetryTap,
    required this.onLockTap,
  });

  static const _days = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
  static const _months = [
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MAY',
    'JUN',
    'JUL',
    'AUG',
    'SEP',
    'OCT',
    'NOV',
    'DEC',
  ];

  @override
  Widget build(BuildContext context) {
    final c = colors;
    final clock =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final date =
        '${_days[now.weekday - 1]} ${now.day} ${_months[now.month - 1]}';

    return SizedBox(
      height: 40,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // ---- Left: brand + domain --------------------------------------
          Align(
            alignment: Alignment.centerLeft,
            child: Glass(
              colors: c,
              padding: const EdgeInsets.fromLTRB(10, 0, 6, 0),
              child: SizedBox(
                height: 36,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(7),
                        gradient: LinearGradient(
                          colors: [c.accent, c.accent2],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Text(
                        'E',
                        style: vm(
                          c.onAccent,
                          size: 12,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'EngiOS',
                      style: vm(c.text, size: 12.5, weight: FontWeight.w600),
                    ),
                    const SizedBox(width: 10),
                    Container(width: 1, height: 16, color: c.line),
                    const SizedBox(width: 4),
                    _HoverButton(
                      colors: c,
                      onTap: onDomainTap,
                      tooltip: 'Switch domain',
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _Dot(color: c.accent),
                            const SizedBox(width: 8),
                            Text(
                              'Computer Science',
                              style: vm(c.text, size: 12.5),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 12,
                              color: c.muted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ---- Centre: clock ----------------------------------------------
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                clock,
                style: vm(c.text, size: 22, letterSpacing: 0.4, height: 1),
              ),
              const SizedBox(height: 7),
              Text(
                date,
                style: vm(
                  c.muted,
                  size: 10,
                  weight: FontWeight.w600,
                  letterSpacing: 1.6,
                  height: 1,
                ),
              ),
            ],
          ),

          // ---- Right: telemetry + lock -------------------------------------
          Align(
            alignment: Alignment.centerRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _HoverButton(
                  colors: c,
                  onTap: onTelemetryTap,
                  tooltip: 'System status',
                  radius: 11,
                  child: Glass(
                    colors: c,
                    child: SizedBox(
                      height: 36,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(width: 12),
                          Text('CPU', style: vmLabel(c.muted)),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 32,
                            child: Text(
                              '${metrics.cpuUsagePercent.round()}%',
                              textAlign: TextAlign.right,
                              style: vm(
                                c.text,
                                size: 12.5,
                                weight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 46,
                            height: 20,
                            child: CustomPaint(
                              painter: Sparkline(cpuHistory, c.accent),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(width: 1, height: 18, color: c.line),
                          const SizedBox(width: 12),
                          Text('MEM', style: vmLabel(c.muted)),
                          const SizedBox(width: 8),
                          Text(
                            metrics.usedMemGb.toStringAsFixed(1),
                            style: vm(
                              c.text,
                              size: 12.5,
                              weight: FontWeight.w600,
                            ),
                          ),
                          Text(' GB', style: vm(c.muted, size: 12.5)),
                          const SizedBox(width: 8),
                          MiniBar(
                            value: metrics.memUsagePercent / 100,
                            color: MiniBar.levelColor(
                              c,
                              metrics.memUsagePercent / 100,
                              c.accent2,
                            ),
                            track: c.line,
                            width: 34,
                          ),
                          const SizedBox(width: 12),
                          Container(width: 1, height: 18, color: c.line),
                          const SizedBox(width: 10),
                          Tooltip(
                            message: dockerActive
                                ? 'Docker online'
                                : 'Docker stopped',
                            child: Row(
                              children: [
                                FaIcon(
                                  FontAwesomeIcons.docker,
                                  size: 14,
                                  color: c.muted,
                                ),
                                const SizedBox(width: 6),
                                _Dot(color: dockerActive ? c.ok : c.warn),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Tooltip(
                            message: aiConnected
                                ? 'Engin-LLM ready'
                                : 'Engin-LLM not connected',
                            child: Row(
                              children: [
                                EngiIcon(
                                  EngiGlyph.engin,
                                  size: 15,
                                  color: c.muted,
                                ),
                                const SizedBox(width: 6),
                                _Dot(
                                  color: aiConnected
                                      ? c.ok
                                      : c.muted.withValues(alpha: 0.6),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _HoverButton(
                  colors: c,
                  onTap: onBellTap,
                  tooltip: 'Notifications',
                  radius: 11,
                  child: Glass(
                    colors: c,
                    child: SizedBox(
                      width: 36,
                      height: 36,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Icon(
                            Icons.notifications_none_rounded,
                            size: 17,
                            color: c.muted,
                          ),
                          if (unreadNotifications > 0)
                            Positioned(
                              top: 6,
                              right: 6,
                              child: Container(
                                constraints: const BoxConstraints(minWidth: 14),
                                height: 14,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: c.accent,
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                child: Text(
                                  '$unreadNotifications',
                                  style: vm(
                                    c.onAccent,
                                    size: 9,
                                    weight: FontWeight.w700,
                                    height: 1,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _HoverButton(
                  colors: c,
                  onTap: onLockTap,
                  tooltip: 'Lock (exam mode)',
                  radius: 11,
                  child: Glass(
                    colors: c,
                    child: SizedBox(
                      width: 36,
                      height: 36,
                      child: Icon(
                        Icons.lock_outline_rounded,
                        size: 15,
                        color: c.muted,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// -----------------------------------------------------------------------
/// Small shared pieces
/// -----------------------------------------------------------------------
class _Dot extends StatelessWidget {
  final Color color;
  const _Dot({required this.color});

  @override
  Widget build(BuildContext context) => Container(
    width: 7,
    height: 7,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

/// A thin progress bar, e.g. memory usage.
class MiniBar extends StatelessWidget {
  final double value; // 0..1
  final Color color;
  final Color track;
  final double width;
  final double height;

  /// Usage colour: [normal] below 80%, amber from 80%, red from 90%.
  /// [fraction] is 0..1.
  static Color levelColor(DesktopColors c, double fraction, Color normal) {
    if (fraction >= 0.9) return c.err;
    if (fraction >= 0.8) return c.warn;
    return normal;
  }

  const MiniBar({
    super.key,
    required this.value,
    required this.color,
    required this.track,
    this.width = 34,
    this.height = 5,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: track,
        borderRadius: BorderRadius.circular(height),
      ),
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: value.clamp(0.0, 1.0),
        heightFactor: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(height),
          ),
        ),
      ),
    );
  }
}

/// A line chart of recent values (0..100). Optionally fills the area below.
class Sparkline extends CustomPainter {
  final List<double> values;
  final Color color;
  final Color? fill;
  final double strokeWidth;

  Sparkline(this.values, this.color, {this.fill, this.strokeWidth = 1.4});

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final step = size.width / (values.length - 1);
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final y =
          size.height - 2 - (values[i].clamp(0, 100) / 100) * (size.height - 4);
      i == 0 ? path.moveTo(0, y) : path.lineTo(i * step, y);
    }
    if (fill != null) {
      final area = Path.from(path)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(area, Paint()..color = fill!);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant Sparkline old) => true;
}

/// Adds a hover highlight, a click handler and a tooltip to any child.
class _HoverButton extends StatefulWidget {
  final DesktopColors colors;
  final Widget child;
  final VoidCallback onTap;
  final String tooltip;
  final double radius;

  const _HoverButton({
    required this.colors,
    required this.child,
    required this.onTap,
    required this.tooltip,
    this.radius = 7,
  });

  @override
  State<_HoverButton> createState() => _HoverButtonState();
}

class _HoverButtonState extends State<_HoverButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      waitDuration: const Duration(milliseconds: 600),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              color: _hover ? widget.colors.panel2 : Colors.transparent,
              borderRadius: BorderRadius.circular(widget.radius),
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
