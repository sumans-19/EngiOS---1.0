import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import 'desktop_theme.dart';
import 'engios_icons.dart';

/// What happens when an app is opened.
enum AppAction {
  /// Runs an external program through SystemService.launchApp().
  launch,

  /// Opens a window inside EngiOS (added in step 5).
  window,
}

/// One app shown in the dock, the Get started cards and the launcher.
class DesktopApp {
  final String id;
  final String name;
  final String description;
  final AppAction action;

  /// Command passed to SystemService.launchApp() for [AppAction.launch].
  final String? command;
  final List<Color> gradient;
  final Widget Function(double size) icon;

  const DesktopApp({
    required this.id,
    required this.name,
    required this.description,
    required this.action,
    this.command,
    required this.gradient,
    required this.icon,
  });
}

Widget _material(IconData data, double size) =>
    Icon(data, size: size, color: Colors.white);
Widget _glyph(EngiGlyph g, double size) =>
    EngiIcon(g, size: size, color: Colors.white);

/// The apps on the CS desktop. Commands are the same ones the old
/// Quick Launcher used.
final List<DesktopApp> csApps = [
  DesktopApp(
    id: 'code',
    name: 'VS Code',
    description: 'Open a project in the editor',
    action: AppAction.launch,
    command: 'code',
    gradient: const [Color(0xFF3B8CF0), Color(0xFF1D55C4)],
    icon: (s) => _glyph(EngiGlyph.vscode, s),
  ),
  DesktopApp(
    id: 'term',
    name: 'Terminal',
    description: 'Bash shell',
    action: AppAction.launch,
    command: 'gnome-terminal',
    gradient: const [Color(0xFF39404D), Color(0xFF14171D)],
    icon: (s) => _material(Icons.terminal_rounded, s),
  ),
  DesktopApp(
    id: 'ctr',
    name: 'Containers',
    description: 'Docker daemon and containers',
    action: AppAction.window,
    gradient: const [Color(0xFF23BCD4), Color(0xFF0A7287)],
    icon: (s) =>
        FaIcon(FontAwesomeIcons.docker, size: s * 0.95, color: Colors.white),
  ),
  DesktopApp(
    id: 'git',
    name: 'Git',
    description: 'Branch, changes and history',
    action: AppAction.window,
    gradient: const [Color(0xFFF4743F), Color(0xFFC03D10)],
    icon: (s) => _glyph(EngiGlyph.git, s),
  ),
  DesktopApp(
    id: 'ai',
    name: 'Engin-LLM',
    description: 'Offline assistant for errors',
    action: AppAction.window,
    gradient: const [Color(0xFF9A6BFF), Color(0xFF5A36D6)],
    icon: (s) => _glyph(EngiGlyph.engin, s),
  ),
  DesktopApp(
    id: 'web',
    name: 'Browser',
    description: 'Web browser',
    action: AppAction.launch,
    command: 'firefox',
    gradient: const [Color(0xFF17C08A), Color(0xFF057A58)],
    icon: (s) => _material(Icons.public_rounded, s),
  ),
  DesktopApp(
    id: 'mon',
    name: 'System Monitor',
    description: 'CPU, memory, disk and processes',
    action: AppAction.window,
    gradient: const [Color(0xFF4C8DFF), Color(0xFF2347B8)],
    icon: (s) => _material(Icons.monitor_heart_outlined, s),
  ),
  DesktopApp(
    id: 'postman',
    name: 'Postman',
    description: 'API testing',
    action: AppAction.launch,
    command: 'postman',
    gradient: const [Color(0xFFFF8A4C), Color(0xFFE0531F)],
    icon: (s) => _material(Icons.send_rounded, s),
  ),
];

DesktopApp appById(String id) => csApps.firstWhere((a) => a.id == id);

/// -----------------------------------------------------------------------
/// AppTile: the coloured, rounded app icon used everywhere on the desktop.
/// -----------------------------------------------------------------------
class AppTile extends StatelessWidget {
  final DesktopApp app;
  final double size;
  final bool busy;

  const AppTile({
    super.key,
    required this.app,
    this.size = 58,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final radius = size * 0.28;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          colors: app.gradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.28)),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0xB3000000),
            blurRadius: 22,
            offset: Offset(0, 10),
            spreadRadius: -10,
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          app.icon(size * 0.45),
          if (busy)
            Container(
              decoration: BoxDecoration(
                color: Colors.black45,
                borderRadius: BorderRadius.circular(radius),
              ),
              alignment: Alignment.center,
              child: SizedBox(
                width: size * 0.3,
                height: size * 0.3,
                child: const CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A gentle lift on hover, used by dock icons and cards.
class HoverLift extends StatefulWidget {
  final Widget Function(bool hover) builder;
  final VoidCallback onTap;
  final double lift;
  final String? tooltip;

  const HoverLift({
    super.key,
    required this.builder,
    required this.onTap,
    this.lift = 6,
    this.tooltip,
  });

  @override
  State<HoverLift> createState() => _HoverLiftState();
}

class _HoverLiftState extends State<HoverLift> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    Widget w = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedSlide(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          offset: Offset(0, _hover ? -widget.lift / 100 : 0),
          child: widget.builder(_hover),
        ),
      ),
    );
    if (widget.tooltip != null) {
      w = Tooltip(
        message: widget.tooltip!,
        waitDuration: const Duration(milliseconds: 600),
        child: w,
      );
    }
    return w;
  }
}

/// Shared label style for app names under icons.
TextStyle appLabel(DesktopColors c, bool hover) =>
    vm(hover ? c.text : c.muted, size: 11);
