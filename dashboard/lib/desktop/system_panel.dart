import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/system_telemetry.dart';
import '../theme/app_theme.dart';
import 'desktop_theme.dart';
import 'top_bar.dart' show Glass, MiniBar, Sparkline;
import 'wallpaper.dart';

/// -----------------------------------------------------------------------
/// SystemPanel: opens from the telemetry readout in the top bar.
/// Processor graph, memory, disk, services, toolchain, theme and wallpaper.
/// -----------------------------------------------------------------------
class SystemPanel extends StatefulWidget {
  final DesktopColors colors;
  final SystemMetrics metrics;
  final List<double> cpuHistory;
  final HostInfo host;
  final String sessionUptime;

  final bool dockerActive;
  final bool dockerBusy;
  final ValueChanged<bool> onDockerToggle; // true = start, false = stop

  /// Hard-coded for now: there is no Ollama check in the backend yet.
  final bool aiConnected;

  final DesktopWallpaper wallpaper;
  final ValueChanged<DesktopWallpaper> onWallpaper;
  final VoidCallback onOpenSystemMonitor;

  const SystemPanel({
    super.key,
    required this.colors,
    required this.metrics,
    required this.cpuHistory,
    required this.host,
    required this.sessionUptime,
    required this.dockerActive,
    required this.dockerBusy,
    required this.onDockerToggle,
    required this.aiConnected,
    required this.wallpaper,
    required this.onWallpaper,
    required this.onOpenSystemMonitor,
  });

  @override
  State<SystemPanel> createState() => _SystemPanelState();
}

class _SystemPanelState extends State<SystemPanel> {
  // Same toolchain detection as the previous dashboard.
  String _nodeVersion = 'Detecting...';
  String _pythonVersion = 'Detecting...';
  String _gccVersion = 'Detecting...';

  @override
  void initState() {
    super.initState();
    _detectToolchain();
  }

  Future<void> _detectToolchain() async {
    final node = await _versionOf('node', ['--version']);
    final python = await _versionOf('python3', ['--version']);
    final gcc = await _versionOf('gcc', ['-dumpversion']);

    if (!mounted) return;
    setState(() {
      _nodeVersion = node ?? 'Not detected';
      _pythonVersion = python ?? 'Not detected';
      _gccVersion = gcc != null ? 'GCC $gcc' : 'Not detected';
    });
  }

