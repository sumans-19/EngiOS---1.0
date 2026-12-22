import 'package:flutter/material.dart';

import 'apps.dart';
import 'desktop_theme.dart';
import 'top_bar.dart' show Glass;

/// -----------------------------------------------------------------------
/// DesktopDock: pinned apps at the bottom of the screen.
/// Code and run tools | assistant and web | All apps.
/// -----------------------------------------------------------------------
class DesktopDock extends StatelessWidget {
  final DesktopColors colors;

  /// Apps that are launching right now (show a spinner).
  final Set<String> busy;

  /// Apps that are running or have an open window (show a dot).
  final Set<String> running;

  final void Function(DesktopApp app) onOpen;
  final VoidCallback onAllApps;

  const DesktopDock({
    super.key,
    required this.colors,
    required this.busy,
    required this.running,
    required this.onOpen,
    required this.onAllApps,
  });

  static const _groupA = ['code', 'term', 'ctr', 'git'];
  static const _groupB = ['ai', 'web'];

  @override
  Widget build(BuildContext context) {
    final c = colors;
    Widget sep() => Container(
      width: 1,
      height: 64,
      margin: const EdgeInsets.fromLTRB(6, 4, 6, 0),
      color: c.line,
    );

    return Glass(
      colors: c,
      radius: 24,
      blur: 28,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final id in _groupA) _item(appById(id)),
          sep(),
          for (final id in _groupB) _item(appById(id)),
          sep(),
          _allApps(),
        ],
      ),
    );
  }

  Widget _item(DesktopApp app) {
    final c = colors;
    return HoverLift(
      tooltip: app.description,
      onTap: () => onOpen(app),
      builder: (hover) => SizedBox(
        width: 76,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTile(app: app, busy: busy.contains(app.id)),
            const SizedBox(height: 7),
            Text(
              app.name,
              style: appLabel(c, hover),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: running.contains(app.id) ? c.text : Colors.transparent,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _allApps() {
    final c = colors;
    return HoverLift(
      tooltip: 'All apps',
      onTap: onAllApps,
      builder: (hover) => SizedBox(
        width: 76,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: c.panel2,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: c.line),
              ),
              alignment: Alignment.center,
              child: SizedBox(
                width: 30,
                height: 30,
                child: GridView.count(
                  crossAxisCount: 3,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  physics: const NeverScrollableScrollPhysics(),
                  children: List.generate(
                    9,
                    (_) => DecoratedBox(
                      decoration: BoxDecoration(
                        color: c.muted,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 7),
            Text('All apps', style: appLabel(c, hover)),
            const SizedBox(height: 9),
          ],
        ),
      ),
    );
  }
}
