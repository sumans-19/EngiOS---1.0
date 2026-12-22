import 'package:flutter/material.dart';

import 'desktop_theme.dart';
import 'top_bar.dart' show Glass;

enum ToastKind { ok, warn, err, info }

/// A notification that slides in on the right side of the desktop.
class DesktopToast {
  final int id;
  final ToastKind kind;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  const DesktopToast({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });
}

class ToastStack extends StatelessWidget {
  final DesktopColors colors;
  final List<DesktopToast> toasts;
  final void Function(int id) onClose;

  const ToastStack({
    super.key,
    required this.colors,
    required this.toasts,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // Newest on top, since the stack hangs from the top-right corner.
        for (final t in toasts.reversed)
          Padding(
            key: ValueKey(t.id),
            padding: const EdgeInsets.only(bottom: 10),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              builder: (context, v, child) => Opacity(
                opacity: v,
                child: Transform.translate(
                  offset: Offset(30 * (1 - v), 0),
                  child: child,
                ),
              ),
              child: _ToastCard(
                colors: colors,
                toast: t,
                onClose: () => onClose(t.id),
              ),
            ),
          ),
      ],
    );
  }
}

class _ToastCard extends StatelessWidget {
  final DesktopColors colors;
  final DesktopToast toast;
  final VoidCallback onClose;

  const _ToastCard({
    required this.colors,
    required this.toast,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final c = colors;
    final dot = switch (toast.kind) {
      ToastKind.ok => c.ok,
      ToastKind.warn => c.warn,
      ToastKind.err => c.err,
      ToastKind.info => c.accent,
    };
    return SizedBox(
      width: 320,
      child: Glass(
        colors: c,
        radius: 14,
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        child: Row(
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
                    toast.title,
                    style: vm(c.text, size: 12.5, weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 3),
                  Text(toast.body, style: vm(c.muted, size: 11.5, height: 1.4)),
                  if (toast.actionLabel != null) ...[
                    const SizedBox(height: 8),
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: toast.onAction,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: c.accent,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Text(
                            toast.actionLabel!,
                            style: vm(
                              c.onAccent,
                              size: 11.5,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: onClose,
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Icon(Icons.close_rounded, size: 14, color: c.muted),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
