import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/system_service.dart';
import '../theme/app_theme.dart';
import 'cs_dashboard_screen.dart';

/// -----------------------------------------------------------------------
/// ModeSelectionScreen
/// -----------------------------------------------------------------------
/// The first screen a user sees after EngiOS boots: a workspace spawner
/// that lets them pick which engineering discipline to configure the
/// session for. Spawning a role shells out via [SystemService.spawnRole]
/// before handing off to the corresponding dashboard.
/// -----------------------------------------------------------------------
class ModeSelectionScreen extends StatefulWidget {
  const ModeSelectionScreen({super.key});

  @override
  State<ModeSelectionScreen> createState() => _ModeSelectionScreenState();
}

class _ModeSelectionScreenState extends State<ModeSelectionScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final Animation<double> _fadeIn;
  late final Animation<Offset> _slideUp;

  /// Tracks which card key is currently spawning, so only that card shows
  /// a busy state while the others remain interactive-looking but ignore
  /// taps via the global busy guard.
  String? _spawningKey;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();

    _fadeIn = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOut,
    );

    _slideUp = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    ));
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  Future<void> _handleModeTap({
    required String key,
    required String roleMode,
    required VoidCallback onSuccessNavigate,
  }) async {
    final systemService = context.read<SystemService>();

    if (systemService.isBusy || _spawningKey != null) return;

    setState(() => _spawningKey = key);
    HapticFeedback.selectionClick();

    final result = await systemService.spawnRole(roleMode);

    if (!mounted) return;
    setState(() => _spawningKey = null);

    if (result.success) {
      onSuccessNavigate();
    } else {
      _showSpawnErrorDialog(result.error ?? result.stderr);
    }
  }

  void _showSpawnErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: const [
            Icon(Icons.warning_amber_rounded, color: AppColors.amber, size: 20),
            SizedBox(width: 10),
            Text('Role Spawn Failed'),
          ],
        ),
        content: Text(
          message.isEmpty
              ? 'The spawn_role.py script exited with an error. Check the system log for details.'
              : message,
          style: AppTheme.monoStyle(AppColors.textSecondaryDark, size: 12.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Dismiss'),
          ),
        ],
      ),
    );
  }

  void _goToCsDashboard() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, animation, __) => const CSDashboardScreen(),
        transitionsBuilder: (_, animation, __, child) {
          final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.03),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  void _enterExamSandbox() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: const [
            Icon(Icons.warning_amber_rounded, color: AppColors.amber, size: 20),
            SizedBox(width: 10),
            Text('Exam Sandbox'),
          ],
        ),
        content: Text(
          'This launches a locked-down, network-restricted environment '
          'intended for proctored exams. Installed dev tools and role '
          'configuration will be temporarily suspended.',
          style: AppTheme.monoStyle(AppColors.textSecondaryDark, size: 12.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              context.read<SystemService>().spawnRole('exam_sandbox');
            },
            child: const Text('Proceed'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final systemService = context.watch<SystemService>();

    return Scaffold(
      backgroundColor: AppColors.obsidian,
      body: Stack(
        children: [
          // Ambient background glow accents — purely decorative.
          const _AmbientBackdrop(),

          SafeArea(
            child: FadeTransition(
              opacity: _fadeIn,
              child: SlideTransition(
                position: _slideUp,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SystemStatusBar(dockerActive: systemService.dockerActive),
                      const SizedBox(height: 36),
                      _Header(),
                      const SizedBox(height: 40),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final isWide = constraints.maxWidth > 900;
                            final cards = <Widget>[
                              _ModeCard(
                                title: 'Computer Science',
                                subtitleLine: 'Dev Mode',
                                description:
                                    'Docker · Node.js · Python · Compiler Tweaks · VS Code',
                                icon: Icons.terminal_rounded,
                                accentColor: AppColors.cyan,
                                isBusy: _spawningKey == 'cs',
                                disabled: _spawningKey != null && _spawningKey != 'cs',
                                onTap: () => _handleModeTap(
                                  key: 'cs',
                                  roleMode: 'cs',
                                  onSuccessNavigate: _goToCsDashboard,
                                ),
                              ),
                              _ModeCard(
                                title: 'Electronics / IoT',
                                subtitleLine: 'Embedded Mode',
                                description:
                                    'KiCad · Serial Port Auto-Permission · Logic Analyzer',
                                icon: Icons.memory_rounded,
                                accentColor: AppColors.cyan,
                                isBusy: _spawningKey == 'iot',
                                disabled: _spawningKey != null && _spawningKey != 'iot',
                                onTap: () => _handleModeTap(
                                  key: 'iot',
                                  roleMode: 'iot',
                                  onSuccessNavigate: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('IoT workspace spawned. Dashboard coming soon.'),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              _ModeCard(
                                title: 'Mechanical / CAD',
                                subtitleLine: 'Design Mode',
                                description: 'FreeCAD · OpenFOAM · Render Pipeline',
                                icon: Icons.precision_manufacturing_rounded,
                                accentColor: AppColors.cyan,
                                isBusy: _spawningKey == 'mech',
                                disabled: _spawningKey != null && _spawningKey != 'mech',
                                onTap: () => _handleModeTap(
                                  key: 'mech',
                                  roleMode: 'mech',
                                  onSuccessNavigate: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Mechanical workspace spawned. Dashboard coming soon.'),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ];

                            if (isWide) {
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (int i = 0; i < cards.length; i++) ...[
                                    Expanded(child: cards[i]),
                                    if (i != cards.length - 1) const SizedBox(width: 24),
                                  ],
                                ],
                              );
                            }

                            return ListView.separated(
                              itemCount: cards.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 20),
                              itemBuilder: (_, i) => SizedBox(height: 220, child: cards[i]),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 24),
                      Align(
                        alignment: Alignment.centerRight,
                        child: _ExamSandboxButton(onPressed: _enterExamSandbox),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// -----------------------------------------------------------------------
/// _AmbientBackdrop — faint radial glows, purely decorative, no logic.
/// -----------------------------------------------------------------------
class _AmbientBackdrop extends StatelessWidget {
  const _AmbientBackdrop();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            top: -120,
            left: -80,
            child: _glowOrb(AppColors.cyan.withValues(alpha: 0.10), 360),
          ),
          Positioned(
            bottom: -140,
            right: -100,
            child: _glowOrb(AppColors.emerald.withValues(alpha: 0.06), 420),
          ),
        ],
      ),
    );
  }

  Widget _glowOrb(Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, Colors.transparent],
        ),
      ),
    );
  }
}

/// -----------------------------------------------------------------------
/// _Header
/// -----------------------------------------------------------------------
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: 'EngiOS ',
                style: AppTheme.monoStyle(AppColors.textPrimaryDark, size: 30, weight: FontWeight.w700),
              ),
              TextSpan(
                text: '// Workspace Spawner',
                style: AppTheme.monoStyle(AppColors.cyan, size: 22, weight: FontWeight.w500),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Select an engineering discipline to configure this session\'s tools, permissions, and environment.',
          style: TextStyle(
            color: AppColors.textSecondaryDark,
            fontSize: 13.5,
            fontFamily: 'Inter',
          ),
        ),
      ],
    );
  }
}

