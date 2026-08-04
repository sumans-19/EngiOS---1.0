import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:flutter/foundation.dart';

/// -----------------------------------------------------------------------
/// SystemStats
/// -----------------------------------------------------------------------
/// Lightweight value object surfaced to dashboard widgets.
/// -----------------------------------------------------------------------
class SystemStats {
  final double cpuUsagePercent;
  final double ramUsagePercent;
  final double totalRamMb;
  final double usedRamMb;
  final DateTime timestamp;

  const SystemStats({
    required this.cpuUsagePercent,
    required this.ramUsagePercent,
    required this.totalRamMb,
    required this.usedRamMb,
    required this.timestamp,
  });

  factory SystemStats.empty() => SystemStats(
        cpuUsagePercent: 0,
        ramUsagePercent: 0,
        totalRamMb: 0,
        usedRamMb: 0,
        timestamp: DateTime.now(),
      );

  @override
  String toString() =>
      'SystemStats(cpu: ${cpuUsagePercent.toStringAsFixed(1)}%, '
      'ram: ${ramUsagePercent.toStringAsFixed(1)}% '
      '(${usedRamMb.toStringAsFixed(0)}MB/${totalRamMb.toStringAsFixed(0)}MB))';
}

/// Result wrapper for any shell-backed operation, so the UI can inspect
/// success/failure without relying on exceptions for control flow.
class ProcessResult2 {
  final bool success;
  final int exitCode;
  final String stdout;
  final String stderr;
  final String? error;

  const ProcessResult2({
    required this.success,
    required this.exitCode,
    required this.stdout,
    required this.stderr,
    this.error,
  });

  factory ProcessResult2.failure(String error) => ProcessResult2(
        success: false,
        exitCode: -1,
        stdout: '',
        stderr: '',
        error: error,
      );
}

/// -----------------------------------------------------------------------
/// SystemService
/// -----------------------------------------------------------------------
/// Bridges the EngiOS Flutter shell to the underlying Linux host:
///   • Role spawning via the Python `spawn_role.py` control script
///   • Desktop application launching (code, gnome-terminal, docker, ...)
///   • Docker daemon health checks via systemd
///   • CPU / RAM telemetry for dashboard widgets (reads /proc when
///     available, falls back to mocked data on non-Linux platforms)
///
/// Exposed as a ChangeNotifier so widgets can `context.watch<SystemService>()`
/// and rebuild automatically whenever state changes.
/// -----------------------------------------------------------------------
class SystemService extends ChangeNotifier {
  static const String _tag = 'SystemService';

  // ---- Public observable state -----------------------------------------
  bool _isBusy = false;
  bool get isBusy => _isBusy;

  bool _dockerActive = false;
  bool get dockerActive => _dockerActive;

  SystemStats _lastStats = SystemStats.empty();
  SystemStats get lastStats => _lastStats;

  String? _lastError;
  String? get lastError => _lastError;

  final List<String> _logBuffer = <String>[];
  List<String> get logBuffer => List.unmodifiable(_logBuffer);

  Timer? _statsTimer;

  // Previous /proc/stat CPU sample, used to compute a delta-based
  // percentage rather than a noisy instantaneous snapshot.
  List<int>? _prevCpuSample;

  // -----------------------------------------------------------------
  // Logging helpers
  // -----------------------------------------------------------------
  void _log(String message, {bool isError = false}) {
    final stamped = '[${DateTime.now().toIso8601String()}] $message';
    _logBuffer.add(stamped);
    if (_logBuffer.length > 200) {
      _logBuffer.removeAt(0);
    }
    developer.log(message, name: _tag, level: isError ? 1000 : 800);
    if (kDebugMode) {
      // ignore: avoid_print
      print('${isError ? '[ERROR] ' : ''}$_tag: $message');
    }
  }

  void _setBusy(bool value) {
    _isBusy = value;
    notifyListeners();
  }

