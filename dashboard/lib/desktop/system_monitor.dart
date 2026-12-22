import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../models/system_telemetry.dart';
import 'desktop_theme.dart';
import 'top_bar.dart' show MiniBar, Sparkline;

/// -----------------------------------------------------------------------
/// SystemMonitorBody: EngiOS's own system monitor, shown in a desktop
/// window. No external app needed.
///
/// CPU, memory and disk come from SystemService's metrics, the same
/// numbers as the top bar. Note: on Windows, SystemService sends mock
/// values (dev mode); on EngiOS (Linux) they are real.
///
/// The process list is read here with `ps` (Linux) or `tasklist`
/// (Windows). It is read-only and does not touch SystemService.
/// -----------------------------------------------------------------------
class SystemMonitorBody extends StatefulWidget {
  final DesktopColors colors;
  final SystemMetrics metrics;
  final List<double> cpuHistory;
  final HostInfo host;
  final String sessionUptime;

  const SystemMonitorBody({
    super.key,
    required this.colors,
    required this.metrics,
    required this.cpuHistory,
    required this.host,
    required this.sessionUptime,
  });

  @override
  State<SystemMonitorBody> createState() => _SystemMonitorBodyState();
}

class _Proc {
  final String name;
  final int pid;
  final double? cpu; // percent, Linux only
  final double memMb;
  const _Proc(this.name, this.pid, this.cpu, this.memMb);
}

enum _SortBy { cpu, memory }

class _SystemMonitorBodyState extends State<SystemMonitorBody> {
  Timer? _timer;
  List<_Proc> _procs = const [];
  bool _loading = true;
  String? _procError;
  _SortBy _sort = _SortBy.cpu;

  @override
  void initState() {
    super.initState();
    // Windows has no CPU % per process in tasklist, so sort by memory there.
    if (Platform.isWindows) _sort = _SortBy.memory;
    _readProcesses();
    _timer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => _readProcesses(),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _readProcesses() async {
    try {
      final list = Platform.isWindows
          ? await _readWindows()
          : await _readUnix();
      if (!mounted) return;
      setState(() {
        _procs = list;
        _loading = false;
        _procError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _procError = 'Could not read processes';
      });
    }
  }

  Future<List<_Proc>> _readUnix() async {
    final r = await Process.run('ps', ['-eo', 'pid=,pcpu=,rss=,comm=']);
    if (r.exitCode != 0) throw Exception(r.stderr);
    final out = <_Proc>[];
    for (final line in (r.stdout as String).split('\n')) {
      final parts = line.trim().split(RegExp(r'\s+'));
      if (parts.length < 4) continue;
      final pid = int.tryParse(parts[0]);
      final cpu = double.tryParse(parts[1]);
      final rssKb = double.tryParse(parts[2]);
      if (pid == null || cpu == null || rssKb == null) continue;
      out.add(_Proc(parts.sublist(3).join(' '), pid, cpu, rssKb / 1024));
    }
    return out;
  }

  Future<List<_Proc>> _readWindows() async {
    final r = await Process.run('tasklist', [
      '/fo',
      'csv',
      '/nh',
    ], runInShell: true);
    if (r.exitCode != 0) throw Exception(r.stderr);
    final out = <_Proc>[];
    final row = RegExp(r'"([^"]*)"');
    for (final line in (r.stdout as String).split('\n')) {
      final f = row.allMatches(line).map((m) => m.group(1)!).toList();
      if (f.length < 5) continue;
      final pid = int.tryParse(f[1]);
      final memKb = double.tryParse(f[4].replaceAll(RegExp(r'[^0-9]'), ''));
      if (pid == null || memKb == null) continue;
      out.add(_Proc(f[0], pid, null, memKb / 1024));
    }
    return out;
  }

  List<_Proc> get _sorted {
    final list = List<_Proc>.of(_procs);
    if (_sort == _SortBy.cpu) {
      list.sort((a, b) => (b.cpu ?? 0).compareTo(a.cpu ?? 0));
    } else {
      list.sort((a, b) => b.memMb.compareTo(a.memMb));
    }
    return list.take(40).toList();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.colors;
    final m = widget.metrics;
    final disk = m.diskUsagePercent;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary tiles
          Row(
            children: [
              Expanded(
                child: _tile(
                  c,
                  'CPU',
                  '${m.cpuUsagePercent.toStringAsFixed(0)}%',
                  '${Platform.numberOfProcessors} cores',
                  child: SizedBox(
                    width: double.infinity,
                    height: 34,
                    child: CustomPaint(
                      painter: Sparkline(
                        widget.cpuHistory,
                        c.accent,
                        fill: c.accentSoft,
                        strokeWidth: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _tile(
                  c,
                  'MEMORY',
                  '${m.usedMemGb.toStringAsFixed(1)} GB',
                  'of ${m.totalMemGb.toStringAsFixed(1)} GB',
                  child: MiniBar(
                    value: m.memUsagePercent / 100,
                    color: MiniBar.levelColor(
                      c,
                      m.memUsagePercent / 100,
                      c.accent2,
                    ),
                    track: c.line,
                    width: double.infinity,
                    height: 6,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _tile(
                  c,
                  'DISK',
                  disk == null ? '—' : '${disk.toStringAsFixed(0)}%',
                  'used on /',
                  child: MiniBar(
                    value: (disk ?? 0) / 100,
                    color: MiniBar.levelColor(c, (disk ?? 0) / 100, c.accent),
                    track: c.line,
                    width: double.infinity,
                    height: 6,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${widget.host.hostname} · ${widget.host.osName} · up ${widget.host.uptimeLabel} · session ${widget.sessionUptime}',
            overflow: TextOverflow.ellipsis,
            style: vm(c.muted, size: 10.5),
          ),
          const SizedBox(height: 14),

          // Process list header
          Row(
            children: [
              Text('PROCESSES', style: vmLabel(c.muted)),
              const SizedBox(width: 8),
              Text('${_procs.length}', style: vm(c.muted, size: 10.5)),
              const Spacer(),
              if (!Platform.isWindows) ...[
                _sortChip(c, 'CPU', _SortBy.cpu),
                const SizedBox(width: 6),
              ],
              _sortChip(c, 'Memory', _SortBy.memory),
            ],
          ),
          const SizedBox(height: 8),
          _procHeader(c),
          Container(height: 1, color: c.line),
          Expanded(child: _procList(c)),
        ],
      ),
    );
  }

  Widget _tile(
    DesktopColors c,
    String label,
    String value,
    String sub, {
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.panel2,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: vmLabel(c.muted)),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(value, style: vm(c.text, size: 18, weight: FontWeight.w600)),
              const SizedBox(width: 6),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    sub,
                    overflow: TextOverflow.ellipsis,
                    style: vm(c.muted, size: 10.5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 34,
            child: Align(alignment: Alignment.bottomLeft, child: child),
          ),
        ],
      ),
    );
  }

  Widget _sortChip(DesktopColors c, String label, _SortBy value) {
    final on = _sort == value;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => setState(() => _sort = value),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: on ? c.accentSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: on ? c.accent : c.line),
          ),
          child: Text(label, style: vm(on ? c.text : c.muted, size: 10.5)),
        ),
      ),
    );
  }

