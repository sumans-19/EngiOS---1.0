import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../desktop/apps.dart';
import '../desktop/desktop_theme.dart';
import '../desktop/dock.dart';
import '../desktop/hero.dart';
import '../desktop/launcher.dart';
import '../desktop/notification_center.dart';
import '../desktop/system_monitor.dart';
import '../desktop/system_panel.dart';
import '../desktop/toasts.dart';
import '../desktop/top_bar.dart';
import '../desktop/wallpaper.dart';
import '../desktop/windows.dart';
import '../models/system_telemetry.dart';
import '../services/system_service.dart';
import '../services/terminal_session_service.dart';
import '../theme/app_theme.dart';
import '../widgets/engios_terminal.dart';
import 'mode_selection_screen.dart';

/// -----------------------------------------------------------------------
/// CSDashboardScreen: the Calm desktop for Computer Science mode.
/// -----------------------------------------------------------------------
/// Layers, back to front: wallpaper, hero, dock, windows, notifications,
/// panels, top bar, launcher. Backend calls are unchanged: SystemService
/// does all system work.
/// -----------------------------------------------------------------------
class CSDashboardScreen extends StatefulWidget {
  const CSDashboardScreen({super.key});

  @override
  State<CSDashboardScreen> createState() => _CSDashboardScreenState();
}

/// Which panel hangs from the top bar, if any.
enum _TopPanel { none, system, notifications }

/// Overall size of the desktop UI (1.0 = original size).
const double _uiScale = 0.86;

class _CSDashboardScreenState extends State<CSDashboardScreen> {
  Timer? _clockTimer;
  DateTime _now = DateTime.now();

  // Telemetry
  StreamSubscription<SystemMetrics>? _metricsSub;
  SystemMetrics _metrics = SystemMetrics.empty();
  final List<double> _cpuHistory = List<double>.filled(40, 0, growable: true);
  bool _hasHistory = false;

  // Desktop state
  DesktopWallpaper _wallpaper = DesktopWallpaper.aurora;
  _TopPanel _panel = _TopPanel.none;
  bool _launcherOpen = false;
  final FocusNode _desktopFocus = FocusNode(debugLabel: 'desktop');

  // Picked once each time the CS domain boots (hard-coded list for now).
  final String _bootLine = pickBootLine();

  // Apps
  final Set<String> _busy = <String>{};
  final Set<String> _running = <String>{};
  bool _dockerStarting = false;
  bool _dockerStopping = false;

  // Windows: position per open window, and their order (last = front).
  final Map<String, Offset> _winPos = <String, Offset>{};
  final List<String> _winOrder = <String>[];
  String? _aiQuestion;

  // The shell behind the Terminal window. It starts when the window opens and
  // stops when the window closes.
  EngiOSTerminalController? _terminal;
  final FocusNode _terminalFocus = FocusNode(debugLabel: 'terminal');

