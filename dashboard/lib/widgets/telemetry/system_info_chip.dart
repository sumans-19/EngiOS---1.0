import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../models/system_telemetry.dart';

// ---------------------------------------------------------------------------
// OsKernelChip
// ---------------------------------------------------------------------------

class OsKernelChip extends StatelessWidget {
  const OsKernelChip({super.key, required this.hostInfo});

  final HostInfo hostInfo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: AppDecorations.flatPanel(radius: 999),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.terminal_rounded, size: 12, color: AppColors.cyan),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '${hostInfo.osName} | ${hostInfo.kernelVersion}',
              style: AppTheme.monoStyle(
                AppColors.textSecondaryDark,
                size: 10.5,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// UptimeChip
// ---------------------------------------------------------------------------

class UptimeChip extends StatelessWidget {
  const UptimeChip({super.key, required this.hostInfo});

  final HostInfo hostInfo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: AppDecorations.flatPanel(radius: 999),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.timer_outlined,
            size: 12,
            color: AppColors.textSecondaryDark,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              hostInfo.uptimeLabel,
              style: AppTheme.monoStyle(
                AppColors.textSecondaryDark,
                size: 10.5,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// DockerStatusChip
// ---------------------------------------------------------------------------

class DockerStatusChip extends StatelessWidget {
  const DockerStatusChip({
    super.key,
    required this.isActive,
    this.onTap,
  });

  final bool isActive;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = isActive ? AppColors.emerald : AppColors.amber;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: AppDecorations.flatPanel(radius: 999),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.5),
                    blurRadius: 6,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Docker: ${isActive ? "Active" : "Inactive"}',
              style: AppTheme.monoStyle(color, size: 10.5),
            ),
          ],
        ),
      ),
    );
  }
}