  Future<String?> _versionOf(String executable, List<String> args) async {
    try {
      final result = await Process.run(executable, args);
      if (result.exitCode != 0) return null;
      final out = (result.stdout.toString() + result.stderr.toString()).trim();
      return out.split('\n').first;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.colors;
    final m = widget.metrics;
    Widget divider() => Container(
      height: 1,
      color: c.line,
      margin: const EdgeInsets.symmetric(vertical: 14),
    );

    return SizedBox(
      width: 370,
      child: Glass(
        colors: c,
        radius: 16,
        blur: 30,
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Row(
              children: [
                Text(
                  'System',
                  style: vm(c.text, size: 13, weight: FontWeight.w600),
                ),
                const Spacer(),
                Text(
                  '${widget.host.hostname} · up ${widget.sessionUptime}',
                  style: vm(c.muted, size: 11),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Processor
            Row(
              children: [
                Text('PROCESSOR', style: vmLabel(c.muted)),
                const Spacer(),
                Text(
                  '${m.cpuUsagePercent.round()}%',
                  style: vm(c.text, size: 11, weight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 56,
              width: double.infinity,
              child: CustomPaint(
                painter: Sparkline(
                  widget.cpuHistory,
                  c.accent,
                  fill: c.accentSoft,
                  strokeWidth: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${Platform.numberOfProcessors} cores · last ${widget.cpuHistory.length * 2} s',
              style: vm(c.muted, size: 10.5),
            ),
            const SizedBox(height: 14),

            // Memory + disk
            _barRow(
              c,
              'Memory',
              m.memUsagePercent / 100,
              c.accent,
              '${m.usedMemGb.toStringAsFixed(1)} / ${m.totalMemGb.toStringAsFixed(0)} GB',
            ),
            const SizedBox(height: 10),
            _barRow(
              c,
              'Disk',
              (m.diskUsagePercent ?? 0) / 100,
              c.accent2,
              m.diskUsagePercent == null
                  ? 'unknown'
                  : '${m.diskUsagePercent!.round()}% used',
            ),
            divider(),

            // Services
            Text('SERVICES', style: vmLabel(c.muted)),
            const SizedBox(height: 12),
            _serviceRow(
              c,
              'Docker',
              widget.dockerBusy
                  ? 'working…'
                  : (widget.dockerActive ? 'online' : 'stopped'),
              widget.dockerActive ? c.ok : c.warn,
              trailing: Switch(
                value: widget.dockerActive,
                onChanged: widget.dockerBusy ? null : widget.onDockerToggle,
                activeThumbColor: Colors.white,
                activeTrackColor: c.ok,
                inactiveThumbColor: Colors.white,
                inactiveTrackColor: c.line,
                trackOutlineColor: const WidgetStatePropertyAll(
                  Colors.transparent,
                ),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
            const SizedBox(height: 10),
            _serviceRow(
              c,
              'Engin-LLM (Ollama)',
              widget.aiConnected ? 'ready' : 'not connected',
              widget.aiConnected ? c.ok : c.muted.withValues(alpha: 0.6),
            ),
            divider(),

            // Toolchain
            Text('TOOLCHAIN', style: vmLabel(c.muted)),
            const SizedBox(height: 10),
            _toolRow(c, 'Node', _nodeVersion),
            _toolRow(c, 'Python', _pythonVersion),
            _toolRow(c, 'GCC', _gccVersion),
            divider(),

            // Theme (same themes and provider as the start screen picker)
            Text('THEME', style: vmLabel(c.muted)),
            const SizedBox(height: 10),
            _themePicker(c),
            divider(),

            // Wallpaper
            Text('WALLPAPER', style: vmLabel(c.muted)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _wallpaperTile(c, DesktopWallpaper.aurora, 'Aurora'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _wallpaperTile(
                    c,
                    DesktopWallpaper.stardust,
                    'Stardust',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // System monitor
            SizedBox(
              width: double.infinity,
              height: 36,
              child: OutlinedButton(
                onPressed: widget.onOpenSystemMonitor,
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: c.line),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  foregroundColor: c.text,
                ),
                child: Text('Open System Monitor', style: vm(c.text, size: 12)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _barRow(
    DesktopColors c,
    String label,
    double value,
    Color color,
    String trailing,
  ) {
    return Row(
      children: [
        SizedBox(width: 62, child: Text(label, style: vm(c.muted, size: 12))),
        Expanded(
          child: MiniBar(
            value: value,
            color: MiniBar.levelColor(c, value, color),
            track: c.line,
            width: double.infinity,
            height: 6,
          ),
        ),
        SizedBox(
          width: 100,
          child: Text(
            trailing,
            textAlign: TextAlign.right,
            style: vm(c.text, size: 12),
          ),
        ),
      ],
    );
  }

  Widget _serviceRow(
    DesktopColors c,
    String name,
    String state,
    Color dot, {
    Widget? trailing,
  }) {
    return SizedBox(
      height: 24,
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(name, style: vm(c.text, size: 12.5))),
          Text(state, style: vm(c.muted, size: 11)),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            Transform.scale(scale: 0.75, child: trailing),
          ],
        ],
      ),
    );
  }

  /// Four swatches, one per EngiOS theme. Uses EngiOSThemeProvider.setTheme,
  /// exactly like the theme menu on the start screen.
  Widget _themePicker(DesktopColors c) {
    final provider = context.watch<EngiOSThemeProvider>();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: EngiOSTheme.values.map((t) {
        final option = EngiOSPalette.themes[t]!;
        final selected = provider.selectedTheme == t;
        return MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: () => provider.setTheme(t),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 160,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: selected ? c.accentSoft : c.panel2,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: selected ? c.accent : c.line,
                  width: selected ? 1.4 : 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: option.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      option.name,
                      overflow: TextOverflow.ellipsis,
                      style: vm(selected ? c.text : c.muted, size: 11),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _toolRow(DesktopColors c, String name, String version) {
    final missing = version == 'Not detected';
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(width: 62, child: Text(name, style: vm(c.muted, size: 12))),
          Expanded(
            child: Text(
              version,
              style: vm(missing ? c.warn : c.text, size: 12),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _wallpaperTile(DesktopColors c, DesktopWallpaper w, String label) {
    final on = widget.wallpaper == w;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => widget.onWallpaper(w),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: on ? c.accentSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: on ? c.accent : c.line, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  height: 62,
                  width: double.infinity,
                  child: DesktopWallpaperView(colors: c, wallpaper: w),
                ),
              ),
              const SizedBox(height: 7),
              Text(label, style: vm(c.text, size: 11.5)),
            ],
          ),
        ),
      ),
    );
  }
}