  Widget _procHeader(DesktopColors c) {
    final s = vm(c.muted, size: 10.5, weight: FontWeight.w600);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text('Name', style: s)),
          SizedBox(
            width: 70,
            child: Text('PID', textAlign: TextAlign.right, style: s),
          ),
          if (!Platform.isWindows)
            SizedBox(
              width: 70,
              child: Text('CPU', textAlign: TextAlign.right, style: s),
            ),
          SizedBox(
            width: 90,
            child: Text('Memory', textAlign: TextAlign.right, style: s),
          ),
        ],
      ),
    );
  }

  Widget _procList(DesktopColors c) {
    if (_loading) {
      return Center(
        child: Text('Reading processes…', style: vm(c.muted, size: 11.5)),
      );
    }
    if (_procError != null) {
      return Center(child: Text(_procError!, style: vm(c.muted, size: 11.5)));
    }
    final rows = _sorted;
    return ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: rows.length,
      itemBuilder: (context, i) {
        final p = rows[i];
        return Container(
          height: 26,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: c.line.withValues(alpha: 0.5)),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  p.name,
                  overflow: TextOverflow.ellipsis,
                  style: vm(c.text, size: 11.5),
                ),
              ),
              SizedBox(
                width: 70,
                child: Text(
                  '${p.pid}',
                  textAlign: TextAlign.right,
                  style: vm(c.muted, size: 11),
                ),
              ),
              if (!Platform.isWindows)
                SizedBox(
                  width: 70,
                  child: Text(
                    '${(p.cpu ?? 0).toStringAsFixed(1)}%',
                    textAlign: TextAlign.right,
                    style: vm((p.cpu ?? 0) > 20 ? c.warn : c.text, size: 11),
                  ),
                ),
              SizedBox(
                width: 90,
                child: Text(
                  p.memMb >= 1024
                      ? '${(p.memMb / 1024).toStringAsFixed(1)} GB'
                      : '${p.memMb.toStringAsFixed(0)} MB',
                  textAlign: TextAlign.right,
                  style: vm(c.text, size: 11),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