  // Notifications: pop-ups on screen + history for the bell.
  final List<DesktopToast> _toasts = <DesktopToast>[];
  final List<NotificationEntry> _history = <NotificationEntry>[];
  int _unread = 0;
  int _toastId = 0;

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });

    // Same start-up calls as before: Docker check + stats polling.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final service = context.read<SystemService>();
      _metrics = service.lastMetrics;
      _metricsSub = service.metricsStream.listen(_onMetrics);
      service.checkDockerStatus().then((active) {
        if (!active && mounted) {
          _toast(
            ToastKind.warn,
            'Docker is stopped',
            'The CS profile uses Docker. Start it now?',
            actionLabel: 'Start Docker',
            onAction: _startDocker,
          );
        }
      });
      service.getSystemStats();
      service.startStatsPolling();
    });
  }

  void _onMetrics(SystemMetrics m) {
    if (!mounted) return;
    setState(() {
      _metrics = m;
      if (!_hasHistory) {
        // First reading: start the graph flat at the current value.
        _cpuHistory.fillRange(0, _cpuHistory.length, m.cpuUsagePercent);
        _hasHistory = true;
      }
      _cpuHistory
        ..removeAt(0)
        ..add(m.cpuUsagePercent);
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _metricsSub?.cancel();
    _terminal?.removeListener(_onTerminalChanged);
    _terminal?.dispose();
    _terminalFocus.dispose();
    _desktopFocus.dispose();
    super.dispose();
  }

  // ---- Actions kept from the previous dashboard ----------------------------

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
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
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

  void _switchDomain() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const ModeSelectionScreen()),
      (route) => false,
    );
  }

  // ---- Notifications -----------------------------------------------------------

  void _toast(
    ToastKind kind,
    String title,
    String body, {
    String? actionLabel,
    VoidCallback? onAction,
    Duration? autoClose,
  }) {
    final id = ++_toastId;
    final t = DesktopToast(
      id: id,
      kind: kind,
      title: title,
      body: body,
      actionLabel: actionLabel,
      onAction: onAction,
    );
    setState(() {
      _toasts.add(t);
      if (_toasts.length > 3) _toasts.removeAt(0);
      _history.add(NotificationEntry(t, DateTime.now()));
      if (_panel != _TopPanel.notifications) _unread++;
    });
    if (autoClose != null) {
      Future.delayed(autoClose, () => _closeToast(id));
    }
  }

  void _closeToast(int id) {
    if (!mounted) return;
    setState(() => _toasts.removeWhere((t) => t.id == id));
  }

  void _togglePanel(_TopPanel p) {
    setState(() {
      _panel = _panel == p ? _TopPanel.none : p;
      if (_panel == _TopPanel.notifications) {
        _unread = 0;
        _toasts.clear(); // they are all in the list now
      }
    });
  }

  // ---- Apps and windows ----------------------------------------------------------

  Future<void> _openApp(DesktopApp app) async {
    setState(() => _launcherOpen = false);

    if (app.action == AppAction.window) {
      _openWindow(app.id);
      return;
    }
    if (_busy.contains(app.id)) return;

    setState(() => _busy.add(app.id));
    final result = await context.read<SystemService>().launchApp(app.command!);
    if (!mounted) return;
    setState(() {
      _busy.remove(app.id);
      if (result.success) _running.add(app.id);
    });

    if (result.success) {
      _toast(
        ToastKind.ok,
        '${app.name} is open',
        'Launched successfully.',
        autoClose: const Duration(seconds: 3),
      );
    } else {
      _toast(
        ToastKind.err,
        "Couldn't open ${app.name}",
        result.error ?? result.stderr,
      );
    }
  }

  static const Map<String, Offset> _defaultWinPos = {
    'ctr': Offset(130, 140),
    'git': Offset(520, 200),
    'ai': Offset(900, 110),
    'mon': Offset(360, 110),
    'term': Offset(300, 130),
  };

  static const Map<String, Size> _winSize = {
    'ctr': Size(460, 320),
    'git': Size(440, 300),
    'ai': Size(420, 440),
    'mon': Size(660, 560),
    'term': Size(820, 480),
  };

  void _openWindow(String id, {String? question}) {
    if (id == 'term') _prepareTerminal();
    setState(() {
      _winPos.putIfAbsent(
        id,
        () => _defaultWinPos[id] ?? const Offset(300, 150),
      );
      _winOrder
        ..remove(id)
        ..add(id);
      _running.add(id);
      if (id == 'ai') _aiQuestion = question;
    });
  }

  void _closeWindow(String id) {
    final terminal = id == 'term' ? _terminal : null;
    setState(() {
      _winOrder.remove(id);
      _winPos.remove(id);
      _running.remove(id);
      if (terminal != null) _terminal = null;
    });
    if (terminal != null) {
      terminal.removeListener(_onTerminalChanged);
      terminal.dispose();
      _desktopFocus.requestFocus();
    }
  }

  /// Starts a shell for the Terminal window, or a new one if the last shell
  /// has ended (for example after typing "exit"), and gives it the keyboard.
  void _prepareTerminal() {
    final old = _terminal;
    if (old == null || old.error != null) {
      old?.removeListener(_onTerminalChanged);
      old?.dispose();
      _terminal = EngiOSTerminalController()..addListener(_onTerminalChanged);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _terminal != null) _terminalFocus.requestFocus();
    });
  }

  void _onTerminalChanged() {
    if (mounted) setState(() {});
  }

  /// Text beside the Terminal window's name, e.g. "PowerShell · connected".
  String get _terminalSubtitle {
    final terminal = _terminal;
    if (terminal == null) return '';
    final status = terminal.isStarting
        ? 'starting'
        : terminal.error ?? (terminal.isReady ? 'connected' : 'offline');
    return '${terminal.shellName} · $status';
  }

  void _focusWindow(String id) {
    if (_winOrder.isNotEmpty && _winOrder.last == id) return;
    setState(() {
      _winOrder
        ..remove(id)
        ..add(id);
    });
  }

  void _moveWindow(String id, Offset delta, Size screen) {
    setState(() {
      final p = (_winPos[id] ?? Offset.zero) + delta;
      final size = _winSize[id]!;
      _winPos[id] = Offset(
        p.dx.clamp(-size.width + 80, screen.width - 80),
        p.dy.clamp(60, screen.height - 60),
      );
    });
  }

  // Same Docker logic as the previous dashboard: systemctl, then re-check.
  Future<void> _startDocker() => _setDocker(true);

  Future<void> _setDocker(bool start) async {
    final service = context.read<SystemService>();
    if (_dockerStarting || _dockerStopping) return;
    if (start == service.dockerActive) return;
    setState(() {
      start ? _dockerStarting = true : _dockerStopping = true;
      _toasts.removeWhere((t) => t.actionLabel == 'Start Docker');
    });
    try {
      await Process.run('systemctl', [start ? 'start' : 'stop', 'docker']);
    } catch (_) {
      // Surfaced via checkDockerStatus() below regardless of outcome.
    } finally {
      if (mounted) {
        final active = await service.checkDockerStatus();
        if (mounted) {
          setState(() {
            _dockerStarting = false;
            _dockerStopping = false;
          });
          if (start) {
            active
                ? _toast(
                    ToastKind.ok,
                    'Docker is running',
                    'Containers are ready to use.',
                    autoClose: const Duration(seconds: 3),
                  )
                : _toast(
                    ToastKind.err,
                    "Docker didn't start",
                    'Check that the docker service is installed and you have permission.',
                  );
          } else if (active) {
            _toast(
              ToastKind.err,
              "Docker didn't stop",
              'You may need permission to stop the docker service.',
            );
          }
        }
      }
    }
  }

  /// Opens EngiOS's own System Monitor window (no external app needed).
  void _openSystemMonitor() {
    setState(() => _panel = _TopPanel.none);
    _openWindow('mon');
  }

  void _openWorkspace() => _openApp(appById('code'));

  void _openLauncher() => setState(() {
    _launcherOpen = true;
    _panel = _TopPanel.none;
  });

  void _closeLauncher() {
    setState(() => _launcherOpen = false);
    _desktopFocus.requestFocus();
  }

  /// Space opens the launcher, but only when nothing else has the keyboard
  /// (so typing a space in the Engin-LLM chat does not open it).
  KeyEventResult _onDesktopKey(FocusNode node, KeyEvent e) {
    if (e is KeyDownEvent &&
        e.logicalKey == LogicalKeyboardKey.space &&
        !_launcherOpen &&
        FocusManager.instance.primaryFocus == _desktopFocus) {
      _openLauncher();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  String get _userName {
    final env = Platform.environment;
    var raw = env['USER'] ?? env['LOGNAME'] ?? '';
    if (raw.isEmpty && (env['HOME'] ?? '').isNotEmpty) {
      raw = env['HOME']!.split('/').where((p) => p.isNotEmpty).last;
    }
    if (raw.isEmpty) return '';
    return raw[0].toUpperCase() + raw.substring(1);
  }

  String _partOfDay() {
    final h = _now.hour;
    if (h < 12) return 'morning';
    if (h < 18) return 'afternoon';
    return 'evening';
  }

  // ---- Build -----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<EngiOSThemeProvider>().selectedTheme;
    final c = DesktopColors.of(theme);
    final service = context.watch<SystemService>();
    final dockerBusy = _dockerStarting || _dockerStopping;

    return Scaffold(
      backgroundColor: c.mBase,
      body: Focus(
        focusNode: _desktopFocus,
        autofocus: true,
        onKeyEvent: _onDesktopKey,
        child: LayoutBuilder(
          builder: (context, outer) {
            // The desktop is laid out on a slightly larger virtual screen and
            // scaled down by _uiScale. Change that one number to make the
            // whole desktop bigger or smaller.
            final screen = Size(
              outer.maxWidth / _uiScale,
              outer.maxHeight / _uiScale,
            );
            return FittedBox(
              fit: BoxFit.fill,
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: screen.width,
                height: screen.height,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // 1. Wallpaper (clicking it gives the keyboard back to the desktop)
                    GestureDetector(
                      onTap: () => _desktopFocus.requestFocus(),
                      child: DesktopWallpaperView(
                        colors: c,
                        wallpaper: _wallpaper,
                      ),
                    ),

                    // 2. Hero (scales down to fit smaller screens, e.g. a VirtualBox window)
                    Positioned(
                      top: 70,
                      bottom: 200,
                      left: 24,
                      right: 24,
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: DesktopHero(
                            colors: c,
                            greeting: _userName.isEmpty
                                ? 'Good ${_partOfDay()}'
                                : 'Good ${_partOfDay()}, $_userName',
                            bootLine: _bootLine,
                            docker: service.dockerActive
                                ? DockerState.running
                                : (_dockerStarting
                                      ? DockerState.starting
                                      : DockerState.stopped),
                            busy: _busy,
                            onSearch: _openLauncher,
                            onOpenWorkspace: _openWorkspace,
                            onOpenProject: () => _openApp(appById('code')),
                            onOpenTerminal: () => _openApp(appById('term')),
                            onDocker: service.dockerActive
                                ? () => _openWindow('ctr')
                                : _startDocker,
                            onAskAi: () => _openWindow('ai'),
                          ),
                        ),
                      ),
                    ),

                    // 3. Dock
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 18,
                      child: Center(
                        child: DesktopDock(
                          colors: c,
                          busy: _busy,
                          running: _running,
                          onOpen: _openApp,
                          onAllApps: _openLauncher,
                        ),
                      ),
                    ),

                    // 4. Windows (last in the list is in front)
                    for (final id in _winOrder)
                      Positioned(
                        key: ValueKey('win-$id'),
                        left: _winPos[id]!.dx,
                        top: _winPos[id]!.dy,
                        child: DesktopWindow(
                          colors: c,
                          app: appById(id),
                          subtitle: switch (id) {
                            'ctr' =>
                              service.dockerActive
                                  ? 'docker · online'
                                  : 'docker · stopped',
                            'git' => 'no project',
                            'mon' => service.hostInfo.hostname,
                            'term' => _terminalSubtitle,
                            _ => 'not connected',
                          },
                          size: _winSize[id]!,
                          onDrag: (d) => _moveWindow(id, d, screen),
                          onFocus: () => _focusWindow(id),
                          onClose: () => _closeWindow(id),
                          child: switch (id) {
                            'ctr' => ContainersWindowBody(
                              colors: c,
                              dockerActive: service.dockerActive,
                              busy: dockerBusy,
                              onDockerToggle: _setDocker,
                            ),
                            'git' => GitWindowBody(
                              colors: c,
                              onOpenProject: () => _openApp(appById('code')),
                            ),
                            'term' => EngiOSTerminalView(
                              key: ObjectKey(_terminal),
                              controller: _terminal!,
                              colors: c,
                              focusNode: _terminalFocus,
                            ),
                            'mon' => SystemMonitorBody(
                              colors: c,
                              metrics: _metrics,
                              cpuHistory: List<double>.of(_cpuHistory),
                              host: service.hostInfo,
                              sessionUptime: service.appUptime,
                            ),
                            _ => EnginChatBody(
                              key: ValueKey('chat-$_aiQuestion'),
                              colors: c,
                              initialQuestion: _aiQuestion,
                            ),
                          },
                        ),
                      ),

                    // 5. Notification pop-ups
                    Positioned(
                      top: 66,
                      right: 20,
                      child: ToastStack(
                        colors: c,
                        toasts: _toasts,
                        onClose: _closeToast,
                      ),
                    ),

                    // 6. Panels from the top bar (click outside to close)
                    if (_panel != _TopPanel.none) ...[
                      Positioned.fill(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() => _panel = _TopPanel.none),
                        ),
                      ),
                      Positioned(
                        top: 66,
                        right: 20,
                        bottom: 20,
                        child: Align(
                          alignment: Alignment.topRight,
                          child: SingleChildScrollView(
                            child: _panel == _TopPanel.system
                                ? SystemPanel(
                                    colors: c,
                                    metrics: _metrics,
                                    cpuHistory: List<double>.of(_cpuHistory),
                                    host: service.hostInfo,
                                    sessionUptime: service.appUptime,
                                    dockerActive: service.dockerActive,
                                    dockerBusy: dockerBusy,
                                    onDockerToggle: _setDocker,
                                    aiConnected:
                                        false, // hard-coded until an Ollama check exists
                                    wallpaper: _wallpaper,
                                    onWallpaper: (w) =>
                                        setState(() => _wallpaper = w),
                                    onOpenSystemMonitor: _openSystemMonitor,
                                  )
                                : NotificationCenter(
                                    colors: c,
                                    entries: _history,
                                    onClearAll: () =>
                                        setState(() => _history.clear()),
                                  ),
                          ),
                        ),
                      ),
                    ],

                    // 7. Top bar
                    Positioned(
                      top: 16,
                      left: 20,
                      right: 20,
                      child: DesktopTopBar(
                        colors: c,
                        now: _now,
                        metrics: _metrics,
                        cpuHistory: _cpuHistory.sublist(
                          _cpuHistory.length - 16,
                        ),
                        dockerActive: service.dockerActive,
                        aiConnected:
                            false, // hard-coded until an Ollama check exists
                        systemPanelOpen: _panel == _TopPanel.system,
                        unreadNotifications: _unread,
                        onBellTap: () => _togglePanel(_TopPanel.notifications),
                        onDomainTap: _switchDomain,
                        onTelemetryTap: () => _togglePanel(_TopPanel.system),
                        onLockTap: _confirmExamLock,
                      ),
                    ),

                    // 8. Launcher (Space, or click the search bar / All apps)
                    if (_launcherOpen)
                      Positioned.fill(
                        child: LauncherOverlay(
                          colors: c,
                          onOpen: _openApp,
                          onAsk: (q) {
                            setState(() => _launcherOpen = false);
                            _openWindow('ai', question: q);
                          },
                          onClose: _closeLauncher,
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