/// -----------------------------------------------------------------------
/// _SystemStatusBar
/// -----------------------------------------------------------------------
class _SystemStatusBar extends StatelessWidget {
  final bool dockerActive;
  const _SystemStatusBar({required this.dockerActive});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 10,
      children: [
        _StatusChip(icon: Icons.dns_rounded, label: 'OS', value: 'EngiOS Core (Arch)'),
        _StatusChip(icon: Icons.memory_rounded, label: 'Kernel', value: '6.x'),
        _StatusChip(icon: Icons.computer_rounded, label: 'Host', value: 'Suman-Laptop'),
        _StatusChip(
          icon: Icons.circle,
          iconSize: 9,
          iconColor: dockerActive ? AppColors.emerald : AppColors.amber,
          label: 'Docker',
          value: dockerActive ? 'Active' : 'Inactive',
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final double iconSize;
  final Color? iconColor;

  const _StatusChip({
    required this.icon,
    required this.label,
    required this.value,
    this.iconSize = 14,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: AppDecorations.flatPanel(radius: 999),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: iconSize, color: iconColor ?? AppColors.textSecondaryDark),
          const SizedBox(width: 7),
          Text(
            '$label: ',
            style: AppTheme.monoStyle(AppColors.textSecondaryDark, size: 11.5),
          ),
          Text(
            value,
            style: AppTheme.monoStyle(AppColors.textPrimaryDark, size: 11.5, weight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// -----------------------------------------------------------------------
/// _ModeCard — glassmorphism card with hover-activated cyan glow border.
/// -----------------------------------------------------------------------
class _ModeCard extends StatefulWidget {
  final String title;
  final String subtitleLine;
  final String description;
  final IconData icon;
  final Color accentColor;
  final bool isBusy;
  final bool disabled;
  final VoidCallback onTap;

  const _ModeCard({
    required this.title,
    required this.subtitleLine,
    required this.description,
    required this.icon,
    required this.accentColor,
    required this.onTap,
    this.isBusy = false,
    this.disabled = false,
  });

  @override
  State<_ModeCard> createState() => _ModeCardState();
}

class _ModeCardState extends State<_ModeCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = _hovered && !widget.disabled;

    return MouseRegion(
      cursor: widget.disabled ? SystemMouseCursors.forbidden : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.disabled ? null : widget.onTap,
        child: AnimatedScale(
          scale: active ? 1.02 : 1.0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              color: AppColors.slate.withValues(alpha: widget.disabled ? 0.35 : 0.55),
              border: Border.all(
                color: active
                    ? widget.accentColor.withValues(alpha: 0.8)
                    : AppColors.slateBorder,
                width: active ? 1.4 : 1,
              ),
              boxShadow: active
                  ? [
                      BoxShadow(
                        color: widget.accentColor.withValues(alpha: 0.30),
                        blurRadius: 24,
                        spreadRadius: -4,
                      ),
                    ]
                  : [],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Opacity(
                    opacity: widget.disabled ? 0.45 : 1.0,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: widget.accentColor.withValues(alpha: active ? 0.18 : 0.10),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: widget.accentColor.withValues(alpha: active ? 0.6 : 0.3),
                            ),
                          ),
                          child: Icon(widget.icon, color: widget.accentColor, size: 22),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          widget.title,
                          style: const TextStyle(
                            color: AppColors.textPrimaryDark,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Inter',
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          widget.subtitleLine,
                          style: TextStyle(
                            color: widget.accentColor,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          widget.description,
                          style: const TextStyle(
                            color: AppColors.textSecondaryDark,
                            fontSize: 12.5,
                            height: 1.5,
                          ),
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            if (widget.isBusy) ...[
                              const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'Spawning role...',
                                style: AppTheme.monoStyle(AppColors.textSecondaryDark, size: 11.5),
                              ),
                            ] else ...[
                              Text(
                                'Launch',
                                style: TextStyle(
                                  color: widget.accentColor,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(Icons.arrow_forward_rounded, size: 14, color: widget.accentColor),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// -----------------------------------------------------------------------
/// _ExamSandboxButton — bottom-right action with an amber warning badge.
/// -----------------------------------------------------------------------
class _ExamSandboxButton extends StatelessWidget {
  final VoidCallback onPressed;
  const _ExamSandboxButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        OutlinedButton.icon(
          onPressed: onPressed,
          icon: const Icon(Icons.lock_clock_rounded, size: 16),
          label: const Text('Enter Exam Sandbox'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.amber,
            side: const BorderSide(color: AppColors.amber, width: 1.2),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          ),
        ),
        Positioned(
          top: -6,
          right: -6,
          child: Container(
            width: 18,
            height: 18,
            decoration: const BoxDecoration(
              color: AppColors.amber,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Icon(Icons.priority_high_rounded, size: 12, color: AppColors.obsidian),
          ),
        ),
      ],
    );
  }
}
