import 'package:flutter/material.dart';
import 'package:xterm/ui.dart';

import '../desktop/apps.dart';
import '../desktop/desktop_theme.dart';
import '../desktop/top_bar.dart' show Glass;
import '../services/terminal_session_service.dart';

/// -----------------------------------------------------------------------
/// EngiOSTerminalPanel
/// -----------------------------------------------------------------------
/// The terminal in the same window style as the CS dashboard: a glass box
/// with a title bar (icon, name, shell, connection status) and one button
/// on the right. Used both on the welcome page and in the pop-out window.
/// -----------------------------------------------------------------------
class EngiOSTerminalPanel extends StatelessWidget {
  final EngiOSTerminalController controller;
  final DesktopColors colors;

  /// The button at the right end of the title bar (pop out or close).
  final IconData actionIcon;
  final String actionTooltip;
  final VoidCallback onAction;

  /// False while the terminal is shown somewhere else, because one shell
  /// can only be sized to one view at a time.
  final bool showTerminal;

  const EngiOSTerminalPanel({
    super.key,
    required this.controller,
    required this.colors,
    required this.actionIcon,
    required this.actionTooltip,
    required this.onAction,
    this.showTerminal = true,
  });

  @override
  Widget build(BuildContext context) {
    final c = colors;
    return Glass(
      colors: c,
      radius: 14,
      blur: 26,
      // Nearly solid, so the wallpaper never makes the text hard to read.
      child: ColoredBox(
        color: c.isLight
            ? const Color(0xB8FFFFFF)
            : c.mBase.withValues(alpha: 0.82),
        child: Column(
          children: [
            _titleBar(),
            Expanded(
              child: showTerminal
                  ? EngiOSTerminalView(controller: controller, colors: c)
                  : Center(
                      child: Text(
                        'The terminal is open in its own window.',
                        style: vm(c.muted, size: 12.5),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _titleBar() {
    final c = colors;
    return Container(
      height: 40,
      padding: const EdgeInsets.fromLTRB(12, 0, 8, 0),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          AppTile(app: appById('term'), size: 20),
          const SizedBox(width: 10),
          Text(
            'Terminal',
            style: vm(c.text, size: 12.5, weight: FontWeight.w600),
          ),
          const SizedBox(width: 8),
          Text(controller.shellName, style: vm(c.muted, size: 11)),
          const Spacer(),
          _ConnectionStatus(controller: controller, colors: c),
          const SizedBox(width: 14),
          _TitleBarButton(
            colors: c,
            icon: actionIcon,
            tooltip: actionTooltip,
            onTap: onAction,
          ),
        ],
      ),
    );
  }
}

/// The terminal itself, in the colours of the current theme.
class EngiOSTerminalView extends StatelessWidget {
  final EngiOSTerminalController controller;
  final DesktopColors colors;

  /// Optional: lets the owner give the terminal the keyboard.
  final FocusNode? focusNode;

  const EngiOSTerminalView({
    super.key,
    required this.controller,
    required this.colors,
    this.focusNode,
  });

  @override
  Widget build(BuildContext context) {
    return TerminalView(
      controller.terminal,
      focusNode: focusNode,
      autofocus: true,
      hardwareKeyboardOnly: true,
      // The panel behind it provides the background.
      backgroundOpacity: 0,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      textStyle: const TerminalStyle(fontFamily: 'VictorMono', fontSize: 13),
      theme: _terminalTheme(colors),
    );
  }
}

/// Command colours: bright on the dark themes, darker on the light theme so
/// they stay readable on white.
TerminalTheme _terminalTheme(DesktopColors c) {
  final light = c.isLight;
  Color pick(int onDark, int onLight) => Color(light ? onLight : onDark);

  return TerminalTheme(
    cursor: c.accent,
    selection: c.accent.withValues(alpha: light ? 0.2 : 0.35),
    foreground: c.text,
    background: light ? const Color(0xFFFFFFFF) : c.mBase,
    black: pick(0xFF101722, 0xFF141821),
    red: pick(0xFFFF6B6B, 0xFFC0262D),
    green: pick(0xFF65D68A, 0xFF0F7A52),
    yellow: pick(0xFFF3C969, 0xFF8A5A00),
    blue: pick(0xFF6B9EFF, 0xFF1D55C4),
    magenta: pick(0xFFC792EA, 0xFF7A35B8),
    cyan: pick(0xFF63C7D8, 0xFF0E7490),
    white: pick(0xFFDCE6F5, 0xFF4F5764),
    brightBlack: pick(0xFF7C8BA3, 0xFF667085),
    brightRed: pick(0xFFFF8585, 0xFFB42318),
    brightGreen: pick(0xFF7BE6A0, 0xFF0B6B47),
    brightYellow: pick(0xFFFFD982, 0xFF8A5A00),
    brightBlue: pick(0xFF8AB2FF, 0xFF1849A9),
    brightMagenta: pick(0xFFD8A9F5, 0xFF6927A3),
    brightCyan: pick(0xFF83DCEB, 0xFF0B5F77),
    brightWhite: pick(0xFFFFFFFF, 0xFF141821),
    searchHitBackground: pick(0xFF665522, 0xFFFFE8A3),
    searchHitBackgroundCurrent: pick(0xFF8A6A20, 0xFFFFD25E),
    searchHitForeground: pick(0xFFFFFFFF, 0xFF141821),
  );
}

/// A dot and a word: is the shell running? Hover it to read any error.
class _ConnectionStatus extends StatelessWidget {
  final EngiOSTerminalController controller;
  final DesktopColors colors;

  const _ConnectionStatus({required this.controller, required this.colors});

  @override
  Widget build(BuildContext context) {
    final c = colors;
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final error = controller.error;
        final (label, dot) = controller.isStarting
            ? ('Starting', c.warn)
            : error != null
            ? ('Attention', c.warn)
            : controller.isReady
            ? ('Connected', c.ok)
            : ('Offline', c.muted);

        final status = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
            ),
            const SizedBox(width: 7),
            Text(label, style: vm(c.muted, size: 11)),
          ],
        );
        return error == null ? status : Tooltip(message: error, child: status);
      },
    );
  }
}

/// Small square button, like the close button on the CS dashboard's windows.
class _TitleBarButton extends StatefulWidget {
  final DesktopColors colors;
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _TitleBarButton({
    required this.colors,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  State<_TitleBarButton> createState() => _TitleBarButtonState();
}

class _TitleBarButtonState extends State<_TitleBarButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.colors;
    return Tooltip(
      message: widget.tooltip,
      waitDuration: const Duration(milliseconds: 600),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: _hovered ? c.accentSoft : c.panel2,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Icon(
              widget.icon,
              size: 14,
              color: _hovered ? c.text : c.muted,
            ),
          ),
        ),
      ),
    );
  }
}
