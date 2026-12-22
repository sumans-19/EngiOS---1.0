import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/system_telemetry.dart';

// ---------------------------------------------------------------------------
// SystemStats
// ---------------------------------------------------------------------------
// Lightweight value object surfaced to dashboard widgets.
// Kept for backward compatibility with cs_dashboard_screen.dart.
// ---------------------------------------------------------------------------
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

// ---------------------------------------------------------------------------
// SystemService
// ---------------------------------------------------------------------------
// Bridges the EngiOS Flutter shell to the underlying Linux host:
//   • Role spawning via the Python `spawn_role.py` control script
//   • Desktop application launching (code, gnome-terminal, docker, ...)
//   • Docker daemon health checks via systemd
//   • CPU / RAM / Disk telemetry for dashboard widgets (reads /proc when
//     available, falls back to mocked data on non-Linux platforms)
//   • Host info (OS name, kernel, hostname, uptime, architecture)
//   • SystemMetrics stream for real-time telemetry consumers
//
// Exposed as a ChangeNotifier so widgets can `context.watch<SystemService>()`
// and rebuild automatically whenever state changes.
// ---------------------------------------------------------------------------
class SystemService extends ChangeNotifier {
  static const String _tag = 'SystemService';

  // ---- Constructor ---------------------------------------------------------
  SystemService() {
    _appStopwatch.start();

    // Refresh the displayed uptime every second and recheck Docker
    // periodically so the status indicator reflects the live daemon state.
    _uptimeTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (timer.tick % 10 == 0) {
        checkDockerStatus();
      } else {
        notifyListeners();
      }
    });

    Future.microtask(() async {
      await initHostInfo();
      await checkDockerStatus();
    });
  }

  // ---- Public observable state ---------------------------------------------
  bool _isBusy = false;
  bool get isBusy => _isBusy;

  bool _dockerActive = false;
  bool get dockerActive => _dockerActive;

  final Stopwatch _appStopwatch = Stopwatch();
  Timer? _uptimeTimer;

  /// Time elapsed since this EngiOS process started, formatted as HH:MM:SS.
  String get appUptime {
    final elapsed = _appStopwatch.elapsed;
    final hours = elapsed.inHours.toString().padLeft(2, '0');
    final minutes = (elapsed.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (elapsed.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  SystemStats _lastStats = SystemStats.empty();
  SystemStats get lastStats => _lastStats;

  String? _lastError;
  String? get lastError => _lastError;

  final List<String> _logBuffer = <String>[];
  List<String> get logBuffer => List.unmodifiable(_logBuffer);

  // ---- Host info -----------------------------------------------------------
  HostInfo _hostInfo = HostInfo.unknown();
  HostInfo get hostInfo => _hostInfo;

  // ---- Metrics -------------------------------------------------------------
  SystemMetrics _lastMetrics = SystemMetrics.empty();
  SystemMetrics get lastMetrics => _lastMetrics;

  final _metricsController = StreamController<SystemMetrics>.broadcast();
  Stream<SystemMetrics> get metricsStream => _metricsController.stream;

  // ---- Internal state ------------------------------------------------------
  Timer? _statsTimer;

  // Windows telemetry: true while a PowerShell reading is running, so
  // polling never starts a second one on top of it.
  bool _windowsReadInFlight = false;

  // Delta-based CPU tracking (8-field /proc/stat parse).
  int _prevTotal = 0;
  int _prevIdle = 0;

  // -------------------------------------------------------------------------
  // Logging helpers
  // -------------------------------------------------------------------------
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

  // -------------------------------------------------------------------------
  // initHostInfo
  // -------------------------------------------------------------------------
  /// Reads host metadata (OS name, kernel, hostname, uptime, architecture)
  /// from the system and stores it in [hostInfo]. Notifies listeners when
  /// done. Safe to call multiple times; each call refreshes the data.
  Future<void> initHostInfo() async {
    try {
      if (Platform.isLinux) {
        // --- OS name from /etc/os-release -----------------------------------
        String osName = 'EngiOS (Arch Linux Base)';
        try {
          final osReleaseFile = File('/etc/os-release');
          if (await osReleaseFile.exists()) {
            final content = await osReleaseFile.readAsString();
            final match =
                RegExp(r'PRETTY_NAME="([^"]+)"').firstMatch(content);
            if (match != null) {
              osName = match.group(1)!;
            }
          }
        } catch (e) {
          _log('initHostInfo: could not read /etc/os-release: $e',
              isError: true);
        }

        // --- Kernel version from uname -r ------------------------------------
        String kernelVersion = 'unknown';
        try {
          final unameR =
              await Process.run('uname', ['-r'], runInShell: false);
          if (unameR.exitCode == 0) {
            kernelVersion = unameR.stdout.toString().trim();
          }
        } catch (e) {
          _log('initHostInfo: uname -r failed: $e', isError: true);
        }

        // --- Hostname --------------------------------------------------------
        final hostname = Platform.localHostname;

        // --- Uptime from /proc/uptime ----------------------------------------
        Duration uptime = Duration.zero;
        try {
          final uptimeFile = File('/proc/uptime');
          if (await uptimeFile.exists()) {
            final content = await uptimeFile.readAsString();
            final firstField = content.trim().split(RegExp(r'\s+')).first;
            final secs = double.tryParse(firstField);
            if (secs != null) {
              uptime = Duration(seconds: secs.toInt());
            }
          }
        } catch (e) {
          _log('initHostInfo: could not read /proc/uptime: $e', isError: true);
        }

        // --- Architecture from uname -m --------------------------------------
        String architecture = 'unknown';
        try {
          final unameM =
              await Process.run('uname', ['-m'], runInShell: false);
          if (unameM.exitCode == 0) {
            architecture = unameM.stdout.toString().trim();
          }
        } catch (e) {
          _log('initHostInfo: uname -m failed: $e', isError: true);
        }

        _hostInfo = HostInfo(
          osName: osName,
          kernelVersion: kernelVersion,
          hostname: hostname,
          uptime: uptime,
          architecture: architecture,
        );
      } else {
        // Non-Linux: safe mock defaults
        _hostInfo = HostInfo(
          osName: Platform.isWindows ? 'Windows (dev mode)' : 'macOS (dev mode)',
          kernelVersion: 'n/a',
          hostname: Platform.localHostname,
          uptime: Duration.zero,
          architecture: 'x86_64',
        );
      }
    } catch (e, stack) {
      _log('initHostInfo unexpected error: $e', isError: true);
      _log(stack.toString(), isError: true);
      _hostInfo = HostInfo.unknown();
    }

    notifyListeners();
    _log('initHostInfo complete: $_hostInfo');
  }

  // -------------------------------------------------------------------------
  // spawnRole
  // -------------------------------------------------------------------------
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

    final home = Platform.environment['HOME'] ??
        Platform.environment['USERPROFILE'] ??
        '';
    final systemScript = '/usr/share/engios/scripts/spawn_role.py';
    final userScript = '$home/EngiOS/scripts/roles/spawn_role.py';
    final devScript = '$home/EngiOS---1.0/scripts/roles/spawn_role.py';

    final currentDir = Directory.current.path;
    final relScript1 = '$currentDir/../scripts/roles/spawn_role.py';
    final relScript2 = '$currentDir/scripts/roles/spawn_role.py';

    final candidatePaths = <String>[
      relScript1,
      relScript2,
      devScript,
      userScript,
      systemScript,
    ];
    String? resolvedScript;

    for (final path in candidatePaths) {
      final f = File(path);
      if (await f.exists()) {
        resolvedScript = f.path;
        break;
      }
    }

    if (resolvedScript == null) {
      final msg = 'spawn_role.py not found in candidate paths: $candidatePaths';
      _log(msg, isError: true);
      _lastError = msg;
      _setBusy(false);
      return ProcessResult2.failure(msg);
    }

    final pythonExe = Platform.isWindows ? 'python' : 'python3';

    try {
      _log('Spawning role "$mode" via $resolvedScript ($pythonExe)');
      final result = await Process.run(
        pythonExe,
        [resolvedScript, mode],
        runInShell: Platform.isWindows,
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

  // -------------------------------------------------------------------------
  // launchApp
  // -------------------------------------------------------------------------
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

  // -------------------------------------------------------------------------
  // checkDockerStatus
  // -------------------------------------------------------------------------
  /// Runs `systemctl is-active docker` and reports whether the Docker
  /// daemon unit is currently active. Updates [dockerActive] and notifies
  /// listeners regardless of outcome.
  Future<bool> checkDockerStatus() async {
    try {
      _log('Checking Docker daemon availability');

      // `docker info` talks to the daemon, so this verifies that Docker is
      // actually reachable rather than merely checking whether a service
      // unit exists. It also works for rootless Docker and non-Linux dev hosts.
      final result = await Process.run(
        'docker',
        ['info', '--format', '{{.ServerVersion}}'],
        runInShell: false,
      );

      final serverVersion = result.stdout.toString().trim();
      final stderrStr = result.stderr.toString().trim();

      if (stderrStr.isNotEmpty && result.exitCode != 0) {
        _log('Docker check: $stderrStr');
      }

      _dockerActive = result.exitCode == 0 && serverVersion.isNotEmpty;
      _log(
        'Docker status: ${_dockerActive ? 'ONLINE' : 'OFFLINE'}'
        '${_dockerActive ? ' (server $serverVersion)' : ''}',
      );
      return _dockerActive;
    } catch (e) {
      // Missing Docker CLI, a stopped daemon, or an unreachable socket all
      // correctly result in an OFFLINE state.
      _dockerActive = false;
      _log('Docker is unavailable: $e');
      return false;
    } finally {
      notifyListeners();
    }
  }

  // -------------------------------------------------------------------------
  // getSystemStats
  // -------------------------------------------------------------------------
  /// Returns current CPU, RAM, and disk utilization for dashboard widgets.
  ///
  /// On Linux, reads real values from `/proc/stat` (CPU, delta-based),
  /// `/proc/meminfo` (RAM), and `df -P /` (disk). On Windows, reads real
  /// values through one PowerShell/CIM call (see [_readWindowsMetrics]).
  /// On any other platform,
  /// or if `/proc` is unavailable/unreadable, falls back to a plausible
  /// mocked sample so the UI never breaks in development (e.g. macOS/Windows).
  ///
  /// Also populates [lastMetrics] and emits to [metricsStream].
  Future<SystemStats> getSystemStats() async {
    try {
      if (Platform.isLinux) {
        final cpu = await _readCpuPercent();
        final ram = await _readRamUsageFromProc();
        final disk = await _readDiskUsagePercent();

        if (ram != null) {
          final totalKb = ram.totalKb;
          final usedKb = ram.usedKb;
          final availKb = ram.availKb;
          final memPct = ram.percent;

          _lastStats = SystemStats(
            cpuUsagePercent: cpu,
            ramUsagePercent: memPct,
            totalRamMb: totalKb / 1024,
            usedRamMb: usedKb / 1024,
            timestamp: DateTime.now(),
          );

          final metrics = SystemMetrics(
            cpuUsagePercent: cpu,
            totalMemBytes: totalKb * 1024,
            usedMemBytes: usedKb * 1024,
            availableMemBytes: availKb * 1024,
            memUsagePercent: memPct,
            diskUsagePercent: disk,
            isDockerRunning: _dockerActive,
            timestamp: DateTime.now(),
          );
          _lastMetrics = metrics;
          _metricsController.add(metrics);

          notifyListeners();
          return _lastStats;
        }
      }

      if (Platform.isWindows) {
        // A reading is already running: keep the last values for this tick.
        if (_windowsReadInFlight) return _lastStats;
        final win = await _readWindowsMetrics();
        if (win != null) {
          _lastStats = SystemStats(
            cpuUsagePercent: win.cpuUsagePercent,
            ramUsagePercent: win.memUsagePercent,
            totalRamMb: win.totalMemBytes / (1024 * 1024),
            usedRamMb: win.usedMemBytes / (1024 * 1024),
            timestamp: DateTime.now(),
          );
          _lastMetrics = win;
          _metricsController.add(win);
          notifyListeners();
          return _lastStats;
        }
      }

      // Fallback: mocked stats for non-Linux dev environments or read
      // failures, so widgets always have something sane to render.
      _lastStats = _mockStats();
      final mock = _mockMetrics();
      _lastMetrics = mock;
      _metricsController.add(mock);
      notifyListeners();
      return _lastStats;
    } catch (e, stack) {
      final msg = 'Failed to read system stats: $e';
      _log(msg, isError: true);
      _log(stack.toString(), isError: true);
      _lastError = msg;
      _lastStats = _mockStats();
      final mock = _mockMetrics();
      _lastMetrics = mock;
      _metricsController.add(mock);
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

  // -------------------------------------------------------------------------
  // /proc readers (Linux only)
  // -------------------------------------------------------------------------

  /// Reads CPU usage as a percentage using an 8-field delta calculation.
  ///
  /// /proc/stat line format:
  ///   cpu user nice system idle iowait irq softirq steal
  ///   (indices 0..7 after stripping the "cpu" label)
  ///
  /// idle  = values[3] (idle) + values[4] (iowait)
  /// total = sum of all 8 fields
  /// usage = (deltaTotal - deltaIdle) / deltaTotal * 100
  Future<double> _readCpuPercent() async {
    try {
      final file = File('/proc/stat');
      if (!await file.exists()) return 0.0;

      final lines = await file.readAsLines();
      final cpuLine = lines.firstWhere(
        (l) => l.startsWith('cpu '),
        orElse: () => '',
      );
      if (cpuLine.isEmpty) return 0.0;

      // Strip the leading "cpu" label and parse up to 8 numeric fields.
      final raw = cpuLine.substring(3).trim().split(RegExp(r'\s+'));
      final values = raw.take(8).map((s) => int.tryParse(s) ?? 0).toList();

      if (values.length < 5) return 0.0;

      // idle = idle + iowait (fields 3 & 4)
      final idleTime = values[3] + values[4];
      final totalTime = values.fold<int>(0, (sum, v) => sum + v);

      if (_prevTotal == 0 && _prevIdle == 0) {
        // First sample: store baseline, return 0 (not enough data to diff).
        _prevTotal = totalTime;
        _prevIdle = idleTime;
        return 0.0;
      }

      final deltaTotal = totalTime - _prevTotal;
      final deltaIdle = idleTime - _prevIdle;

      _prevTotal = totalTime;
      _prevIdle = idleTime;

      if (deltaTotal <= 0) return 0.0;

      final usage = ((deltaTotal - deltaIdle) / deltaTotal) * 100;
      return usage.clamp(0.0, 100.0);
    } catch (e) {
      _log('Error reading /proc/stat: $e', isError: true);
      return 0.0;
    }
  }

  Future<({double percent, int totalKb, int usedKb, int availKb})?>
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
      final percent = (usedKb / totalKb) * 100;

      return (
        percent: percent.clamp(0.0, 100.0),
        totalKb: totalKb,
        usedKb: usedKb,
        availKb: availableKb,
      );
    } catch (e) {
      _log('Error reading /proc/meminfo: $e', isError: true);
      return null;
    }
  }

  /// Reads disk usage percentage for the root filesystem using `df -P /`.
  ///
  /// Parses the POSIX-format output; the 5th field (Use%) in the data row
  /// contains the percentage with a trailing `%` character which is stripped.
  /// Returns `null` on non-Linux platforms or on any parse/process failure.
  Future<double?> _readDiskUsagePercent() async {
    if (!Platform.isLinux) return null;
    try {
      final result = await Process.run('df', ['-P', '/'], runInShell: false);
      if (result.exitCode != 0) return null;

      final lines = result.stdout.toString().trim().split('\n');
      // First line is the header; the data row is the second line.
      if (lines.length < 2) return null;

      final fields = lines[1].trim().split(RegExp(r'\s+'));
      // POSIX df -P fields: Filesystem 1024-blocks Used Available Capacity% Mounted
      if (fields.length < 5) return null;

      final useField = fields[4].replaceAll('%', '');
      final pct = double.tryParse(useField);
      return pct?.clamp(0.0, 100.0);
    } catch (e) {
      _log('Error reading disk usage via df: $e', isError: true);
      return null;
    }
  }

  // -------------------------------------------------------------------------
  // Mock fallbacks
  // -------------------------------------------------------------------------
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

  /// Windows: CPU load, memory, system drive usage, uptime and OS name in a
  /// single PowerShell call. Returns null if PowerShell or CIM is not
  /// available, so getSystemStats falls back to mock data as before.
  /// Also keeps [hostInfo]'s uptime and OS name up to date.
  Future<SystemMetrics?> _readWindowsMetrics() async {
    const script = r'''
$ErrorActionPreference = 'Stop'
$c = (Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average
$o = Get-CimInstance Win32_OperatingSystem
$d = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='$($env:SystemDrive)'"
$up = [int]((Get-Date) - $o.LastBootUpTime).TotalSeconds
"$c|$($o.TotalVisibleMemorySize)|$($o.FreePhysicalMemory)|$($d.Size)|$($d.FreeSpace)|$up|$($o.Caption)"
''';
    _windowsReadInFlight = true;
    try {
      final r = await Process.run(
        'powershell',
        ['-NoProfile', '-NonInteractive', '-Command', script],
      );
      if (r.exitCode != 0) {
        _log('Windows telemetry failed: ${r.stderr}', isError: true);
        return null;
      }
      final f = (r.stdout as String).trim().split('|');
      if (f.length < 7) return null;

      final cpu = double.tryParse(f[0]) ?? 0;
      final totalKb = int.tryParse(f[1]);
      final freeKb = int.tryParse(f[2]);
      final diskSize = double.tryParse(f[3]);
      final diskFree = double.tryParse(f[4]);
      final upSeconds = int.tryParse(f[5]);
      final caption = f.sublist(6).join('|').trim();
      if (totalKb == null || freeKb == null || totalKb == 0) return null;

      final usedKb = totalKb - freeKb;
      final diskPct = (diskSize != null && diskFree != null && diskSize > 0)
          ? ((diskSize - diskFree) / diskSize) * 100
          : null;

      _hostInfo = _hostInfo.copyWith(
        osName: caption.isEmpty ? null : caption,
        uptime: upSeconds != null ? Duration(seconds: upSeconds) : null,
      );

      return SystemMetrics(
        cpuUsagePercent: cpu.clamp(0.0, 100.0),
        totalMemBytes: totalKb * 1024,
        usedMemBytes: usedKb * 1024,
        availableMemBytes: freeKb * 1024,
        memUsagePercent: ((usedKb / totalKb) * 100).clamp(0.0, 100.0),
        diskUsagePercent: diskPct?.clamp(0.0, 100.0),
        isDockerRunning: _dockerActive,
        timestamp: DateTime.now(),
      );
    } catch (e) {
      _log('Windows telemetry unavailable: $e', isError: true);
      return null;
    } finally {
      _windowsReadInFlight = false;
    }
  }

  SystemMetrics _mockMetrics() {
    final rand = DateTime.now().millisecondsSinceEpoch % 100;
    final cpu = 15.0 + (rand % 40);
    const totalBytes = 17179869184; // 16 GB
    final usedBytes = (totalBytes * (0.35 + (rand % 30) / 100)).toInt();
    final availBytes = totalBytes - usedBytes;
    final memPct = (usedBytes / totalBytes) * 100;
    final diskPct = 30.0 + (rand % 50);
    return SystemMetrics(
      cpuUsagePercent: cpu,
      totalMemBytes: totalBytes,
      usedMemBytes: usedBytes,
      availableMemBytes: availBytes,
      memUsagePercent: memPct.clamp(0.0, 100.0),
      diskUsagePercent: diskPct.clamp(0.0, 100.0),
      isDockerRunning: _dockerActive,
      timestamp: DateTime.now(),
    );
  }

  // -------------------------------------------------------------------------
  // dispose
  // -------------------------------------------------------------------------
  @override
  void dispose() {
    _uptimeTimer?.cancel();
    _uptimeTimer = null;
    _appStopwatch.stop();
    stopStatsPolling();
    _metricsController.close();
    super.dispose();
  }
}
