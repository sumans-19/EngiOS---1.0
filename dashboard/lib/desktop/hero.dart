import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'apps.dart';
import 'desktop_theme.dart';
import 'engios_icons.dart';
import 'top_bar.dart' show Glass;

/// Docker as the desktop shows it.
enum DockerState { stopped, starting, running }

/// -----------------------------------------------------------------------
/// Engin-LLM boot line
/// -----------------------------------------------------------------------
/// HARD-CODED FOR NOW. Engin-LLM is not connected yet, so the line is
/// picked from a fixed list once per boot of the CS domain. Later, replace
/// [pickBootLine] with a call to the local model.
/// -----------------------------------------------------------------------
const List<String> _bootLines = [
  "Welcome to EngiOS. Let's set things up.",
  'A clean slate. What will you build first?',
  'Your CS workspace is ready when you are.',
  'What are we building today?',
];

String pickBootLine() => _bootLines[math.Random().nextInt(_bootLines.length)];

/// -----------------------------------------------------------------------
/// DesktopHero: status chip, greeting, Engin-LLM line, search, Get started.
/// -----------------------------------------------------------------------
class DesktopHero extends StatelessWidget {
  final DesktopColors colors;
  final String greeting; // e.g. "Good evening, Pramathi"
  final String bootLine;
  final DockerState docker;
  final Set<String> busy;

  final VoidCallback onSearch;
  final VoidCallback onOpenWorkspace;
  final VoidCallback onOpenProject;
  final VoidCallback onOpenTerminal;
  final VoidCallback onDocker;
  final VoidCallback onAskAi;

  const DesktopHero({
    super.key,
    required this.colors,
    required this.greeting,
    required this.bootLine,
    required this.docker,
    required this.busy,
    required this.onSearch,
    required this.onOpenWorkspace,
    required this.onOpenProject,
    required this.onOpenTerminal,
    required this.onDocker,
    required this.onAskAi,
  });

  @override
  Widget build(BuildContext context) {
    final c = colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Status chip
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: c.panel2,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: c.line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: c.ok, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Text('CS environment ready', style: vm(c.muted, size: 12)),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(greeting, style: vm(c.muted, size: 13)),
        const SizedBox(height: 10),
        Text(
          bootLine,
          textAlign: TextAlign.center,
          style: vm(
            c.text,
            size: 46,
            weight: FontWeight.w300,
            letterSpacing: -1.1,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            EngiIcon(EngiGlyph.engin, size: 12, color: c.accentText),
            const SizedBox(width: 6),
            Text(
              'written by Engin-LLM for this session',
              style: vm(c.muted, size: 11),
            ),
          ],
        ),
        const SizedBox(height: 30),

        // Search + Open workspace
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SearchField(colors: c, onTap: onSearch),
            const SizedBox(width: 12),
            _PrimaryButton(
              colors: c,
              label: 'Open workspace',
              onTap: onOpenWorkspace,
            ),
          ],
        ),
        const SizedBox(height: 30),

        // Get started
        SizedBox(
          width: 848,
          child: Text('GET STARTED', style: vmLabel(c.muted)),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _StartCard(
              colors: c,
              tile: _ProjectTile(colors: c),
              title: 'Open a project',
              subtitle: 'Pick a folder or clone a Git repository to begin.',
              onTap: onOpenProject,
            ),
            const SizedBox(width: 16),
            _StartCard(
              colors: c,
              tile: AppTile(
                app: appById('term'),
                size: 34,
                busy: busy.contains('term'),
              ),
              title: 'Open Terminal',
              subtitle: 'A full command line, ready to use.',
              onTap: onOpenTerminal,
            ),
            const SizedBox(width: 16),
            _StartCard(
              colors: c,
              tile: AppTile(
                app: appById('ctr'),
                size: 34,
                busy: docker == DockerState.starting,
              ),
              title: switch (docker) {
                DockerState.running => 'Docker is running',
                DockerState.starting => 'Starting Docker…',
                DockerState.stopped => 'Start Docker',
              },
              subtitle: switch (docker) {
                DockerState.running => 'Containers are ready to use.',
                DockerState.starting => 'Bringing up the container engine.',
                DockerState.stopped =>
                  'Turn on containers for databases and services.',
              },
              onTap: onDocker,
            ),
            const SizedBox(width: 16),
            _StartCard(
              colors: c,
              tile: AppTile(app: appById('ai'), size: 34),
              title: 'Ask Engin-LLM',
              subtitle: 'Your offline assistant for errors and questions.',
              onTap: onAskAi,
            ),
          ],
        ),
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  final DesktopColors colors;
  final VoidCallback onTap;
  const _SearchField({required this.colors, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = colors;
    return HoverLift(
      lift: 0,
      onTap: onTap,
      builder: (hover) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: c.glow,
              blurRadius: 50,
              offset: const Offset(0, 24),
              spreadRadius: -30,
            ),
          ],
        ),
        child: Glass(
          colors: c,
          radius: 14,
          blur: 20,
          child: SizedBox(
            width: 520,
            height: 56,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  Icon(Icons.search_rounded, size: 18, color: c.muted),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Search apps, run a command, or ask',
                      style: vm(c.muted, size: 14.5),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: c.line),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text('Space', style: vm(c.muted, size: 11)),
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

class _PrimaryButton extends StatelessWidget {
  final DesktopColors colors;
  final String label;
  final VoidCallback onTap;
  const _PrimaryButton({
    required this.colors,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = colors;
    return HoverLift(
      lift: 2,
      onTap: onTap,
      builder: (hover) => Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 22),
        alignment: Alignment.center,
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
        child: Text(
          label,
          style: vm(c.onAccent, size: 13.5, weight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _ProjectTile extends StatelessWidget {
  final DesktopColors colors;
  const _ProjectTile({required this.colors});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(9.5),
        gradient: LinearGradient(
          colors: [colors.accent, colors.accent2],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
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
      child: Icon(Icons.folder_outlined, size: 16, color: colors.onAccent),
    );
  }
}

class _StartCard extends StatelessWidget {
  final DesktopColors colors;
  final Widget tile;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _StartCard({
    required this.colors,
    required this.tile,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = colors;
    return HoverLift(
      lift: 2,
      onTap: onTap,
      builder: (hover) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 200,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: hover ? c.accent : Colors.transparent),
        ),
        child: Glass(
          colors: c,
          radius: 14,
          blur: 18,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  tile,
                  const Spacer(),
                  Text('→', style: vm(c.muted, size: 15)),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: vm(c.text, size: 12.5, weight: FontWeight.w500),
              ),
              const SizedBox(height: 4),
              Text(subtitle, style: vm(c.muted, size: 11, height: 1.4)),
            ],
          ),
        ),
      ),
    );
  }
}
