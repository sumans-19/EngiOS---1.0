import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:xterm/ui.dart';

import '../services/terminal_session_service.dart';
import '../theme/app_theme.dart';

/// Terminal presentation shared by the inline panel and floating window.
class EngiOSTerminalView extends StatelessWidget {
  final EngiOSTerminalController controller;

  const EngiOSTerminalView({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.watch<EngiOSThemeProvider>().palette;

    return Container(
      color: const Color(0xFF080D16),
      child: TerminalView(
  controller.terminal,
  autofocus: true,
  hardwareKeyboardOnly: true,
  backgroundOpacity: 1,
  textStyle: const TerminalStyle(
    fontFamily: 'VictorMono',
    fontSize: 13,
  ),
        theme: TerminalTheme(
          cursor: palette.accent,
          selection: palette.accent.withValues(alpha: 0.35),
          foreground: const Color(0xFFDCE6F5),
          background: const Color(0xFF080D16),
          black: const Color(0xFF101722),
          red: const Color(0xFFFF6B6B),
          green: const Color(0xFF65D68A),
          yellow: const Color(0xFFF3C969),
          blue: const Color(0xFF6B9EFF),
          magenta: const Color(0xFFC792EA),
          cyan: const Color(0xFF63C7D8),
          white: const Color(0xFFDCE6F5),
          brightBlack: const Color(0xFF65748B),
          brightRed: const Color(0xFFFF8585),
          brightGreen: const Color(0xFF7BE6A0),
          brightYellow: const Color(0xFFFFD982),
          brightBlue: const Color(0xFF8AB2FF),
          brightMagenta: const Color(0xFFD8A9F5),
          brightCyan: const Color(0xFF83DCEB),
          brightWhite: Colors.white,
          searchHitBackground: const Color(0xFF665522),
          searchHitBackgroundCurrent: const Color(0xFF8A6A20),
          searchHitForeground: Colors.white,
        ),
      ),
    );
  }
}

/// Compact, understated terminal launcher used in the welcome screen footer.
class TerminalLauncher extends StatefulWidget {
  final EngiOSPalette palette;
  final VoidCallback onTap;
  final VoidCallback onDoubleTap;

  const TerminalLauncher({
    super.key,
    required this.palette,
    required this.onTap,
    required this.onDoubleTap,
  });

  @override
  State<TerminalLauncher> createState() => _TerminalLauncherState();
}

class _TerminalLauncherState extends State<TerminalLauncher> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;

    return Tooltip(
      message: 'Click to scroll to terminal • Double-click to pop out',
      waitDuration: const Duration(milliseconds: 500),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          onDoubleTap: widget.onDoubleTap,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 160),
            opacity: _hovered ? 1 : 0.76,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.terminal_rounded,
                    size: 14,
                    color: _hovered ? palette.accent : palette.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'TERMINAL',
                    style: TextStyle(
                      fontFamily: 'VictorMono',
                      fontSize: 10,
                      letterSpacing: 1.1,
                      fontWeight: FontWeight.w600,
                      color: _hovered ? palette.textPrimary : palette.textSecondary,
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
}

/// Dedicated terminal destination below the welcome screen's first viewport.
class TerminalSection extends StatelessWidget {
  final EngiOSTerminalController controller;
  final EngiOSPalette palette;
  final bool showTerminal;

  const TerminalSection({
    super.key,
    required this.controller,
    required this.palette,
    required this.showTerminal,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 470,
      margin: const EdgeInsets.fromLTRB(24, 8, 24, 28),
      decoration: BoxDecoration(
        color: const Color(0xFF080D16),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _TerminalTitleBar(palette: palette, controller: controller),
          Expanded(
            child: showTerminal
                ? EngiOSTerminalView(controller: controller)
                : const SizedBox.expand(),
          ),
        ],
      ),
    );
  }
}

class _TerminalTitleBar extends StatelessWidget {
  final EngiOSPalette palette;
  final EngiOSTerminalController controller;

  const _TerminalTitleBar({
    required this.palette,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF111A29),
        border: Border(bottom: BorderSide(color: palette.border)),
      ),
      child: Row(
        children: [
          const Icon(Icons.terminal_rounded, size: 15, color: Color(0xFF75A7FF)),
          const SizedBox(width: 9),
          const Text(
            'ENGIOS TERMINAL',
            style: TextStyle(
              color: Color(0xFFDCE6F5),
              fontFamily: 'VictorMono',
              fontSize: 10,
              letterSpacing: 1,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 10),
                    Text(
            controller.shellName,
            style: const TextStyle(
              color: Color(0xFF8FA8C8),
              fontFamily: 'VictorMono',
              fontSize: 9,
              letterSpacing: 0.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          AnimatedBuilder(
            animation: controller,
            builder: (context, child) {
              final label = controller.isStarting
                  ? 'STARTING'
                  : controller.error != null
                      ? 'ATTENTION'
                      : controller.isReady
                          ? 'CONNECTED'
                          : 'OFFLINE';
              final color = controller.error != null
                  ? const Color(0xFFFFB454)
                  : controller.isReady
                      ? const Color(0xFF65D68A)
                      : const Color(0xFF71839D);

              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    label,
                    style: TextStyle(
                      color: color,
                      fontFamily: 'VictorMono',
                      fontSize: 9,
                      letterSpacing: 0.7,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
