// ignore_for_file: avoid_classes_with_only_static_members

/// Immutable model classes for system telemetry data.
/// Pure Dart – no Flutter or package imports required.

// ---------------------------------------------------------------------------
// HostInfo
// ---------------------------------------------------------------------------

class HostInfo {
  final String osName;
  final String kernelVersion;
  final String hostname;
  final Duration uptime;
  final String architecture;

  const HostInfo({
    required this.osName,
    required this.kernelVersion,
    required this.hostname,
    required this.uptime,
    required this.architecture,
  });

  factory HostInfo.unknown() => const HostInfo(
        osName: 'Unknown OS',
        kernelVersion: 'Unknown Kernel',
        hostname: 'unknown-host',
        uptime: Duration.zero,
        architecture: 'unknown',
      );

  HostInfo copyWith({
    String? osName,
    String? kernelVersion,
    String? hostname,
    Duration? uptime,
    String? architecture,
  }) {
    return HostInfo(
      osName: osName ?? this.osName,
      kernelVersion: kernelVersion ?? this.kernelVersion,
      hostname: hostname ?? this.hostname,
      uptime: uptime ?? this.uptime,
      architecture: architecture ?? this.architecture,
    );
  }

  /// Formats the uptime Duration into a human-readable label.
  /// - >= 1 hour  → "Xh Ym"
  /// - >= 1 minute → "Xm Ys"
  /// - otherwise  → "Xs"
  String get uptimeLabel {
    final totalSeconds = uptime.inSeconds;
    if (totalSeconds < 0) return '0s';

    final hours = uptime.inHours;
    final minutes = uptime.inMinutes.remainder(60);
    final seconds = uptime.inSeconds.remainder(60);

    if (hours > 0) {
      return '${hours}h ${minutes}m';
    } else if (minutes > 0) {
      return '${minutes}m ${seconds}s';
    } else {
      return '${totalSeconds}s';
    }
  }

  @override
  String toString() =>
      'HostInfo(osName: $osName, kernelVersion: $kernelVersion, '
      'hostname: $hostname, uptime: $uptimeLabel, architecture: $architecture)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HostInfo &&
          runtimeType == other.runtimeType &&
          osName == other.osName &&
          kernelVersion == other.kernelVersion &&
          hostname == other.hostname &&
          uptime == other.uptime &&
          architecture == other.architecture;

  @override
  int get hashCode => Object.hash(
        osName,
        kernelVersion,
        hostname,
        uptime,
        architecture,
      );
}

// ---------------------------------------------------------------------------
// SystemMetrics
// ---------------------------------------------------------------------------

class SystemMetrics {
  final double cpuUsagePercent;
  final int totalMemBytes;
  final int usedMemBytes;
  final int availableMemBytes;
  final double memUsagePercent;
  final double? diskUsagePercent;
  final bool isDockerRunning;
  final DateTime timestamp;

  const SystemMetrics({
    required this.cpuUsagePercent,
    required this.totalMemBytes,
    required this.usedMemBytes,
    required this.availableMemBytes,
    required this.memUsagePercent,
    required this.diskUsagePercent,
    required this.isDockerRunning,
    required this.timestamp,
  });

  factory SystemMetrics.empty() => SystemMetrics(
        cpuUsagePercent: 0.0,
        totalMemBytes: 0,
        usedMemBytes: 0,
        availableMemBytes: 0,
        memUsagePercent: 0.0,
        diskUsagePercent: null,
        isDockerRunning: false,
        timestamp: DateTime.now(),
      );

  SystemMetrics copyWith({
    double? cpuUsagePercent,
    int? totalMemBytes,
    int? usedMemBytes,
    int? availableMemBytes,
    double? memUsagePercent,
    // Use a sentinel so callers can explicitly set diskUsagePercent to null.
    Object? diskUsagePercent = _kUnset,
    bool? isDockerRunning,
    DateTime? timestamp,
  }) {
    return SystemMetrics(
      cpuUsagePercent: cpuUsagePercent ?? this.cpuUsagePercent,
      totalMemBytes: totalMemBytes ?? this.totalMemBytes,
      usedMemBytes: usedMemBytes ?? this.usedMemBytes,
      availableMemBytes: availableMemBytes ?? this.availableMemBytes,
      memUsagePercent: memUsagePercent ?? this.memUsagePercent,
      diskUsagePercent: identical(diskUsagePercent, _kUnset)
          ? this.diskUsagePercent
          : diskUsagePercent as double?,
      isDockerRunning: isDockerRunning ?? this.isDockerRunning,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  /// Total memory in gibibytes.
  double get totalMemGb => totalMemBytes / (1024 * 1024 * 1024);

  /// Used memory in gibibytes.
  double get usedMemGb => usedMemBytes / (1024 * 1024 * 1024);

  @override
  String toString() =>
      'SystemMetrics(cpu: $cpuUsagePercent%, '
      'mem: ${usedMemGb.toStringAsFixed(2)}/${totalMemGb.toStringAsFixed(2)} GiB, '
      'disk: ${diskUsagePercent != null ? '$diskUsagePercent%' : 'n/a'}, '
      'docker: $isDockerRunning, ts: $timestamp)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SystemMetrics &&
          runtimeType == other.runtimeType &&
          cpuUsagePercent == other.cpuUsagePercent &&
          totalMemBytes == other.totalMemBytes &&
          usedMemBytes == other.usedMemBytes &&
          availableMemBytes == other.availableMemBytes &&
          memUsagePercent == other.memUsagePercent &&
          diskUsagePercent == other.diskUsagePercent &&
          isDockerRunning == other.isDockerRunning &&
          timestamp == other.timestamp;

  @override
  int get hashCode => Object.hash(
        cpuUsagePercent,
        totalMemBytes,
        usedMemBytes,
        availableMemBytes,
        memUsagePercent,
        diskUsagePercent,
        isDockerRunning,
        timestamp,
      );
}

// Private sentinel used by SystemMetrics.copyWith to distinguish
// "caller passed null" from "caller omitted the argument".
const Object _kUnset = Object();
