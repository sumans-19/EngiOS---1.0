import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import 'apps.dart';
import 'desktop_theme.dart';
import 'engios_icons.dart';
import 'top_bar.dart' show Glass;

/// -----------------------------------------------------------------------
/// DesktopWindow: a movable window with a title bar and a close button.
/// Drag the title bar to move it; click anywhere on it to bring it forward.
/// -----------------------------------------------------------------------
class DesktopWindow extends StatelessWidget {
  final DesktopColors colors;
  final DesktopApp app;
  final String subtitle;
  final Size size;
  final ValueChanged<Offset> onDrag;
  final VoidCallback onFocus;
  final VoidCallback onClose;
  final Widget child;

  const DesktopWindow({
    super.key,
    required this.colors,
    required this.app,
    required this.subtitle,
    required this.size,
    required this.onDrag,
    required this.onFocus,
    required this.onClose,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final c = colors;
    return Listener(
      onPointerDown: (_) => onFocus(),
      child: SizedBox(
        width: size.width,
        height: size.height,
        child: DecoratedBox(
          decoration: const BoxDecoration(),
          child: Glass(
            colors: c,
            radius: 14,
            blur: 26,
            // Windows sit over the desktop, so they are nearly solid to keep
            // text behind them from showing through.
            child: ColoredBox(
              color: c.isLight
                  ? const Color(0x9EFFFFFF)
                  : c.mBase.withValues(alpha: 0.78),
              child: Column(
                children: [
                  // Title bar
                  MouseRegion(
                    cursor: SystemMouseCursors.move,
                    child: GestureDetector(
                      onPanUpdate: (d) => onDrag(d.delta),
                      child: Container(
                        height: 40,
                        padding: const EdgeInsets.fromLTRB(12, 0, 8, 0),
                        decoration: BoxDecoration(
                          border: Border(bottom: BorderSide(color: c.line)),
                        ),
                        child: Row(
                          children: [
                            AppTile(app: app, size: 20),
                            const SizedBox(width: 10),
                            Text(
                              app.name,
                              style: vm(
                                c.text,
                                size: 12.5,
                                weight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                subtitle,
                                style: vm(c.muted, size: 11),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            MouseRegion(
                              cursor: SystemMouseCursors.click,
                              child: GestureDetector(
                                onTap: onClose,
                                child: Tooltip(
                                  message: 'Close',
                                  child: Container(
                                    width: 26,
                                    height: 26,
                                    decoration: BoxDecoration(
                                      color: c.panel2,
                                      borderRadius: BorderRadius.circular(7),
                                    ),
                                    child: Icon(
                                      Icons.close_rounded,
                                      size: 14,
                                      color: c.muted,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(child: child),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// -----------------------------------------------------------------------
/// Window contents
/// -----------------------------------------------------------------------

/// Containers: Docker status and the same start/stop action as the
/// System panel. The container list is not connected yet.
class ContainersWindowBody extends StatelessWidget {
  final DesktopColors colors;
  final bool dockerActive;
  final bool busy;
  final ValueChanged<bool> onDockerToggle;

  const ContainersWindowBody({
    super.key,
    required this.colors,
    required this.dockerActive,
    required this.busy,
    required this.onDockerToggle,
  });

  @override
  Widget build(BuildContext context) {
    final c = colors;
    return Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              FaIcon(
                FontAwesomeIcons.docker,
                size: 26,
                color: dockerActive ? c.accentText : c.muted,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      busy
                          ? 'Working…'
                          : (dockerActive
                                ? 'Docker is running'
                                : 'Docker is stopped'),
                      style: vm(c.text, size: 14, weight: FontWeight.w600),
                    ),
                    const SizedBox(height: 3),
                    Text('docker.service', style: vm(c.muted, size: 11.5)),
                  ],
                ),
              ),
              _SmallButton(
                colors: c,
                label: dockerActive ? 'Stop' : 'Start',
                primary: !dockerActive,
                onTap: busy ? null : () => onDockerToggle(!dockerActive),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(height: 1, color: c.line),
          const SizedBox(height: 18),
          Text('CONTAINERS', style: vmLabel(c.muted)),
          const SizedBox(height: 12),
          Expanded(
            child: Center(
              child: Text(
                // Hard-coded until a container list exists in the backend.
                dockerActive
                    ? 'Your containers will be listed here\nonce this view is connected.'
                    : 'Start Docker to work with containers.',
                textAlign: TextAlign.center,
                style: vm(c.muted, size: 12, height: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Git: placeholder until project and git status are connected.
class GitWindowBody extends StatelessWidget {
  final DesktopColors colors;
  final VoidCallback onOpenProject;

  const GitWindowBody({
    super.key,
    required this.colors,
    required this.onOpenProject,
  });

  @override
  Widget build(BuildContext context) {
    final c = colors;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          EngiIcon(EngiGlyph.git, size: 34, color: c.muted),
          const SizedBox(height: 14),
          Text(
            'No project open',
            style: vm(c.text, size: 14, weight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            'Open a project to see its branch,\nchanges and history here.',
            textAlign: TextAlign.center,
            style: vm(c.muted, size: 12, height: 1.5),
          ),
          const SizedBox(height: 16),
          _SmallButton(
            colors: c,
            label: 'Open a project',
            primary: true,
            onTap: onOpenProject,
          ),
        ],
      ),
    );
  }
}

/// Engin-LLM: chat layout. Replies are hard-coded until Ollama is connected.
class EnginChatBody extends StatefulWidget {
  final DesktopColors colors;
  final String? initialQuestion;

  const EnginChatBody({super.key, required this.colors, this.initialQuestion});

  @override
  State<EnginChatBody> createState() => _EnginChatBodyState();
}

class _ChatMessage {
  final bool fromUser;
  final String text;
  const _ChatMessage(this.fromUser, this.text);
}

class _EnginChatBodyState extends State<EnginChatBody> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<_ChatMessage> _messages = [
    const _ChatMessage(
      false,
      "Hi! I'm Engin-LLM, your offline assistant. Ask me about an error or a command.",
    ),
  ];

  @override
  void initState() {
    super.initState();
    final q = widget.initialQuestion;
    if (q != null && q.trim().isNotEmpty) _send(q);
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send([String? text]) {
    final q = (text ?? _input.text).trim();
    if (q.isEmpty) return;
    setState(() {
      _messages.add(_ChatMessage(true, q));
      _input.clear();
    });
    // HARD-CODED reply until Engin-LLM (Ollama) is connected.
    Future.delayed(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      setState(
        () => _messages.add(
          const _ChatMessage(
            false,
            "I'm not connected yet. Once Ollama is set up, my answers will appear here.",
          ),
        ),
      );
      _scrollDown();
    });
    _scrollDown();
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.colors;
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.all(14),
            itemCount: _messages.length,
            itemBuilder: (context, i) {
              final m = _messages[i];
              return Align(
                alignment: m.fromUser
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  constraints: const BoxConstraints(maxWidth: 300),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: m.fromUser ? c.accentSoft : c.panel2,
                    borderRadius: BorderRadius.circular(12),
                    border: m.fromUser ? null : Border.all(color: c.line),
                  ),
                  child: Text(
                    m.text,
                    style: vm(c.text, size: 12.5, height: 1.45),
                  ),
                ),
              );
            },
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 10, 12),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: c.line)),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  onSubmitted: (_) => _send(),
                  style: vm(c.text, size: 12.5),
                  cursorColor: c.accent,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Ask Engin-LLM…',
                    hintStyle: vm(c.muted, size: 12.5),
                    border: InputBorder.none,
                  ),
                ),
              ),
              _SmallButton(
                colors: c,
                label: 'Send',
                primary: true,
                onTap: () => _send(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SmallButton extends StatelessWidget {
  final DesktopColors colors;
  final String label;
  final bool primary;
  final VoidCallback? onTap;

  const _SmallButton({
    required this.colors,
    required this.label,
    this.primary = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = colors;
    final enabled = onTap != null;
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: onTap,
        child: Opacity(
          opacity: enabled ? 1 : 0.5,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: primary ? c.accent : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
              border: primary ? null : Border.all(color: c.line),
            ),
            child: Text(
              label,
              style: vm(
                primary ? c.onAccent : c.text,
                size: 12,
                weight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