  // -----------------------------------------------------------------
  // spawnRole
  // -----------------------------------------------------------------
  /// Executes the EngiOS role-spawning control script for the given
  /// [mode] (e.g. "developer", "sysadmin", "kiosk").
  ///
  /// Tries the system-wide install path first
  /// (`/usr/share/engios/scripts/spawn_role.py`), then falls back to the
  /// user-local dev path (`~/EngiOS/scripts/roles/spawn_role.py`).
  Future<ProcessResult2> spawnRole(String mode) async {
    if (mode.trim().isEmpty) {
      const msg = 'spawnRole called with an empty mode';
      _log(msg, isError: true);
      _lastError = msg;
      notifyListeners();
      return ProcessResult2.failure(msg);
    }

    _setBusy(true);
    _lastError = null;

    final home = Platform.environment['HOME'] ?? '';
    final systemScript = '/usr/share/engios/scripts/spawn_role.py';
    final userScript = '$home/EngiOS/scripts/roles/spawn_role.py';

    final candidatePaths = <String>[systemScript, userScript];
    String? resolvedScript;

    for (final path in candidatePaths) {
      if (await File(path).exists()) {
        resolvedScript = path;
        break;
      }
    }

    if (resolvedScript == null) {
      final msg =
          'spawn_role.py not found at "$systemScript" or "$userScript"';
      _log(msg, isError: true);
      _lastError = msg;
      _setBusy(false);
      return ProcessResult2.failure(msg);
    }

    try {
      _log('Spawning role "$mode" via $resolvedScript');
      final result = await Process.run(
        'python3',
        [resolvedScript, mode],
        runInShell: false,
      );

      final stdoutStr = result.stdout.toString().trim();
      final stderrStr = result.stderr.toString().trim();

      if (stdoutStr.isNotEmpty) _log('spawnRole stdout: $stdoutStr');
      if (stderrStr.isNotEmpty) {
        _log('spawnRole stderr: $stderrStr', isError: true);
      }

      final success = result.exitCode == 0;
      if (!success) {
        _lastError = 'spawn_role.py exited with code ${result.exitCode}';
        _log(_lastError!, isError: true);
      }

      return ProcessResult2(
        success: success,
        exitCode: result.exitCode,
        stdout: stdoutStr,
        stderr: stderrStr,
      );
    } catch (e, stack) {
      final msg = 'Exception while spawning role "$mode": $e';
      _log(msg, isError: true);
      _log(stack.toString(), isError: true);
      _lastError = msg;
      return ProcessResult2.failure(msg);
    } finally {
      _setBusy(false);
    }
  }

  // -----------------------------------------------------------------
  // launchApp
  // -----------------------------------------------------------------
  /// Launches a desktop application asynchronously (fire-and-forget from
  /// the caller's perspective) using `Process.start`, so long-running GUI
  /// apps (VS Code, gnome-terminal, Docker Desktop, etc.) don't block the
  /// EngiOS shell while they run.
  ///
  /// [command] may include arguments, e.g. `"code ~/projects/engios"` or
  /// `"gnome-terminal"`.
  Future<ProcessResult2> launchApp(String command) async {
    if (command.trim().isEmpty) {
      const msg = 'launchApp called with an empty command';
      _log(msg, isError: true);
      _lastError = msg;
      notifyListeners();
      return ProcessResult2.failure(msg);
    }

    final parts = command.trim().split(RegExp(r'\s+'));
    final executable = parts.first;
    final args = parts.length > 1 ? parts.sublist(1) : <String>[];

    try {
      _log('Launching app: $executable ${args.join(' ')}');

      final process = await Process.start(
        executable,
        args,
        mode: ProcessStartMode.detached,
      );

      _log('Launched "$executable" with PID ${process.pid}');

      return ProcessResult2(
        success: true,
        exitCode: 0,
        stdout: 'Launched with PID ${process.pid}',
        stderr: '',
      );
    } on ProcessException catch (e) {
      final msg = 'Failed to launch "$executable": ${e.message}';
      _log(msg, isError: true);
      _lastError = msg;
      notifyListeners();
      return ProcessResult2.failure(msg);
    } catch (e, stack) {
      final msg = 'Unexpected error launching "$executable": $e';
      _log(msg, isError: true);
      _log(stack.toString(), isError: true);
      _lastError = msg;
      notifyListeners();
      return ProcessResult2.failure(msg);
    }
  }

  // -----------------------------------------------------------------
  // checkDockerStatus
  // -----------------------------------------------------------------
  /// Runs `systemctl is-active docker` and reports whether the Docker
  /// daemon unit is currently active. Updates [dockerActive] and notifies
  /// listeners regardless of outcome.
  Future<bool> checkDockerStatus() async {
    try {
      _log('Checking docker daemon status via systemctl');
      final result = await Process.run(
        'systemctl',
        ['is-active', 'docker'],
      );

      final status = result.stdout.toString().trim();
      final stderrStr = result.stderr.toString().trim();

      if (stderrStr.isNotEmpty) {
        _log('checkDockerStatus stderr: $stderrStr', isError: true);
      }

      // systemctl is-active exits 0 with "active" when running; any other
      // status ("inactive", "failed", "unknown") should read as false.
      _dockerActive = result.exitCode == 0 && status == 'active';
      _log('Docker status: $status (active=$_dockerActive)');
      _lastError = null;
      return _dockerActive;
    } catch (e, stack) {
      final msg = 'Failed to check docker status: $e';
      _log(msg, isError: true);
      _log(stack.toString(), isError: true);
      _lastError = msg;
      _dockerActive = false;
      return false;
    } finally {
      notifyListeners();
    }
  }

