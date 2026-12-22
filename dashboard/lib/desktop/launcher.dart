import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'apps.dart';
import 'desktop_theme.dart';
import 'engios_icons.dart';
import 'top_bar.dart' show Glass;

/// -----------------------------------------------------------------------
/// LauncherOverlay: press Space (or click the search bar) to open.
/// Type to filter apps, Enter opens the first match, Esc closes.
/// If nothing matches, Enter asks Engin-LLM instead.
/// -----------------------------------------------------------------------
class LauncherOverlay extends StatefulWidget {
  final DesktopColors colors;
  final void Function(DesktopApp app) onOpen;
  final ValueChanged<String> onAsk;
  final VoidCallback onClose;

  const LauncherOverlay({
    super.key,
    required this.colors,
    required this.onOpen,
    required this.onAsk,
    required this.onClose,
  });

  @override
  State<LauncherOverlay> createState() => _LauncherOverlayState();
}

class _LauncherOverlayState extends State<LauncherOverlay> {
  final _query = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _query.dispose();
    _focus.dispose();
    super.dispose();
  }

  List<DesktopApp> get _matches {
    final q = _query.text.trim().toLowerCase();
    if (q.isEmpty) return csApps;
    return csApps
        .where(
          (a) =>
              a.name.toLowerCase().contains(q) ||
              a.description.toLowerCase().contains(q),
        )
        .toList();
  }

  void _submit() {
    final m = _matches;
    if (m.isNotEmpty) {
      widget.onOpen(m.first);
    } else if (_query.text.trim().isNotEmpty) {
      widget.onAsk(_query.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.colors;
    final matches = _matches;
    final q = _query.text.trim();

    return Stack(
      children: [
        // Dimmed backdrop: click to close.
        Positioned.fill(
          child: GestureDetector(
            onTap: widget.onClose,
            child: ColoredBox(
              color: Colors.black.withValues(alpha: c.isLight ? 0.18 : 0.45),
            ),
          ),
        ),
        Align(
          alignment: const Alignment(0, -0.45),
          child: SizedBox(
            width: 620,
            child: Glass(
              colors: c,
              radius: 18,
              blur: 30,
              child: Focus(
                onKeyEvent: (node, e) {
                  if (e is KeyDownEvent &&
                      e.logicalKey == LogicalKeyboardKey.escape) {
                    widget.onClose();
                    return KeyEventResult.handled;
                  }
                  return KeyEventResult.ignored;
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 6, 18, 6),
                      child: Row(
                        children: [
                          Icon(Icons.search_rounded, size: 20, color: c.muted),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _query,
                              focusNode: _focus,
                              autofocus: true,
                              onSubmitted: (_) => _submit(),
                              style: vm(c.text, size: 16),
                              cursorColor: c.accent,
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                hintText: 'Search apps, run a command, or ask',
                                hintStyle: vm(c.muted, size: 16),
                              ),
                            ),
                          ),
                          Text('esc', style: vm(c.muted, size: 11)),
                        ],
                      ),
                    ),
                    Container(height: 1, color: c.line),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 360),
                      child: ListView(
                        shrinkWrap: true,
                        padding: const EdgeInsets.all(8),
                        children: [
                          for (var i = 0; i < matches.length; i++)
                            _row(
                              c,
                              leading: AppTile(app: matches[i], size: 30),
                              title: matches[i].name,
                              subtitle: matches[i].description,
                              highlighted: i == 0,
                              trailing: i == 0 ? '↵' : null,
                              onTap: () => widget.onOpen(matches[i]),
                            ),
                          if (matches.isEmpty && q.isNotEmpty)
                            _row(
                              c,
                              leading: AppTile(app: appById('ai'), size: 30),
                              title: 'Ask Engin-LLM',
                              subtitle: '"$q"',
                              highlighted: true,
                              trailing: '↵',
                              onTap: () => widget.onAsk(q),
                            ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 10),
                      decoration: BoxDecoration(
                        border: Border(top: BorderSide(color: c.line)),
                      ),
                      child: Row(
                        children: [
                          EngiIcon(
                            EngiGlyph.engin,
                            size: 12,
                            color: c.accentText,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'No match? Press Enter to ask Engin-LLM',
                            style: vm(c.muted, size: 11),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _row(
    DesktopColors c, {
    required Widget leading,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool highlighted = false,
    String? trailing,
  }) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: highlighted ? c.accentSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              leading,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: vm(c.text, size: 13.5)),
                    Text(
                      subtitle,
                      style: vm(c.muted, size: 11.5),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (trailing != null)
                Text(trailing, style: vm(c.muted, size: 13)),
            ],
          ),
        ),
      ),
    );
  }
}
