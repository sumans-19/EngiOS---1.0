import 'package:flutter/material.dart';

import 'desktop_theme.dart';
import 'toasts.dart';
import 'top_bar.dart' show Glass;

/// A notification kept in history, with the time it arrived.
class NotificationEntry {
  final DesktopToast toast;
  final DateTime time;
  const NotificationEntry(this.toast, this.time);
}

/// -----------------------------------------------------------------------
/// NotificationCenter: opens from the bell in the top bar and lists every
/// notification from this session, newest first.
/// -----------------------------------------------------------------------
class NotificationCenter extends StatelessWidget {
  final DesktopColors colors;
  final List<NotificationEntry> entries;
  final VoidCallback onClearAll;

  const NotificationCenter({
    super.key,
    required this.colors,
    required this.entries,
    required this.onClearAll,
  });

  @override
  Widget build(BuildContext context) {
    final c = colors;
    final list = entries.reversed.toList();

    return SizedBox(
      width: 340,
      child: Glass(
        colors: c,
        radius: 16,
        blur: 30,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Notifications',
                  style: vm(c.text, size: 13, weight: FontWeight.w600),
                ),
                const Spacer(),
                if (list.isNotEmpty)
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: onClearAll,
                      child: Text(
                        'Clear all',
                        style: vm(c.accentText, size: 11.5),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    "You're all caught up.",
                    style: vm(c.muted, size: 12),
                  ),
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 420),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: list.length,
                  separatorBuilder: (_, i) => Container(
                    height: 1,
                    color: c.line,
                    margin: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  itemBuilder: (context, i) => _entry(c, list[i]),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _entry(DesktopColors c, NotificationEntry e) {
    final t = e.toast;
    final dot = switch (t.kind) {
      ToastKind.ok => c.ok,
      ToastKind.warn => c.warn,
      ToastKind.err => c.err,
      ToastKind.info => c.accent,
    };
    final time =
        '${e.time.hour.toString().padLeft(2, '0')}:${e.time.minute.toString().padLeft(2, '0')}';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t.title,
                style: vm(c.text, size: 12.5, weight: FontWeight.w600),
              ),
              const SizedBox(height: 2),
              Text(t.body, style: vm(c.muted, size: 11.5, height: 1.4)),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(time, style: vm(c.muted, size: 10.5)),
      ],
    );
  }
}