  // -----------------------------------------------------------------
  // getSystemStats
  // -----------------------------------------------------------------
  /// Returns current CPU and RAM utilization for dashboard widgets.
  ///
  /// On Linux, reads real values from `/proc/stat` (CPU, delta-based) and
  /// `/proc/meminfo` (RAM). On any other platform, or if `/proc` is
  /// unavailable/unreadable, falls back to a plausible mocked sample so
  /// the UI never breaks in development (e.g. on macOS/Windows).
  Future<SystemStats> getSystemStats() async {
    try {
      if (Platform.isLinux) {
        final cpu = await _readCpuUsageFromProc();
        final ram = await _readRamUsageFromProc();

        if (cpu != null && ram != null) {
          _lastStats = SystemStats(
            cpuUsagePercent: cpu,
            ramUsagePercent: ram.percent,
            totalRamMb: ram.totalMb,
            usedRamMb: ram.usedMb,
            timestamp: DateTime.now(),
          );
          notifyListeners();
          return _lastStats;
        }
      }

      // Fallback: mocked stats for non-Linux dev environments or read
      // failures, so widgets always have something sane to render.
      _lastStats = _mockStats();
      notifyListeners();
      return _lastStats;
    } catch (e, stack) {
      final msg = 'Failed to read system stats: $e';
      _log(msg, isError: true);
      _log(stack.toString(), isError: true);
      _lastError = msg;
      _lastStats = _mockStats();
      notifyListeners();
      return _lastStats;
    }
  }

  /// Starts a periodic timer that refreshes [lastStats] every [interval]
  /// and notifies listeners on each tick. Call [stopStatsPolling] to
  /// cancel, and be sure to do so in your widget's dispose().
  void startStatsPolling({Duration interval = const Duration(seconds: 2)}) {
    _statsTimer?.cancel();
    _statsTimer = Timer.periodic(interval, (_) => getSystemStats());
    _log('Started stats polling every ${interval.inSeconds}s');
  }

  void stopStatsPolling() {
    _statsTimer?.cancel();
    _statsTimer = null;
    _log('Stopped stats polling');
  }

  // -----------------------------------------------------------------
  // /proc readers (Linux only)
  // -----------------------------------------------------------------
  Future<double?> _readCpuUsageFromProc() async {
    try {
      final file = File('/proc/stat');
      if (!await file.exists()) return null;

      final lines = await file.readAsLines();
      final cpuLine = lines.firstWhere(
        (l) => l.startsWith('cpu '),
        orElse: () => '',
      );
      if (cpuLine.isEmpty) return null;

      // Format: cpu  user nice system idle iowait irq softirq steal guest guest_nice
      final values = cpuLine
          .substring(3)
          .trim()
          .split(RegExp(r'\s+'))
          .map((s) => int.tryParse(s) ?? 0)
          .toList();

      if (values.length < 4) return null;

      final idleTime = values[3] + (values.length > 4 ? values[4] : 0);
      final totalTime = values.fold<int>(0, (sum, v) => sum + v);

      if (_prevCpuSample == null) {
        // First sample: nothing to diff against yet. Store and return a
        // conservative estimate; the next poll will be accurate.
        _prevCpuSample = [totalTime, idleTime];
        return 0.0;
      }

      final prevTotal = _prevCpuSample![0];
      final prevIdle = _prevCpuSample![1];

      final totalDelta = totalTime - prevTotal;
      final idleDelta = idleTime - prevIdle;

      _prevCpuSample = [totalTime, idleTime];

      if (totalDelta <= 0) return 0.0;

      final usage = (1 - (idleDelta / totalDelta)) * 100;
      return usage.clamp(0.0, 100.0);
    } catch (e) {
      _log('Error reading /proc/stat: $e', isError: true);
      return null;
    }
  }

  Future<({double percent, double totalMb, double usedMb})?>
      _readRamUsageFromProc() async {
    try {
      final file = File('/proc/meminfo');
      if (!await file.exists()) return null;

      final lines = await file.readAsLines();
      final Map<String, int> memValues = {};

      for (final line in lines) {
        final match = RegExp(r'^(\w+):\s+(\d+)\s+kB').firstMatch(line);
        if (match != null) {
          memValues[match.group(1)!] = int.parse(match.group(2)!);
        }
      }

      final totalKb = memValues['MemTotal'];
      final availableKb = memValues['MemAvailable'];

      if (totalKb == null || availableKb == null || totalKb == 0) {
        return null;
      }

      final usedKb = totalKb - availableKb;
      final totalMb = totalKb / 1024;
      final usedMb = usedKb / 1024;
      final percent = (usedKb / totalKb) * 100;

      return (percent: percent.clamp(0.0, 100.0), totalMb: totalMb, usedMb: usedMb);
    } catch (e) {
      _log('Error reading /proc/meminfo: $e', isError: true);
      return null;
    }
  }

  SystemStats _mockStats() {
    final rand = DateTime.now().millisecondsSinceEpoch % 100;
    final cpu = 15 + (rand % 40).toDouble();
    const totalRam = 16384.0; // 16 GB mocked
    final usedRam = totalRam * (0.35 + (rand % 30) / 100);
    return SystemStats(
      cpuUsagePercent: cpu,
      ramUsagePercent: (usedRam / totalRam) * 100,
      totalRamMb: totalRam,
      usedRamMb: usedRam,
      timestamp: DateTime.now(),
    );
  }

  @override
  void dispose() {
    stopStatsPolling();
    super.dispose();
  }
}
