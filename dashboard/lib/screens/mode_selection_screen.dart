import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../desktop/apps.dart';
import '../desktop/desktop_theme.dart';
import '../desktop/top_bar.dart' show Glass;
import '../desktop/wallpaper.dart';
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

/// This screen uses the same colours as the CS dashboard ([DesktopColors]).
/// Shared widgets that still expect an [EngiOSPalette] (terminal, dialogs)
/// get one built from those colours, so everything here matches.
EngiOSPalette _paletteFrom(EngiOSPalette base, DesktopColors c) {
  final panel = c.glass.withValues(alpha: 1);
  return EngiOSPalette(
    name: base.name,
    isLight: base.isLight,
    background: c.mBase,
    surface: panel,
    elevated: panel,
    border: c.line,
    muted: c.panel2,
    accent: c.accent,
    accentDim: c.accentText,
    accentGlow: c.accent,
    textPrimary: c.text,
    textSecondary: c.muted,
    textDisabled: c.muted.withValues(alpha: 0.7),
  );
}

/// Dialog theme in this screen's colours, set in Victor Mono.
Widget _themedDialog({
  required EngiOSPalette palette,
  required WidgetBuilder builder,
}) {
  final theme = AppTheme.themeFor(palette);
  return Theme(
    data: theme.copyWith(
      textTheme: theme.textTheme.apply(fontFamily: _victorMonoFontFamily),
      dialogTheme: theme.dialogTheme.copyWith(
        titleTextStyle: _victorMonoStyle(
          palette.textPrimary,
          size: 16,
          weight: FontWeight.w600,
        ),
      ),
    ),
    child: Builder(builder: builder),
  );
}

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

  _WorkspaceDomain? _selectedDomain;
  String? _spawningKey;
  final ScrollController _pageScrollController = ScrollController();
  late final EngiOSTerminalController _terminalController;
  bool _floatingTerminalOpen = false;
  final FocusNode _screenFocus = FocusNode(debugLabel: 'mode-selection');

  /// Colours of the current theme, for dialogs opened from callbacks.
  EngiOSPalette _readPalette() {
    final provider = context.read<EngiOSThemeProvider>();
    return _paletteFrom(
      provider.palette,
      DesktopColors.of(provider.selectedTheme),
    );
  }

  @override
  void initState() {
    super.initState();
    _terminalController = EngiOSTerminalController();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..forward();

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
    _pageScrollController.dispose();
    _terminalController.dispose();
    _screenFocus.dispose();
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

    final colors = DesktopColors.of(
      context.read<EngiOSThemeProvider>().selectedTheme,
    );
    var windowSize = const Size(900, 540);

    await showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.38),
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, updateDialog) {
          // Never larger than the screen, minus the 24 px margin.
          final screen = MediaQuery.sizeOf(context);
          final maxWidth = math.max(320.0, screen.width - 48);
          final maxHeight = math.max(240.0, screen.height - 48);
          final size = Size(
            math.min(windowSize.width, maxWidth),
            math.min(windowSize.height, maxHeight),
          );

          return Center(
            child: Material(
              type: MaterialType.transparency,
              child: SizedBox.fromSize(
                size: size,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: EngiOSTerminalPanel(
                        controller: _terminalController,
                        colors: colors,
                        actionIcon: Icons.close_rounded,
                        actionTooltip: 'Close terminal window',
                        onAction: () => Navigator.of(dialogContext).pop(),
                      ),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: MouseRegion(
                        cursor: SystemMouseCursors.resizeUpLeftDownRight,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          // The window stays centred, so it grows by twice
                          // the drag to keep its corner under the pointer.
                          onPanUpdate: (details) => updateDialog(() {
                            windowSize = Size(
                              (size.width + details.delta.dx * 2).clamp(
                                math.min(560.0, maxWidth),
                                maxWidth,
                              ),
                              (size.height + details.delta.dy * 2).clamp(
                                math.min(320.0, maxHeight),
                                maxHeight,
                              ),
                            );
                          }),
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CustomPaint(
                              painter: _ResizeGripPainter(colors.muted),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    if (mounted) setState(() => _floatingTerminalOpen = false);
  }

  void _selectDomain(_WorkspaceDomain domain) {
    if (_spawningKey != null) return;
    // Take the keyboard back from the terminal so ENTER boots the domain.
    _screenFocus.requestFocus();
    HapticFeedback.selectionClick();
    setState(() => _selectedDomain = domain);
  }

  /// Clicking the selected domain again returns to the welcome view.
  void _onDomainClicked(_WorkspaceDomain domain) {
    if (_spawningKey != null) return;
    if (_selectedDomain == domain) {
      _screenFocus.requestFocus();
      setState(() => _selectedDomain = null);
    } else {
      _selectDomain(domain);
    }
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
    final palette = _readPalette();
    showDialog<void>(
      context: context,
      builder: (_) => _themedDialog(
        palette: palette,
        builder: (dialogContext) => AlertDialog(
          title: const Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: AppColors.amber,
                size: 20,
              ),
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
      ),
    );
  }

  void _goToCsDashboard() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, _, _) => const CSDashboardScreen(),
        transitionsBuilder: (_, animation, _, child) {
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
    final palette = _readPalette();
    showDialog<void>(
      context: context,
      builder: (_) => _themedDialog(
        palette: palette,
        builder: (dialogContext) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.lock_clock_rounded, color: AppColors.amber, size: 20),
              SizedBox(width: 10),
              Text('Exam Sandbox'),
            ],
          ),
          content: SizedBox(
            width: 420,
            child: Text(
              'This launches a locked-down, network-restricted environment '
              'intended for proctored exams. Installed dev tools and role '
              'configuration will be temporarily suspended.',
              style: _victorMonoStyle(palette.textSecondary, size: 12.5),
            ),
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final systemService = context.watch<SystemService>();
    final themeProvider = context.watch<EngiOSThemeProvider>();
    final colors = DesktopColors.of(themeProvider.selectedTheme);
    final palette = _paletteFrom(themeProvider.palette, colors);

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
      focusNode: _screenFocus,
      autofocus: true,
      onKeyEvent: _handleKey,
      child: Theme(
        data: victorTheme,
        child: Scaffold(
          backgroundColor: palette.background,
          body: Stack(
            fit: StackFit.expand,
            children: [
              // Same Aurora wallpaper as the CS dashboard.
              IgnorePointer(
                child: DesktopWallpaperView(
                  colors: colors,
                  wallpaper: DesktopWallpaper.aurora,
                ),
              ),
              IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(painter: _CornerCurvesPainter(colors)),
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
                                        colors: colors,
                                      ),
                                      const Spacer(flex: 3),
                                      _WelcomePanel(
                                        selectedDomain: _selectedDomain,
                                        onSelect: _onDomainClicked,
                                        onBoot: _launchSelectedDomain,
                                        starting: _spawningKey != null,
                                        colors: colors,
                                        compact: compact,
                                      ),
                                      const Spacer(flex: 4),
                                      _BottomControlBar(
                                        colors: colors,
                                        onExamSandbox: _enterExamSandbox,
                                        onTerminalTap: _scrollToTerminal,
                                        onTerminalDoubleTap:
                                            _openFloatingTerminal,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              // The terminal, below the first screen.
                              Container(
                                height: 470,
                                margin: EdgeInsets.fromLTRB(
                                  horizontal,
                                  0,
                                  horizontal,
                                  28,
                                ),
                                child: EngiOSTerminalPanel(
                                  controller: _terminalController,
                                  colors: colors,
                                  showTerminal: !_floatingTerminalOpen,
                                  actionIcon: Icons.open_in_new_rounded,
                                  actionTooltip: 'Open in its own window',
                                  onAction: _openFloatingTerminal,
                                ),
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

/// Hover, cursor and tap handling for the buttons on this screen.
/// The builder gets `true` while the pointer is over the button.
class _Hoverable extends StatefulWidget {
  final Widget Function(bool hovered) builder;
  final VoidCallback? onTap;
  final VoidCallback? onDoubleTap;
  final String? tooltip;

  const _Hoverable({
    required this.builder,
    this.onTap,
    this.onDoubleTap,
    this.tooltip,
  });

  @override
  State<_Hoverable> createState() => _HoverableState();
}

class _HoverableState extends State<_Hoverable> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    Widget result = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: widget.builder(_hovered),
    );
    // The theme picker handles its own taps, so it passes no callbacks.
    if (widget.onTap != null || widget.onDoubleTap != null) {
      result = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onDoubleTap: widget.onDoubleTap,
        child: result,
      );
    }
    if (widget.tooltip != null) {
      result = Tooltip(
        message: widget.tooltip!,
        waitDuration: const Duration(milliseconds: 600),
        child: result,
      );
    }
    return result;
  }
}

/// The CS dashboard's glass box, with an accent outline while hovered.
class _GlassBox extends StatelessWidget {
  final DesktopColors colors;
  final double height;
  final double? width;
  final EdgeInsetsGeometry padding;
  final bool hovered;
  final Widget child;

  const _GlassBox({
    required this.colors,
    required this.child,
    this.height = 38,
    this.width,
    this.padding = EdgeInsets.zero,
    this.hovered = false,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: width,
      height: height,
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: colors.accent.withValues(alpha: hovered ? 1 : 0),
        ),
      ),
      child: Glass(colors: colors, padding: padding, child: child),
    );
  }
}

class _SettingsButton extends StatelessWidget {
  final EngiOSPalette palette;
  final DesktopColors colors;

  const _SettingsButton({required this.palette, required this.colors});

  void _openSettingsNotice(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => _themedDialog(
        palette: palette,
        builder: (dialogContext) => AlertDialog(
          title: Text(
            'ENGIOS // SYSTEM SETTINGS',
            style: _victorMonoStyle(
              palette.textPrimary,
              size: 14,
              weight: FontWeight.w600,
            ),
          ),
          content: Text(
            'The System Settings panel is being prepared.',
            style: _victorMonoStyle(palette.textSecondary, size: 12),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('CLOSE'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _Hoverable(
      tooltip: 'System Settings',
      onTap: () => _openSettingsNotice(context),
      builder: (hovered) => _GlassBox(
        colors: colors,
        width: 38,
        hovered: hovered,
        child: Icon(
          Icons.settings_rounded,
          size: 17,
          color: hovered ? colors.text : colors.muted,
        ),
      ),
    );
  }
}

class _TopSystemBar extends StatelessWidget {
  final SystemService systemService;
  final EngiOSPalette palette;
  final DesktopColors colors;

  const _TopSystemBar({
    required this.systemService,
    required this.palette,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final c = colors;
    final hostname = systemService.hostInfo.hostname.trim().isEmpty
        ? 'Unknown'
        : systemService.hostInfo.hostname.trim();
    final online = systemService.dockerActive;

    return Row(
      children: [
        _SettingsButton(palette: palette, colors: c),
        const SizedBox(width: 8),
        _GlassBox(
          colors: c,
          padding: const EdgeInsets.fromLTRB(9, 0, 14, 0),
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
                  style: _victorMonoStyle(
                    c.onAccent,
                    size: 12,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'EngiOS',
                style: _victorMonoStyle(
                  c.text,
                  size: 12.5,
                  weight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 10),
              _BarDivider(color: c.line),
              const SizedBox(width: 10),
              Text('Arch 6.x', style: _victorMonoStyle(c.muted, size: 12.5)),
            ],
          ),
        ),
        const SizedBox(width: 16),
        // Shrinks instead of overflowing when the window is narrow.
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: _GlassBox(
              colors: c,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _BarValue(
                    label: 'UPTIME',
                    value: systemService.appUptime,
                    colors: c,
                  ),
                  const SizedBox(width: 12),
                  _BarDivider(color: c.line),
                  const SizedBox(width: 12),
                  _BarValue(label: 'HOST', value: hostname, colors: c),
                  const SizedBox(width: 12),
                  _BarDivider(color: c.line),
                  const SizedBox(width: 12),
                  FaIcon(FontAwesomeIcons.docker, size: 15, color: c.muted),
                  const SizedBox(width: 8),
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: online ? c.ok : c.err,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    online ? 'Docker online' : 'Docker offline',
                    style: _victorMonoStyle(c.text, size: 12.5),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A small label and its value, like "CPU 12%" on the CS dashboard.
class _BarValue extends StatelessWidget {
  final String label;
  final String value;
  final DesktopColors colors;

  const _BarValue({
    required this.label,
    required this.value,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: vmLabel(colors.muted)),
        const SizedBox(width: 8),
        Text(
          value,
          style: _victorMonoStyle(
            colors.text,
            size: 12.5,
            weight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _BarDivider extends StatelessWidget {
  final Color color;
  const _BarDivider({required this.color});

  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 16, color: color);
}

class _WelcomePanel extends StatelessWidget {
  final _WorkspaceDomain? selectedDomain;
  final ValueChanged<_WorkspaceDomain> onSelect;
  final VoidCallback onBoot;
  final bool starting;
  final DesktopColors colors;
  final bool compact;

  const _WelcomePanel({
    required this.selectedDomain,
    required this.onSelect,
    required this.onBoot,
    required this.starting,
    required this.colors,
    required this.compact,
  });

  String get _heading => switch (selectedDomain) {
    _WorkspaceDomain.cs => 'Computer Science',
    _WorkspaceDomain.iot => 'Electronics / IoT',
    _WorkspaceDomain.mech => 'Mechanical / CAD',
    null => 'Welcome to ',
  };

  /// Mode name (accent colour) and the tools it brings (quiet colour).
  (String, String) get _subtitle => switch (selectedDomain) {
    _WorkspaceDomain.cs => ('Dev mode', ' · Docker · Node · GCC'),
    _WorkspaceDomain.iot => ('Embedded mode', ' · KiCad · GPIO · Serial'),
    _WorkspaceDomain.mech => ('Design mode', ' · FreeCAD · OpenFOAM'),
    null => ('', 'Choose one of the domains below'),
  };

  String get _shortName => switch (selectedDomain) {
    _WorkspaceDomain.cs => 'CS',
    _WorkspaceDomain.iot => 'IoT',
    _WorkspaceDomain.mech => 'MECH',
    null => '',
  };

  @override
  Widget build(BuildContext context) {
    final c = colors;
    final isWelcome = selectedDomain == null;
    final (mode, tools) = _subtitle;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text.rich(
            TextSpan(
              text: _heading,
              children: [
                if (isWelcome)
                  TextSpan(
                    text: 'EngiOS',
                    style: TextStyle(color: c.accentText),
                  ),
              ],
            ),
            textAlign: TextAlign.center,
            style: _victorMonoStyle(
              c.text,
              size: compact ? 30 : 52,
              weight: FontWeight.w300,
            ).copyWith(height: 1, letterSpacing: compact ? -0.6 : -1.1),
          ),
        ),
        SizedBox(height: compact ? 14 : 24),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: mode,
                style: TextStyle(color: c.accentText),
              ),
              TextSpan(text: tools),
            ],
          ),
          textAlign: TextAlign.center,
          style: _victorMonoStyle(c.muted, size: compact ? 12 : 16),
        ),
        if (!isWelcome) ...[
          SizedBox(height: compact ? 24 : 41),
          _BootButton(
            startingLabel: starting ? 'Starting $_shortName…' : null,
            onTap: onBoot,
            colors: c,
            compact: compact,
          ),
        ],
        SizedBox(
          height: compact ? (isWelcome ? 36 : 24) : (isWelcome ? 108 : 41),
        ),
        _DomainBar(
          selected: selectedDomain,
          onSelect: onSelect,
          colors: c,
          compact: compact,
        ),
      ],
    );
  }
}

/// Boots the selected domain with a click or the Enter key. Styled like
/// "Open workspace" on the CS dashboard; shows progress while starting.
class _BootButton extends StatelessWidget {
  final String? startingLabel;
  final VoidCallback onTap;
  final DesktopColors colors;
  final bool compact;

  const _BootButton({
    required this.startingLabel,
    required this.onTap,
    required this.colors,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final c = colors;
    final starting = startingLabel != null;

    return HoverLift(
      lift: starting ? 0 : 4,
      onTap: starting ? () {} : onTap,
      builder: (_) => Container(
        height: compact ? 40 : 48,
        padding: EdgeInsets.symmetric(horizontal: compact ? 18 : 22),
        decoration: BoxDecoration(
          color: c.accent,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: c.glow,
              blurRadius: 36,
              offset: const Offset(0, 16),
              spreadRadius: -18,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              startingLabel ?? 'Enter to boot',
              style: _victorMonoStyle(
                c.onAccent,
                size: compact ? 12.5 : 14,
                weight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 17,
              height: 17,
              child: starting
                  ? Padding(
                      padding: const EdgeInsets.all(1.5),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: c.onAccent,
                      ),
                    )
                  : Icon(
                      Icons.subdirectory_arrow_left_rounded,
                      size: 17,
                      color: c.onAccent,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// CS | IoT | MECH on one glass bar.
class _DomainBar extends StatelessWidget {
  final _WorkspaceDomain? selected;
  final ValueChanged<_WorkspaceDomain> onSelect;
  final DesktopColors colors;
  final bool compact;

  const _DomainBar({
    required this.selected,
    required this.onSelect,
    required this.colors,
    required this.compact,
  });

  static const _domains = [
    (_WorkspaceDomain.cs, 'CS', Icons.code_rounded),
    (_WorkspaceDomain.iot, 'IoT', Icons.memory_rounded),
    (_WorkspaceDomain.mech, 'MECH', Icons.view_in_ar_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final c = colors;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: compact ? 400 : 580),
      child: SizedBox(
        height: compact ? 50 : 64,
        child: Glass(
          colors: c,
          radius: compact ? 16 : 20,
          padding: const EdgeInsets.all(5),
          child: Row(
            children: [
              for (final (domain, label, icon) in _domains) ...[
                if (domain != _WorkspaceDomain.cs)
                  Container(
                    width: 1,
                    height: compact ? 24 : 30,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    color: c.line,
                  ),
                Expanded(child: _segment(domain, label, icon)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _segment(_WorkspaceDomain domain, String label, IconData icon) {
    final c = colors;
    final active = selected == domain;
    final dimmed = selected != null && !active;

    return _Hoverable(
      onTap: () => onSelect(domain),
      builder: (hovered) => AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        height: double.infinity,
        decoration: BoxDecoration(
          color: active
              ? c.accentSoft
              : (hovered ? c.panel2 : c.panel2.withValues(alpha: 0)),
          borderRadius: BorderRadius.circular(compact ? 11 : 14),
          border: Border.all(color: c.accent.withValues(alpha: active ? 1 : 0)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: compact ? 18 : 22, color: c.accentText),
            SizedBox(width: compact ? 8 : 12),
            Text(
              label,
              style: _victorMonoStyle(
                dimmed && !hovered ? c.muted : c.text,
                size: compact ? 13 : 16,
                weight: active ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomControlBar extends StatelessWidget {
  final DesktopColors colors;
  final VoidCallback onExamSandbox;
  final VoidCallback onTerminalTap;
  final VoidCallback onTerminalDoubleTap;

  const _BottomControlBar({
    required this.colors,
    required this.onExamSandbox,
    required this.onTerminalTap,
    required this.onTerminalDoubleTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = colors;

    // Equal side columns keep Terminal in the exact centre of the screen.
    return Row(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: _ThemePicker(colors: c),
          ),
        ),
        const SizedBox(width: 12),
        _Hoverable(
          tooltip: 'Click to scroll to terminal • Double-click to pop out',
          onTap: onTerminalTap,
          onDoubleTap: onTerminalDoubleTap,
          builder: (hovered) => _GlassBox(
            colors: c,
            height: 40,
            hovered: hovered,
            padding: const EdgeInsets.fromLTRB(8, 0, 14, 0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppTile(app: appById('term'), size: 24),
                const SizedBox(width: 10),
                Text(
                  'Terminal',
                  style: _victorMonoStyle(
                    c.text,
                    size: 12.5,
                    weight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: _ExamSandboxButton(onPressed: onExamSandbox, colors: c),
          ),
        ),
      ],
    );
  }
}

class _ThemePicker extends StatelessWidget {
  final DesktopColors colors;
  const _ThemePicker({required this.colors});

  /// "AZURE NOIR" -> "Azure Noir"
  static String _name(EngiOSTheme theme) => EngiOSPalette.themes[theme]!.name
      .split(' ')
      .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
      .join(' ');

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EngiOSThemeProvider>();
    final c = colors;

    return PopupMenuButton<EngiOSTheme>(
      tooltip: 'Change theme',
      onSelected: provider.setTheme,
      borderRadius: BorderRadius.circular(11),
      color: c.glass.withValues(alpha: 1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: c.line),
      ),
      itemBuilder: (context) => [
        for (final theme in EngiOSTheme.values)
          PopupMenuItem<EngiOSTheme>(
            value: theme,
            child: Row(
              children: [
                Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    color: DesktopColors.of(theme).accent,
                    shape: BoxShape.circle,
                    border: Border.all(color: c.line),
                  ),
                ),
                const SizedBox(width: 10),
                Text(_name(theme), style: _victorMonoStyle(c.text, size: 12.5)),
                if (provider.selectedTheme == theme) ...[
                  const SizedBox(width: 12),
                  Icon(Icons.check_rounded, size: 15, color: c.accentText),
                ],
              ],
            ),
          ),
      ],
      child: _Hoverable(
        builder: (hovered) => _GlassBox(
          colors: c,
          height: 40,
          hovered: hovered,
          padding: const EdgeInsets.fromLTRB(14, 0, 12, 0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('THEME', style: vmLabel(c.muted)),
              const SizedBox(width: 9),
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: c.accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 9),
              Flexible(
                child: Text(
                  _name(provider.selectedTheme),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _victorMonoStyle(
                    c.text,
                    size: 12.5,
                    weight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Icon(Icons.expand_more_rounded, color: c.muted, size: 15),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExamSandboxButton extends StatelessWidget {
  final VoidCallback onPressed;
  final DesktopColors colors;

  const _ExamSandboxButton({required this.onPressed, required this.colors});

  @override
  Widget build(BuildContext context) {
    final warn = colors.warn;

    return _Hoverable(
      onTap: onPressed,
      builder: (hovered) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 40,
        padding: const EdgeInsets.fromLTRB(13, 0, 15, 0),
        decoration: BoxDecoration(
          // Solid yellow tones, so the wallpaper doesn't turn them grey.
          color: colors.isLight
              ? const Color(0xFFFCE9BF)
              : const Color(0xFF46340A),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: warn.withValues(alpha: hovered ? 1 : 0.5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_rounded, color: warn, size: 16),
            const SizedBox(width: 9),
            Text(
              'Exam Sandbox',
              style: _victorMonoStyle(
                warn,
                size: 12.5,
                weight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The two signature corner curves, drawn over the wallpaper. They mirror
/// each other across the centre and meet the screen edges cleanly.
class _CornerCurvesPainter extends CustomPainter {
  final DesktopColors colors;
  const _CornerCurvesPainter(this.colors);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;

    final upperLeft = Path()
      ..moveTo(w * 0.34, 0)
      ..cubicTo(w * 0.20, h * 0.07, w * 0.07, h * 0.20, 0, h * 0.34);
    final lowerRight = Path()
      ..moveTo(w * 0.66, h)
      ..cubicTo(w * 0.80, h * 0.93, w * 0.93, h * 0.80, w, h * 0.66);

    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9)
      ..color = colors.accent.withValues(alpha: 0.32);

    canvas.drawPath(upperLeft, glow);
    canvas.drawPath(lowerRight, glow);
    canvas.drawPath(
      upperLeft,
      _line(upperLeft.getBounds(), Alignment.topRight, Alignment.bottomLeft),
    );
    canvas.drawPath(
      lowerRight,
      _line(lowerRight.getBounds(), Alignment.bottomLeft, Alignment.topRight),
    );
  }

  Paint _line(Rect bounds, Alignment begin, Alignment end) {
    final a = colors.accent;
    return Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        begin: begin,
        end: end,
        colors: [
          a.withValues(alpha: 0),
          a.withValues(alpha: 0.17),
          a.withValues(alpha: 0.68),
          colors.accentText.withValues(alpha: 0.95),
          a.withValues(alpha: 0.21),
          a.withValues(alpha: 0),
        ],
        stops: const [0.0, 0.18, 0.42, 0.62, 0.84, 1.0],
      ).createShader(bounds);
  }

  @override
  bool shouldRepaint(covariant _CornerCurvesPainter old) =>
      old.colors != colors;
}

/// Two short diagonal lines in the corner of the pop-out terminal.
class _ResizeGripPainter extends CustomPainter {
  final Color color;
  const _ResizeGripPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(17, 9), const Offset(9, 17), paint);
    canvas.drawLine(const Offset(17, 13.5), const Offset(13.5, 17), paint);
  }

  @override
  bool shouldRepaint(covariant _ResizeGripPainter old) => old.color != color;
}
