import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/system_telemetry.dart';
import '../services/system_service.dart';
import '../theme/app_theme.dart';
import '../widgets/telemetry/cpu_ram_gauge.dart';
import '../widgets/telemetry/system_info_chip.dart';
import 'mode_selection_screen.dart';

/// -----------------------------------------------------------------------
/// CSDashboardScreen
/// -----------------------------------------------------------------------
/// The primary workspace for "Computer Science / Dev Mode". Hosts the top
/// nav (mode switcher, exam lock, live clock), a left sidebar of workspace
/// sections, and a responsive dashboard grid of engineering widgets.
/// -----------------------------------------------------------------------
class CSDashboardScreen extends StatefulWidget {
  const CSDashboardScreen({super.key});

  @override
  State<CSDashboardScreen> createState() => _CSDashboardScreenState();
}

enum _SidebarTab { dashboard, tools, docker, terminalCollab, enginLlm }

class _CSDashboardScreenState extends State<CSDashboardScreen> {
  _SidebarTab _selectedTab = _SidebarTab.dashboard;
  late final DateTime _sessionStart;
  Timer? _clockTimer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _sessionStart = DateTime.now();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });

    // Kick off a docker status check + stats polling as soon as the
    // workspace mounts so widgets aren't empty on first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final service = context.read<SystemService>();
      service.checkDockerStatus();
      service.getSystemStats();
      service.startStatsPolling();
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  String get _sessionUptimeLabel {
    final d = _now.difference(_sessionStart);
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  void _confirmExamLock() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: const [
            Icon(Icons.lock_clock_rounded, color: AppColors.amber, size: 20),
            SizedBox(width: 10),
            Text('Quick Lock — Exam Mode'),
          ],
        ),
        content: Text(
          'This suspends the CS workspace and switches to a locked-down, '
          'network-restricted exam sandbox. Continue?',
          style: AppTheme.monoStyle(AppColors.textSecondaryDark, size: 12.5),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.amber),
            onPressed: () async {
              Navigator.of(ctx).pop();
              await context.read<SystemService>().spawnRole('exam_sandbox');
              if (!mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const ModeSelectionScreen()),
                (route) => false,
              );
            },
            child: const Text('Lock & Proceed'),
          ),
        ],
      ),
    );
  }

  void _switchMode(String modeKey) {
    if (modeKey == 'cs') return; // already here
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const ModeSelectionScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.obsidian,
      body: Column(
        children: [
          _TopNavBar(
            uptimeLabel: _sessionUptimeLabel,
            clockLabel: '${_now.hour.toString().padLeft(2, '0')}:'
                '${_now.minute.toString().padLeft(2, '0')}:'
                '${_now.second.toString().padLeft(2, '0')}',
            onModeSelected: _switchMode,
            onQuickLock: _confirmExamLock,
          ),
          const Divider(height: 1, color: AppColors.slateBorder),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Sidebar(
                  selected: _selectedTab,
                  onSelect: (tab) => setState(() => _selectedTab = tab),
                ),
                const VerticalDivider(width: 1, color: AppColors.slateBorder),
                Expanded(
                  child: _selectedTab == _SidebarTab.dashboard
                      ? const _DashboardTabContent()
                      : _PlaceholderTab(tab: _selectedTab),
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
/// _TopNavBar
/// -----------------------------------------------------------------------
class _TopNavBar extends StatelessWidget {
  final String uptimeLabel;
  final String clockLabel;
  final ValueChanged<String> onModeSelected;
  final VoidCallback onQuickLock;

  const _TopNavBar({
    required this.uptimeLabel,
    required this.clockLabel,
    required this.onModeSelected,
    required this.onQuickLock,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      color: AppColors.obsidian,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(color: AppColors.emerald, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Text(
            'EngiOS // CS WORKSPACE ACTIVE',
            style: AppTheme.monoStyle(AppColors.textPrimaryDark, size: 13, weight: FontWeight.w600),
          ),
          const SizedBox(width: 24),
          _ModeSwitcher(onSelected: onModeSelected),
          const Spacer(),
          Consumer<SystemService>(
            builder: (context, svc, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                OsKernelChip(hostInfo: svc.hostInfo),
                const SizedBox(width: 8),
                DockerStatusChip(
                  isActive: svc.dockerActive,
                  onTap: () => svc.checkDockerStatus(),
                ),
                const SizedBox(width: 16),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: onQuickLock,
            icon: const Icon(Icons.lock_clock_rounded, size: 15),
            label: const Text('Quick Lock'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.amber,
              side: const BorderSide(color: AppColors.amber, width: 1.1),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
          ),
          const SizedBox(width: 20),
          Icon(Icons.timer_outlined, size: 15, color: AppColors.textSecondaryDark),
          const SizedBox(width: 6),
          Text(uptimeLabel, style: AppTheme.monoStyle(AppColors.textSecondaryDark, size: 12.5)),
          const SizedBox(width: 18),
          Icon(Icons.schedule_rounded, size: 15, color: AppColors.cyan),
          const SizedBox(width: 6),
          Text(clockLabel, style: AppTheme.monoStyle(AppColors.cyan, size: 12.5, weight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _ModeSwitcher extends StatelessWidget {
  final ValueChanged<String> onSelected;
  const _ModeSwitcher({required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      onSelected: onSelected,
      offset: const Offset(0, 44),
      color: AppColors.slateElevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppColors.slateBorder),
      ),
      itemBuilder: (ctx) => [
        _menuItem('cs', 'Computer Science', Icons.terminal_rounded, current: true),
        _menuItem('iot', 'Electronics / IoT', Icons.memory_rounded),
        _menuItem('mech', 'Mechanical / CAD', Icons.precision_manufacturing_rounded),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: AppDecorations.flatPanel(radius: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Dev Mode', style: AppTheme.monoStyle(AppColors.textPrimaryDark, size: 12)),
            const SizedBox(width: 6),
            const Icon(Icons.expand_more_rounded, size: 16, color: AppColors.textSecondaryDark),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<String> _menuItem(String key, String label, IconData icon, {bool current = false}) {
    return PopupMenuItem<String>(
      value: key,
      child: Row(
        children: [
          Icon(icon, size: 16, color: current ? AppColors.cyan : AppColors.textSecondaryDark),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              color: current ? AppColors.cyan : AppColors.textPrimaryDark,
              fontSize: 13,
              fontWeight: current ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
          if (current) ...[
            const Spacer(),
            const Icon(Icons.check_rounded, size: 15, color: AppColors.cyan),
          ],
        ],
      ),
    );
  }
}

/// -----------------------------------------------------------------------
/// _Sidebar
/// -----------------------------------------------------------------------
class _Sidebar extends StatelessWidget {
  final _SidebarTab selected;
  final ValueChanged<_SidebarTab> onSelect;

  const _Sidebar({required this.selected, required this.onSelect});

  static const _entries = [
    (_SidebarTab.dashboard, 'Dashboard', Icons.dashboard_rounded),
    (_SidebarTab.tools, 'Tools & IDEs', Icons.build_rounded),
    (_SidebarTab.docker, 'Docker / Containers', Icons.dns_rounded),
    (_SidebarTab.terminalCollab, 'Terminal Collab', Icons.groups_rounded),
    (_SidebarTab.enginLlm, 'Engin-LLM Assistant', Icons.psychology_alt_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 232,
      color: AppColors.obsidian,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final entry in _entries) ...[
            _SidebarItem(
              label: entry.$2,
              icon: entry.$3,
              isSelected: selected == entry.$1,
              onTap: () => onSelect(entry.$1),
            ),
            const SizedBox(height: 4),
          ],
        ],
      ),
    );
  }
}

class _SidebarItem extends StatefulWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _SidebarItem({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_SidebarItem> createState() => _SidebarItemState();
}

class _SidebarItemState extends State<_SidebarItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.isSelected;
    final bg = active
        ? AppColors.cyan.withValues(alpha: 0.12)
        : (_hovered ? AppColors.slateElevated : Colors.transparent);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(9),
            border: active ? Border.all(color: AppColors.cyan.withValues(alpha: 0.4)) : null,
          ),
          child: Row(
            children: [
              Icon(widget.icon, size: 17, color: active ? AppColors.cyan : AppColors.textSecondaryDark),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.label,
                  style: TextStyle(
                    color: active ? AppColors.cyan : AppColors.textSecondaryDark,
                    fontSize: 13,
                    fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlaceholderTab extends StatelessWidget {
  final _SidebarTab tab;
  const _PlaceholderTab({required this.tab});

  String get _label {
    switch (tab) {
      case _SidebarTab.tools:
        return 'Tools & IDEs';
      case _SidebarTab.docker:
        return 'Docker / Containers';
      case _SidebarTab.terminalCollab:
        return 'Terminal Collab';
      case _SidebarTab.enginLlm:
        return 'Engin-LLM Assistant';
      case _SidebarTab.dashboard:
        return 'Dashboard';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.construction_rounded, size: 36, color: AppColors.slateMuted),
          const SizedBox(height: 12),
          Text(
            '$_label — Coming Soon',
            style: AppTheme.monoStyle(AppColors.textSecondaryDark, size: 13),
          ),
        ],
      ),
    );
  }
}

/// -----------------------------------------------------------------------
/// _DashboardTabContent — the main grid of engineering widgets.
/// -----------------------------------------------------------------------
class _DashboardTabContent extends StatelessWidget {
  const _DashboardTabContent();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 1080;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _TelemetryHud(),
              const SizedBox(height: 20),
              const _ActiveRoleBanner(),
              const SizedBox(height: 20),
              const _QuickLauncherGrid(),
              const SizedBox(height: 20),
              if (isWide)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: const [
                      Expanded(flex: 5, child: _ToolchainMonitorCard()),
                      SizedBox(width: 20),
                      Expanded(flex: 5, child: _EnginLlmDebuggerCard()),
                    ],
                  ),
                )
              else ...[
                const _ToolchainMonitorCard(),
                const SizedBox(height: 20),
                const _EnginLlmDebuggerCard(),
              ],
              const SizedBox(height: 20),
              const _WorkspaceFolderCard(),
            ],
          );
        },
      ),
    );
  }
}

/// -----------------------------------------------------------------------
/// _TelemetryHud — live CPU / RAM / Disk / Docker metrics panel.
/// -----------------------------------------------------------------------
class _TelemetryHud extends StatelessWidget {
  const _TelemetryHud();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<SystemMetrics>(
      stream: context.read<SystemService>().metricsStream,
      initialData: context.read<SystemService>().lastMetrics,
      builder: (context, snap) {
        final m = snap.data ?? SystemMetrics.empty();
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: AppDecorations.flatPanel(radius: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('System Telemetry',
                  style: AppTheme.monoStyle(AppColors.textSecondaryDark, size: 11.5, weight: FontWeight.w600)),
              const SizedBox(height: 16),
              Row(
                children: [
                  DualRingGauge(cpuPercent: m.cpuUsagePercent, ramPercent: m.memUsagePercent),
                  const SizedBox(width: 24),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _MetricRow(label: 'CPU', value: '${m.cpuUsagePercent.toStringAsFixed(1)}%'),
                        const SizedBox(height: 8),
                        _MetricRow(
                            label: 'RAM',
                            value: '${m.usedMemGb.toStringAsFixed(1)} / ${m.totalMemGb.toStringAsFixed(1)} GB'),
                        const SizedBox(height: 8),
                        if (m.diskUsagePercent != null)
                          _MetricRow(label: 'Disk', value: '${m.diskUsagePercent!.toStringAsFixed(1)}%'),
                        const SizedBox(height: 8),
                        _MetricRow(
                          label: 'Docker',
                          value: m.isDockerRunning ? 'Running' : 'Stopped',
                          valueColor: m.isDockerRunning ? AppColors.emerald : AppColors.amber,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MetricRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _MetricRow({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 60,
          child: Text(label,
              style: const TextStyle(color: AppColors.textSecondaryDark, fontSize: 12.5)),
        ),
        Expanded(
          child: Text(
            value,
            style: AppTheme.monoStyle(valueColor ?? AppColors.textPrimaryDark,
                size: 12.5, weight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

/// -----------------------------------------------------------------------
/// 1. Active Role Banner
/// -----------------------------------------------------------------------
class _ActiveRoleBanner extends StatefulWidget {
  const _ActiveRoleBanner();

  @override
  State<_ActiveRoleBanner> createState() => _ActiveRoleBannerState();
}

class _ActiveRoleBannerState extends State<_ActiveRoleBanner> with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
      decoration: AppDecorations.glowCard(
        glowColor: AppColors.emerald,
        glowOpacity: 0.18,
        glowBlur: 22,
      ),
      child: Row(
        children: [
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              final t = _pulseController.value;
              return Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: AppColors.emerald,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.emerald.withValues(alpha: 0.5 + (t * 0.4)),
                      blurRadius: 6 + (t * 10),
                      spreadRadius: 1 + (t * 2),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CS MODE ACTIVE',
                  style: TextStyle(
                    color: AppColors.emerald,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Kernel Params: Compilation Boosted',
                  style: AppTheme.monoStyle(AppColors.textSecondaryDark, size: 12),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: AppDecorations.statusPill(AppColors.emerald),
            child: Text(
              'OPTIMIZED',
              style: TextStyle(
                color: AppColors.emerald,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// -----------------------------------------------------------------------
/// 2. Quick Launcher Grid
/// -----------------------------------------------------------------------
class _QuickLauncherGrid extends StatelessWidget {
  const _QuickLauncherGrid();

  static const _apps = [
    ('VS Code', Icons.code_rounded, 'code'),
    ('Terminal', Icons.terminal_rounded, 'gnome-terminal'),
    ('Postman', Icons.send_rounded, 'postman'),
    ('Docker Desktop', Icons.dns_rounded, 'docker-desktop'),
    ('Web Browser', Icons.public_rounded, 'firefox'),
  ];

  Future<void> _launch(BuildContext context, String command, String label) async {
    final service = context.read<SystemService>();
    final result = await service.launchApp(command);

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.success ? '$label launched.' : 'Failed to launch $label: ${result.error ?? result.stderr}',
        ),
        backgroundColor: result.success ? AppColors.slateElevated : AppColors.amberDim,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppDecorations.flatPanel(radius: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Quick Launcher', style: AppTheme.monoStyle(AppColors.textSecondaryDark, size: 11.5, weight: FontWeight.w600)),
          const SizedBox(height: 14),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              for (final app in _apps)
                _LauncherButton(
                  label: app.$1,
                  icon: app.$2,
                  onTap: () => _launch(context, app.$3, app.$1),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LauncherButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _LauncherButton({required this.label, required this.icon, required this.onTap});

  @override
  State<_LauncherButton> createState() => _LauncherButtonState();
}

class _LauncherButtonState extends State<_LauncherButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 108,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: AppColors.slateElevated,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _hovered ? AppColors.cyan.withValues(alpha: 0.7) : AppColors.slateBorder,
              width: 1.1,
            ),
            boxShadow: _hovered
                ? [BoxShadow(color: AppColors.cyan.withValues(alpha: 0.22), blurRadius: 16, spreadRadius: -3)]
                : [],
          ),
          child: Column(
            children: [
              Icon(widget.icon, size: 22, color: _hovered ? AppColors.cyan : AppColors.textSecondaryDark),
              const SizedBox(height: 10),
              Text(
                widget.label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _hovered ? AppColors.textPrimaryDark : AppColors.textSecondaryDark,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// -----------------------------------------------------------------------
/// 3. Container & Toolchain Monitor Card
/// -----------------------------------------------------------------------
class _ToolchainMonitorCard extends StatefulWidget {
  const _ToolchainMonitorCard();

  @override
  State<_ToolchainMonitorCard> createState() => _ToolchainMonitorCardState();
}

class _ToolchainMonitorCardState extends State<_ToolchainMonitorCard> {
  String _nodeVersion = 'Detecting...';
  String _pythonVersion = 'Detecting...';
  String _gccVersion = 'Detecting...';
  bool _isToggling = false;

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

  Future<void> _toggleDocker(bool currentlyActive) async {
    setState(() => _isToggling = true);
    try {
      final action = currentlyActive ? 'stop' : 'start';
      await Process.run('systemctl', [action, 'docker']);
    } catch (_) {
      // Surfaced via checkDockerStatus() below regardless of outcome.
    } finally {
      if (mounted) {
        await context.read<SystemService>().checkDockerStatus();
        setState(() => _isToggling = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = context.watch<SystemService>();
    final dockerActive = service.dockerActive;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppDecorations.flatPanel(radius: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Container & Toolchain Monitor',
              style: AppTheme.monoStyle(AppColors.textSecondaryDark, size: 11.5, weight: FontWeight.w600)),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(Icons.circle, size: 9, color: dockerActive ? AppColors.emerald : AppColors.amber),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Docker Daemon: ${dockerActive ? 'Running' : 'Stopped'}',
                  style: const TextStyle(color: AppColors.textPrimaryDark, fontSize: 13, fontWeight: FontWeight.w500),
                ),
              ),
              _isToggling
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : TextButton(
                      onPressed: () => _toggleDocker(dockerActive),
                      child: Text(dockerActive ? 'Stop' : 'Start'),
                    ),
            ],
          ),
          const SizedBox(height: 6),
          const Divider(color: AppColors.slateBorder, height: 20),
          _toolRow('Node.js', _nodeVersion),
          const SizedBox(height: 10),
          _toolRow('Python', _pythonVersion),
          const SizedBox(height: 10),
          _toolRow('GCC', _gccVersion),
        ],
      ),
    );
  }

  Widget _toolRow(String label, String value) {
    return Row(
      children: [
        SizedBox(
          width: 80,
          child: Text(label, style: const TextStyle(color: AppColors.textSecondaryDark, fontSize: 12.5)),
        ),
        Expanded(
          child: Text(
            value,
            style: AppTheme.monoStyle(AppColors.textPrimaryDark, size: 12, weight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}

/// -----------------------------------------------------------------------
/// 4. Engin-LLM Quick Debugger Card
/// -----------------------------------------------------------------------
class _EnginLlmDebuggerCard extends StatefulWidget {
  const _EnginLlmDebuggerCard();

  @override
  State<_EnginLlmDebuggerCard> createState() => _EnginLlmDebuggerCardState();
}

class _EnginLlmDebuggerCardState extends State<_EnginLlmDebuggerCard> {
  final TextEditingController _logController = TextEditingController();
  String? _suggestion;
  bool _isThinking = false;

  @override
  void dispose() {
    _logController.dispose();
    super.dispose();
  }

  /// Placeholder local-heuristic diagnosis. Swap this out for a real call
  /// into the Engin-LLM local inference service once that integration is
  /// wired up — this keeps the UI fully functional in the meantime.
  Future<void> _diagnose() async {
    final log = _logController.text.trim();
    if (log.isEmpty) return;

    setState(() {
      _isThinking = true;
      _suggestion = null;
    });

    await Future.delayed(const Duration(milliseconds: 900));

    String suggestion;
    final lower = log.toLowerCase();
    if (lower.contains('permission denied')) {
      suggestion = 'Permission denied detected. Check file/socket ownership '
          '(e.g. `ls -l`) and confirm your user is in the required group '
          '(e.g. `docker`, `dialout`) — a re-login may be needed after adding one.';
    } else if (lower.contains('modulenotfounderror') || lower.contains('no module named')) {
      suggestion = 'Missing Python module. Confirm you\'re in the correct '
          'virtualenv, then run `pip install <module>` or check `requirements.txt`.';
    } else if (lower.contains('econnrefused') || lower.contains('connection refused')) {
      suggestion = 'Connection refused — the target service likely isn\'t '
          'listening on that port yet. Verify it\'s running and the port matches.';
    } else if (lower.contains('segmentation fault')) {
      suggestion = 'Segfault detected. Rebuild with `-g` and run under `gdb` '
          'or `valgrind` to localize the faulting instruction and stack frame.';
    } else {
      suggestion = 'No known pattern matched. Try isolating the first error '
          'in the log (root cause is usually the earliest failure, not the last).';
    }

    if (!mounted) return;
    setState(() {
      _isThinking = false;
      _suggestion = suggestion;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppDecorations.flatPanel(radius: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Engin-LLM Quick Debugger',
                  style: AppTheme.monoStyle(AppColors.textSecondaryDark, size: 11.5, weight: FontWeight.w600)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: AppDecorations.statusPill(AppColors.cyan, radius: 6),
                child: Text('LOCAL', style: AppTheme.monoStyle(AppColors.cyan, size: 9.5, weight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: AppColors.obsidian,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.slateBorder),
            ),
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _logController,
              maxLines: 5,
              minLines: 5,
              style: AppTheme.monoStyle(AppColors.textPrimaryDark, size: 12),
              decoration: InputDecoration(
                border: InputBorder.none,
                isCollapsed: true,
                hintText: 'Paste stack trace or error log here...',
                hintStyle: AppTheme.monoStyle(AppColors.textDisabledDark, size: 12),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              onPressed: _isThinking ? null : _diagnose,
              icon: _isThinking
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.obsidian),
                    )
                  : const Icon(Icons.psychology_alt_rounded, size: 16),
              label: Text(_isThinking ? 'Analyzing...' : 'Diagnose'),
            ),
          ),
          if (_suggestion != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.emerald.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.emerald.withValues(alpha: 0.35)),
              ),
              child: Text(
                _suggestion!,
                style: AppTheme.monoStyle(AppColors.textPrimaryDark, size: 12, weight: FontWeight.w400),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// -----------------------------------------------------------------------
/// 5. Active Workspace Folder Card
/// -----------------------------------------------------------------------
class _WorkspaceFolderCard extends StatefulWidget {
  const _WorkspaceFolderCard();

  @override
  State<_WorkspaceFolderCard> createState() => _WorkspaceFolderCardState();
}

class _WorkspaceFolderCardState extends State<_WorkspaceFolderCard> {
  static const _projectPath = '~/Projects/Current';
  String _branch = 'Detecting...';
  bool _isInitializing = false;

  @override
  void initState() {
    super.initState();
    _detectBranch();
  }

  String get _resolvedPath {
    final home = Platform.environment['HOME'] ?? '';
    return _projectPath.replaceFirst('~', home);
  }

  Future<void> _detectBranch() async {
    try {
      final dir = Directory(_resolvedPath);
      if (!await dir.exists()) {
        if (!mounted) return;
        setState(() => _branch = 'No project found');
        return;
      }
      final result = await Process.run(
        'git',
        ['rev-parse', '--abbrev-ref', 'HEAD'],
        workingDirectory: _resolvedPath,
      );
      if (!mounted) return;
      setState(() {
        _branch = result.exitCode == 0 ? result.stdout.toString().trim() : 'Not a git repo';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _branch = 'Unavailable');
    }
  }

  Future<void> _initializeEfsProject() async {
    setState(() => _isInitializing = true);
    try {
      await Directory(_resolvedPath).create(recursive: true);
      await Process.run('git', ['init'], workingDirectory: _resolvedPath);
    } catch (_) {
      // Errors surface implicitly via the branch re-check below.
    } finally {
      await _detectBranch();
      if (mounted) setState(() => _isInitializing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppDecorations.flatPanel(radius: 14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.cyan.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.cyan.withValues(alpha: 0.35)),
            ),
            child: const Icon(Icons.folder_open_rounded, color: AppColors.cyan, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Active Workspace',
                  style: AppTheme.monoStyle(AppColors.textSecondaryDark, size: 11.5, weight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(_projectPath, style: AppTheme.monoStyle(AppColors.textPrimaryDark, size: 13, weight: FontWeight.w500)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.call_split_rounded, size: 13, color: AppColors.emerald),
                    const SizedBox(width: 5),
                    Text(_branch, style: AppTheme.monoStyle(AppColors.emerald, size: 12)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          ElevatedButton.icon(
            onPressed: _isInitializing ? null : _initializeEfsProject,
            icon: _isInitializing
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.obsidian),
                  )
                : const Icon(Icons.rocket_launch_rounded, size: 16),
            label: Text(_isInitializing ? 'Initializing...' : 'Initialize EFS Project'),
          ),
        ],
      ),
    );
  }
}
