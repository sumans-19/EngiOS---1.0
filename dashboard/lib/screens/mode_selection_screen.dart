import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../services/system_service.dart';
import '../services/terminal_session_service.dart';
import '../theme/app_theme.dart';
import 'cs_dashboard_screen.dart';
import '../widgets/engios_terminal.dart';

enum _WorkspaceDomain { cs, iot, mech }

const _victorMonoFontFamily = 'VictorMono';

/// Shared typography for the mode-selection interface.
/// Victor Mono is bundled locally so the UI works offline.
TextStyle _victorMonoStyle(
  Color color, {
  double size = 14,
  FontWeight weight = FontWeight.w400,
}) {
  return TextStyle(
    fontFamily: _victorMonoFontFamily,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: 1.25,
    fontVariations: [FontVariation('wght', weight.value.toDouble())],
  );
}

class ModeSelectionScreen extends StatefulWidget {
  const ModeSelectionScreen({super.key});

  @override
  State<ModeSelectionScreen> createState() => _ModeSelectionScreenState();
}

class _ModeSelectionScreenState extends State<ModeSelectionScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final AnimationController _bootController;
  late final Animation<double> _fadeIn;
  late final Animation<Offset> _slideUp;

  _WorkspaceDomain? _selectedDomain;
  String? _spawningKey;
  final ScrollController _pageScrollController = ScrollController();
  late final EngiOSTerminalController _terminalController;
  bool _floatingTerminalOpen = false;

  @override
  void initState() {
    super.initState();
    _terminalController = EngiOSTerminalController();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..forward();

    _bootController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );

    _fadeIn = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOut,
    );
    _slideUp = Tween<Offset>(begin: const Offset(0, 0.035), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _entranceController,
            curve: Curves.easeOutCubic,
          ),
        );
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _bootController.dispose();
    _pageScrollController.dispose();
    _terminalController.dispose();
    super.dispose();
  }

  String? get _roleMode {
    switch (_selectedDomain) {
      case _WorkspaceDomain.cs:
        return 'cs';
      case _WorkspaceDomain.iot:
        return 'iot';
      case _WorkspaceDomain.mech:
        return 'mech';
      case null:
        return null;
    }
  }

  Future<void> _scrollToTerminal() async {
    if (!_pageScrollController.hasClients) return;
    await _pageScrollController.animateTo(
      _pageScrollController.position.maxScrollExtent,
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeInOutCubic,
    );
  }

  Future<void> _openFloatingTerminal() async {
    if (_floatingTerminalOpen || !mounted) return;
    setState(() => _floatingTerminalOpen = true);

    var windowSize = const Size(900, 540);
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.58),
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, updateDialog) {
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.all(24),
              child: Align(
                child: SizedBox(
                  width: windowSize.width,
                  height: windowSize.height,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final palette = this.context
                          .read<EngiOSThemeProvider>()
                          .palette;
                      return DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0xFF080D16),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: palette.border),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.4),
                              blurRadius: 32,
                              offset: const Offset(0, 14),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Container(
                                      height: 42,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                      ),
                                      color: const Color(0xFF111A29),
                                      alignment: Alignment.centerLeft,
                                      child: const Text(
                                        'ENGIOS // TERMINAL',
                                        style: TextStyle(
                                          color: Color(0xFFDCE6F5),
                                          fontFamily: 'VictorMono',
                                          fontSize: 11,
                                          letterSpacing: 1,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Close terminal window',
                                    onPressed: () =>
                                        Navigator.of(dialogContext).pop(),
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      color: Color(0xFF91A4BE),
                                      size: 18,
                                    ),
                                  ),
                                ],
                              ),
                              Expanded(
                                child: EngiOSTerminalView(
                                  controller: _terminalController,
                                ),
                              ),
                              GestureDetector(
                                behavior: HitTestBehavior.translucent,
                                onPanUpdate: (details) {
                                  updateDialog(() {
                                    windowSize = Size(
                                      (windowSize.width + details.delta.dx)
                                          .clamp(560.0, 1400.0).toDouble(),
                                      (windowSize.height + details.delta.dy)
                                          .clamp(320.0, 900.0).toDouble(),
                                    );
                                  });
                                },
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  child: Padding(
                                    padding: const EdgeInsets.only(
                                      right: 8,
                                      bottom: 5,
                                    ),
                                    child: Icon(
                                      Icons.drag_handle_rounded,
                                      color: palette.textDisabled,
                                      size: 16,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (mounted) setState(() => _floatingTerminalOpen = false);
  }

  void _selectDomain(_WorkspaceDomain domain) {
    HapticFeedback.selectionClick();
    setState(() => _selectedDomain = domain);
    _bootController.forward(from: 0);
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    if (event.logicalKey == LogicalKeyboardKey.digit1 ||
        event.logicalKey == LogicalKeyboardKey.numpad1) {
      _selectDomain(_WorkspaceDomain.cs);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.digit2 ||
        event.logicalKey == LogicalKeyboardKey.numpad2) {
      _selectDomain(_WorkspaceDomain.iot);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.digit3 ||
        event.logicalKey == LogicalKeyboardKey.numpad3) {
      _selectDomain(_WorkspaceDomain.mech);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter) {
      _launchSelectedDomain();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _launchSelectedDomain() async {
    final systemService = context.read<SystemService>();
    final selectedDomain = _selectedDomain;
    final roleMode = _roleMode;

    if (selectedDomain == null ||
        roleMode == null ||
        systemService.isBusy ||
        _spawningKey != null) {
      return;
    }

    setState(() => _spawningKey = roleMode);
    HapticFeedback.selectionClick();

    final result = await systemService.spawnRole(roleMode);
    if (!mounted) return;

    setState(() => _spawningKey = null);

    if (!result.success) {
      _showSpawnErrorDialog(result.error ?? result.stderr);
      return;
    }

    if (selectedDomain == _WorkspaceDomain.cs) {
      _goToCsDashboard();
    } else {
      final label = selectedDomain == _WorkspaceDomain.iot
          ? 'IoT'
          : 'Mechanical';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$label workspace spawned. Dashboard coming soon.'),
        ),
      );
    }
  }

  void _showSpawnErrorDialog(String message) {
    final palette = context.read<EngiOSThemeProvider>().palette;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.amber, size: 20),
            SizedBox(width: 10),
            Text('Role Spawn Failed'),
          ],
        ),
        content: Text(
          message.isEmpty
              ? 'The spawn_role.py script exited with an error. Check the system log for details.'
              : message,
          style: _victorMonoStyle(palette.textSecondary, size: 12.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Dismiss'),
          ),
        ],
      ),
    );
  }

  void _goToCsDashboard() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, animation, __) => const CSDashboardScreen(),
        transitionsBuilder: (_, animation, __, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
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
    final palette = context.read<EngiOSThemeProvider>().palette;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.lock_clock_rounded, color: AppColors.amber, size: 20),
            SizedBox(width: 10),
            Text('Exam Sandbox'),
          ],
        ),
        content: Text(
          'This launches a locked-down, network-restricted environment '
          'intended for proctored exams. Installed dev tools and role '
          'configuration will be temporarily suspended.',
          style: _victorMonoStyle(palette.textSecondary, size: 12.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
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
    final palette = context.watch<EngiOSThemeProvider>().palette;

    final baseTheme = Theme.of(context);
    final victorTheme = baseTheme.copyWith(
      textTheme: baseTheme.textTheme.apply(fontFamily: _victorMonoFontFamily),
      primaryTextTheme: baseTheme.primaryTextTheme.apply(
        fontFamily: _victorMonoFontFamily,
      ),
      dialogTheme: baseTheme.dialogTheme.copyWith(
        titleTextStyle: baseTheme.dialogTheme.titleTextStyle?.copyWith(
          fontFamily: _victorMonoFontFamily,
        ),
      ),
    );

    return Focus(
      autofocus: true,
      onKeyEvent: _handleKey,
      child: Theme(
        data: victorTheme,
        child: Scaffold(
          backgroundColor: palette.background,
          body: Stack(
            fit: StackFit.expand,
            children: [
              IgnorePointer(
                child: CustomPaint(
                  painter: _BootBackgroundPainter(
                    accent: palette.accent,
                    glowAccent: palette.resolvedAccentGlow,
                    isLight: palette.isLight,
                  ),
                ),
              ),
              SafeArea(
                child: FadeTransition(
                  opacity: _fadeIn,
                  child: SlideTransition(
                    position: _slideUp,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final compact =
                            constraints.maxHeight < 650 ||
                            constraints.maxWidth < 900;
                        final horizontal = constraints.maxWidth < 700
                            ? 20.0
                            : 42.0;

                        return SingleChildScrollView(
                          controller: _pageScrollController,
                          physics: const ClampingScrollPhysics(),
                          child: Column(
                            children: [
                              SizedBox(
                                height: constraints.maxHeight,
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: horizontal,
                                    vertical: compact ? 16 : 28,
                                  ),
                                  child: Column(
                                    children: [
                                      _TopSystemBar(
                                        systemService: systemService,
                                        palette: palette,
                                      ),
                                      const Spacer(flex: 3),
                                      _WelcomePanel(
                                        selectedDomain: _selectedDomain,
                                        onSelect: _selectDomain,
                                        bootAnimation: _bootController,
                                        palette: palette,
                                        compact: compact,
                                      ),
                                      const Spacer(flex: 4),
                                      _BottomControlBar(
                                        palette: palette,
                                        onExamSandbox: _enterExamSandbox,
                                        onTerminalTap: _scrollToTerminal,
                                        onTerminalDoubleTap:
                                            _openFloatingTerminal,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              TerminalSection(
                                controller: _terminalController,
                                palette: palette,
                                showTerminal: !_floatingTerminalOpen,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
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

class _SettingsButton extends StatefulWidget {
  final EngiOSPalette palette;

  const _SettingsButton({required this.palette});

  @override
  State<_SettingsButton> createState() => _SettingsButtonState();
}

class _SettingsButtonState extends State<_SettingsButton> {
  bool _hovered = false;

  void _openSettingsNotice() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          'ENGIOS // SYSTEM SETTINGS',
          style: _victorMonoStyle(
            widget.palette.textPrimary,
            size: 14,
            weight: FontWeight.w600,
          ),
        ),
        content: Text(
          'The System Settings panel is being prepared.',
          style: _victorMonoStyle(
            widget.palette.textSecondary,
            size: 12,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('CLOSE'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;

    return Tooltip(
      message: 'System Settings',
      waitDuration: const Duration(milliseconds: 350),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: _openSettingsNotice,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _hovered
                  ? palette.accent.withValues(alpha: 0.12)
                  : Colors.transparent,
              border: Border.all(
                color: palette.border.withValues(
                  alpha: _hovered ? 0.95 : 0.75,
                ),
              ),
              borderRadius: BorderRadius.circular(8),
              boxShadow: _hovered
                  ? [
                      BoxShadow(
                        color: palette.resolvedAccentGlow.withValues(
                          alpha: 0.18,
                        ),
                        blurRadius: 12,
                      ),
                    ]
                  : const [],
            ),
            child: Icon(
              Icons.settings_rounded,
              size: 18,
              color: _hovered ? palette.textPrimary : palette.accent,
            ),
          ),
        ),
      ),
    );
  }
}

class _TopSystemBar extends StatelessWidget {
  final SystemService systemService;
  final EngiOSPalette palette;

  const _TopSystemBar({
    required this.systemService,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    // Status colours intentionally stay consistent across all EngiOS themes.
    const onlineColor = Color(0xFF22C55E);
    const offlineColor = Color(0xFFEF4444);

    final dockerColor = systemService.dockerActive
        ? onlineColor
        : offlineColor;

    final hostname = systemService.hostInfo.hostname.trim().isEmpty
        ? 'UNKNOWN'
        : systemService.hostInfo.hostname.trim();

    final statusStyle = _victorMonoStyle(
      palette.textSecondary,
      size: 11.5,
    );

    return Row(
      children: [
        _SettingsButton(palette: palette),
        const SizedBox(width: 10),
        Container(
          width: 6,
          height: 26,
          decoration: BoxDecoration(
            color: palette.accent,
            borderRadius: BorderRadius.circular(2),
            boxShadow: [
              BoxShadow(
                color: palette.resolvedAccentGlow.withValues(alpha: 0.55),
                blurRadius: 14,
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(
          'EngiOS // ARCH-6.X',
          style: _victorMonoStyle(
            palette.textPrimary,
            size: 12.5,
            weight: FontWeight.w500,
          ),
        ),
        const Spacer(),
        Flexible(
          child: Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 13,
              runSpacing: 8,
              children: [
                Text(
                  'UPTIME: ${systemService.appUptime}',
                  style: statusStyle,
                ),
                const _TopBarDivider(),
                Text(
                  'HOST: $hostname',
                  style: _victorMonoStyle(
                    palette.textPrimary,
                    size: 11.5,
                  ),
                ),
                const _TopBarDivider(),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FaIcon(
                      FontAwesomeIcons.docker,
                      size: 19,
                      color: palette.textPrimary,
                    ),
                    const SizedBox(width: 9),
                    Text(
                      'DOCKER:',
                      style: statusStyle,
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: dockerColor,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: dockerColor.withValues(alpha: 0.5),
                            blurRadius: 9,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      systemService.dockerActive ? 'ONLINE' : 'OFFLINE',
                      style: _victorMonoStyle(
                        dockerColor,
                        size: 11.5,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TopBarDivider extends StatelessWidget {
  const _TopBarDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 19,
      color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.45),
    );
  }
}

class _WelcomePanel extends StatelessWidget {
  final _WorkspaceDomain? selectedDomain;
  final ValueChanged<_WorkspaceDomain> onSelect;
  final Animation<double> bootAnimation;
  final EngiOSPalette palette;
  final bool compact;

  const _WelcomePanel({
    required this.selectedDomain,
    required this.onSelect,
    required this.bootAnimation,
    required this.palette,
    required this.compact,
  });

  String get _heading {
    switch (selectedDomain) {
      case _WorkspaceDomain.cs:
        return 'COMPUTER SCIENCE';
      case _WorkspaceDomain.iot:
        return 'ELECTRONICS / IoT';
      case _WorkspaceDomain.mech:
        return 'MECHANICAL / CAD';
      case null:
        return 'WELCOME TO EngiOS';
    }
  }

  String get _subtitle {
    switch (selectedDomain) {
      case _WorkspaceDomain.cs:
        return 'DEV MODE  //  DOCKER · NODE · GCC';
      case _WorkspaceDomain.iot:
        return 'EMBEDDED MODE  //  KICAD · GPIO · SERIAL';
      case _WorkspaceDomain.mech:
        return 'DESIGN MODE  //  FREECAD · OPENFOAM';
      case null:
        return 'CHOOSE ONE OF THE DOMAINS BELOW';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWelcome = selectedDomain == null;
    final headingSize = compact ? 27.0 : 52.0;
    final subtitle = Text(
      _subtitle,
      textAlign: TextAlign.center,
      style: _victorMonoStyle(
        palette.textSecondary,
        size: compact ? 10 : 17,
        weight: FontWeight.w400,
      ).copyWith(letterSpacing: compact ? 0.5 : 1.0),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            _heading,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: headingSize,
              height: 1.0,
              fontWeight: FontWeight.w500,
              letterSpacing: compact ? 1.0 : 2.0,
              fontFamily: _victorMonoFontFamily,
            ),
          ),
        ),
        SizedBox(height: compact ? 14 : 24),
        // Keep the subtitle clean and centred for every screen state.
        // Domain screens no longer draw horizontal divider lines.
        subtitle,
        if (!isWelcome) ...[
          SizedBox(height: compact ? 28 : 48),
          AnimatedBuilder(
            animation: bootAnimation,
            builder: (context, child) {
              const prompt = 'ENTER TO BOOT';
              final visibleCharacters =
                  (bootAnimation.value * prompt.length).floor();

              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.subdirectory_arrow_left_rounded,
                    color: palette.accent,
                    size: compact ? 17 : 24,
                  ),
                  SizedBox(width: compact ? 8 : 14),
                  Text(
                    prompt.substring(0, visibleCharacters),
                    style: _victorMonoStyle(
                      palette.accent,
                      size: compact ? 12 : 20,
                      weight: FontWeight.w600,
                    ),
                  ),
                  Container(
                    width: compact ? 8 : 12,
                    height: compact ? 22 : 34,
                    margin: EdgeInsets.only(left: compact ? 4 : 7),
                    decoration: BoxDecoration(
                      color: palette.accent.withValues(
                        alpha: bootAnimation.value >= 1 ? 0.9 : 0.65,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: palette.resolvedAccentGlow.withValues(
                            alpha: 0.35,
                          ),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
        SizedBox(height: compact ? 36 : (isWelcome ? 108 : 48)),
        _DomainSegmentedControl(
          selected: selectedDomain,
          onSelect: onSelect,
          palette: palette,
          compact: compact,
        ),
      ],
    );
  }
}

class _DomainSegmentedControl extends StatelessWidget {
  final _WorkspaceDomain? selected;
  final ValueChanged<_WorkspaceDomain> onSelect;
  final EngiOSPalette palette;
  final bool compact;

  const _DomainSegmentedControl({
    required this.selected,
    required this.onSelect,
    required this.palette,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final height = compact ? 45.0 : 64.0;
    final width = compact ? 360.0 : 580.0;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: Container(
        height: height,
        padding: EdgeInsets.all(compact ? 3 : 4),
        decoration: BoxDecoration(
          color: palette.surface.withValues(
            alpha: palette.isLight ? 0.86 : 0.48,
          ),
          borderRadius: BorderRadius.circular(height / 2),
          border: Border.all(color: palette.border, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: palette.isLight ? 0.08 : 0.22,
              ),
              blurRadius: 24,
              spreadRadius: -8,
            ),
          ],
        ),
        child: Row(
          children: [
            _DomainSegment(
              label: 'CS',
              shortcut: '1',
              icon: Icons.code_rounded,
              selected: selected == _WorkspaceDomain.cs,
              onTap: () => onSelect(_WorkspaceDomain.cs),
              palette: palette,
              compact: compact,
            ),
            _SegmentDivider(color: palette.border),
            _DomainSegment(
              label: 'IoT',
              shortcut: '2',
              icon: Icons.memory_rounded,
              selected: selected == _WorkspaceDomain.iot,
              onTap: () => onSelect(_WorkspaceDomain.iot),
              palette: palette,
              compact: compact,
            ),
            _SegmentDivider(color: palette.border),
            _DomainSegment(
              label: 'MECH',
              shortcut: '3',
              icon: Icons.view_in_ar_rounded,
              selected: selected == _WorkspaceDomain.mech,
              onTap: () => onSelect(_WorkspaceDomain.mech),
              palette: palette,
              compact: compact,
            ),
          ],
        ),
      ),
    );
  }
}

class _DomainSegment extends StatefulWidget {
  final String label;
  final String shortcut;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final EngiOSPalette palette;
  final bool compact;

  const _DomainSegment({
    required this.label,
    required this.shortcut,
    required this.icon,
    required this.selected,
    required this.onTap,
    required this.palette,
    required this.compact,
  });

  @override
  State<_DomainSegment> createState() => _DomainSegmentState();
}

class _DomainSegmentState extends State<_DomainSegment> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.selected;
    final accent = widget.palette.accent;
    final glowAccent = widget.palette.resolvedAccentGlow;

    return Expanded(
      child: Tooltip(
        message: 'PRESS ${widget.shortcut} TO SELECT',
        waitDuration: const Duration(milliseconds: 350),
        showDuration: const Duration(milliseconds: 1400),
        preferBelow: true,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        textStyle: _victorMonoStyle(
          widget.palette.textPrimary,
          size: 11,
          weight: FontWeight.w600,
        ),
        decoration: BoxDecoration(
          color: widget.palette.elevated,
          border: Border.all(
            color: widget.palette.border.withValues(alpha: 0.9),
          ),
          borderRadius: BorderRadius.circular(6),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: widget.palette.isLight ? 0.08 : 0.22,
              ),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            onTap: widget.onTap,
            child: AnimatedContainer(
            duration: const Duration(milliseconds: 190),
            curve: Curves.easeOut,
            height: double.infinity,
            decoration: BoxDecoration(
              color: active
                  ? accent.withValues(
                      alpha: widget.palette.isLight ? 0.23 : 0.19,
                    )
                  : (_hovered
                        ? glowAccent.withValues(alpha: 0.075)
                        : Colors.transparent),
              borderRadius: BorderRadius.circular(widget.compact ? 28 : 42),
              border: Border.all(
                color: active ? accent : Colors.transparent,
                width: active ? 2.8 : 1,
              ),
              boxShadow: active
                  ? [
                      BoxShadow(
                        color: glowAccent.withValues(
                          alpha: widget.palette.isLight ? 0.24 : 0.58,
                        ),
                        blurRadius: 26,
                        spreadRadius: -2,
                      ),
                      BoxShadow(
                        color: glowAccent.withValues(
                          alpha: widget.palette.isLight ? 0.12 : 0.28,
                        ),
                        blurRadius: 8,
                        spreadRadius: 0,
                      ),
                    ]
                  : [],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  widget.icon,
                  size: widget.compact ? 16 : 22,
                  color: active ? widget.palette.textPrimary : widget.palette.textSecondary,
                ),
                SizedBox(width: widget.compact ? 6 : 12),
                Text(
                  widget.label,
                  style: _victorMonoStyle(
                    active
                        ? paletteText(widget.palette)
                        : widget.palette.textSecondary,
                    size: widget.compact ? 11 : 16,
                    weight: active ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
            ),
          ),
        ),
      ),
    );
  }

  Color paletteText(EngiOSPalette palette) => palette.textPrimary;
}

class _SegmentDivider extends StatelessWidget {
  final Color color;
  const _SegmentDivider({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 30,
      color: color.withValues(alpha: 0.75),
    );
  }
}

class _BottomControlBar extends StatelessWidget {
  final EngiOSPalette palette;
  final VoidCallback onExamSandbox;
  final VoidCallback onTerminalTap;
  final VoidCallback onTerminalDoubleTap;

  const _BottomControlBar({
    required this.palette,
    required this.onExamSandbox,
    required this.onTerminalTap,
    required this.onTerminalDoubleTap,
  });

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 760;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _ThemePicker(palette: palette),
        Expanded(
          child: Center(
            child: TerminalLauncher(
              palette: palette,
              onTap: onTerminalTap,
              onDoubleTap: onTerminalDoubleTap,
            ),
          ),
        ),
        _ExamSandboxButton(
          onPressed: onExamSandbox,
          palette: palette,
          compact: compact,
        ),
      ],
    );
  }
}


class _ThemePicker extends StatelessWidget {
  final EngiOSPalette palette;
  const _ThemePicker({required this.palette});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EngiOSThemeProvider>();

    return PopupMenuButton<EngiOSTheme>(
      tooltip: 'Change theme',
      onSelected: provider.setTheme,
      color: palette.elevated,
      itemBuilder: (context) => EngiOSTheme.values.map((theme) {
        final option = EngiOSPalette.themes[theme]!;
        return PopupMenuItem<EngiOSTheme>(
          value: theme,
          child: Row(
            children: [
              Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(
                  color: option.accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                option.name,
                style: _victorMonoStyle(palette.textPrimary, size: 12),
              ),
              if (provider.selectedTheme == theme) ...[
                const SizedBox(width: 12),
                Icon(Icons.check_rounded, size: 15, color: palette.accent),
              ],
            ],
          ),
        );
      }).toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'THEME:',
              style: _victorMonoStyle(palette.textSecondary, size: 11),
            ),
            const SizedBox(width: 10),
            Text(
              provider.palette.name.toUpperCase(),
              style: _victorMonoStyle(
                palette.textPrimary,
                size: 11,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 7),
            Icon(
              Icons.expand_more_rounded,
              color: palette.textSecondary,
              size: 15,
            ),
          ],
        ),
      ),
    );
  }
}


class _ExamSandboxButton extends StatefulWidget {
  final VoidCallback onPressed;
  final EngiOSPalette palette;
  final bool compact;

  const _ExamSandboxButton({
    required this.onPressed,
    required this.palette,
    required this.compact,
  });

  @override
  State<_ExamSandboxButton> createState() => _ExamSandboxButtonState();
}

class _ExamSandboxButtonState extends State<_ExamSandboxButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    const warning = Color(0xFFFFB12B);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: EdgeInsets.symmetric(
            horizontal: widget.compact ? 12 : 20,
            vertical: widget.compact ? 10 : 13,
          ),
          decoration: BoxDecoration(
            color: warning.withValues(alpha: _hovered ? 0.13 : 0.045),
            border: Border.all(
              color: warning.withValues(alpha: 0.9),
              width: 1.2,
            ),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(15),
              bottomRight: Radius.circular(15),
              topRight: Radius.circular(5),
              bottomLeft: Radius.circular(5),
            ),
            boxShadow: _hovered
                ? [
                    BoxShadow(
                      color: warning.withValues(alpha: 0.25),
                      blurRadius: 18,
                    ),
                  ]
                : [],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_rounded, color: warning, size: 17),
              const SizedBox(width: 10),
              Text(
                widget.compact ? 'EXAM' : 'EXAM SANDBOX',
                style: _victorMonoStyle(
                  warning,
                  size: widget.compact ? 10 : 12,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BootBackgroundPainter extends CustomPainter {
  final Color accent;
  final Color glowAccent;
  final bool isLight;

  const _BootBackgroundPainter({
    required this.accent,
    required this.glowAccent,
    required this.isLight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _paintCenterGlow(canvas, size);
    _paintCornerCurves(canvas, size);
  }

  void _paintCenterGlow(Canvas canvas, Size size) {
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          glowAccent.withValues(alpha: isLight ? 0.11 : 0.18),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.5, size.height * 0.48),
          radius: size.width * 0.62,
        ),
      );

    canvas.drawRect(Offset.zero & size, glowPaint);
  }

  void _paintCornerCurves(Canvas canvas, Size size) {
    final glowOpacity = isLight ? 0.10 : 0.20;
    final lineOpacity = isLight ? 0.38 : 0.68;

    // Matching curves mirrored across the centre of the screen.
    // Their endpoints meet the screen edges cleanly instead of extending
    // beyond the canvas and appearing unfinished.
    final upperLeftCurve = Path()
      ..moveTo(size.width * 0.34, 0)
      ..cubicTo(
        size.width * 0.20,
        size.height * 0.07,
        size.width * 0.07,
        size.height * 0.20,
        0,
        size.height * 0.34,
      );

    final lowerRightCurve = Path()
      ..moveTo(size.width * 0.66, size.height)
      ..cubicTo(
        size.width * 0.80,
        size.height * 0.93,
        size.width * 0.93,
        size.height * 0.80,
        size.width,
        size.height * 0.66,
      );

    final upperLine = _curveLinePaint(
      bounds: upperLeftCurve.getBounds(),
      opacity: lineOpacity,
      begin: Alignment.topRight,
      end: Alignment.bottomLeft,
    );

    final lowerLine = _curveLinePaint(
      bounds: lowerRightCurve.getBounds(),
      opacity: lineOpacity,
      begin: Alignment.bottomLeft,
      end: Alignment.topRight,
    );

    final upperGlow = _curveGlowPaint(glowOpacity);
    final lowerGlow = _curveGlowPaint(glowOpacity);

    // Draw the soft glow first, followed by the fine gradient strokes.
    canvas.drawPath(upperLeftCurve, upperGlow);
    canvas.drawPath(lowerRightCurve, lowerGlow);
    canvas.drawPath(upperLeftCurve, upperLine);
    canvas.drawPath(lowerRightCurve, lowerLine);
  }

  Paint _curveGlowPaint(double opacity) {
    return Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9)
      ..color = glowAccent.withValues(alpha: opacity);
  }

  Paint _curveLinePaint({
    required Rect bounds,
    required double opacity,
    required Alignment begin,
    required Alignment end,
  }) {
    return Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.45
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        begin: begin,
        end: end,
        colors: [
          accent.withValues(alpha: 0),
          accent.withValues(alpha: opacity * 0.18),
          accent.withValues(alpha: opacity * 0.72),
          accent.withValues(alpha: opacity),
          accent.withValues(alpha: opacity * 0.22),
          accent.withValues(alpha: 0),
        ],
        stops: const [0.0, 0.18, 0.42, 0.62, 0.84, 1.0],
      ).createShader(bounds);
  }

  @override
  bool shouldRepaint(covariant _BootBackgroundPainter oldDelegate) {
    return oldDelegate.accent != accent ||
        oldDelegate.glowAccent != glowAccent ||
        oldDelegate.isLight != isLight;
  }
}