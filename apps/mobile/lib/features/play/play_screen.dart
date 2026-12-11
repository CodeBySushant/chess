import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/tokens.dart';
import '../../core/widgets/ui_kit.dart';
import '../game/game_controller.dart';
import '../game/saved_game.dart' show savedGameProvider;
import 'continue_card.dart';
import 'game_setup.dart';

/// Play tab: resume, or start a game.
class PlayScreen extends ConsumerWidget {
  const PlayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedGameProvider);
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final hasSaved = saved != null;

    return Scaffold(
      body: Stack(
        children: [
          const HeroBackdrop(maxHeight: 320),
          SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 56, 20, 28),
                  children: [
                    Text('Play', style: t.displaySmall?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                      'Choose how you want to play.',
                      style: t.titleMedium?.copyWith(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w400),
                    ),
                    const SizedBox(height: 44),
                    if (saved != null) ...[
                      ContinueCard(saved: saved),
                      const SizedBox(height: 16),
                    ],
                    _ModeCard(
                      title: 'Play Computer',
                      subtitle: 'Five levels, from Beginner to Expert',
                      icon: Icons.memory_rounded,
                      art: const _PieceArt(['wN'], tint: Color(0xFF2A2114)),
                      gold: true,
                      onTap: () => showGameSetup(context, GameMode.vsComputer, replacesSaved: hasSaved),
                    ),
                    const SizedBox(height: 14),
                    _ModeCard(
                      title: 'Pass & Play',
                      subtitle: 'Two players on one device',
                      icon: Icons.people_alt_rounded,
                      art: const _PieceArt(['wK', 'bK']),
                      onTap: () => showGameSetup(context, GameMode.passAndPlay, replacesSaved: hasSaved),
                    ),
                    const SizedBox(height: 14),
                    _ModeCard(
                      title: 'Play Online',
                      subtitle: 'Real opponents, coming with accounts',
                      icon: Icons.public_rounded,
                      badge: 'Coming soon',
                      dimmed: true,
                      onTap: () => _showOnlineSheet(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Large mode card: icon, title, subtitle, and optional piece art on the right.
class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    this.art,
    this.badge,
    this.gold = false,
    this.dimmed = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final Widget? art;
  final String? badge;
  final bool gold;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    const ink = Color(0xFF1B1206);
    final fg = gold ? ink : scheme.onSurface;
    final sub = gold ? ink.withValues(alpha: 0.72) : scheme.onSurfaceVariant;
    final accent = accentGold(context);

    final card = Tappable(
      onTap: onTap,
      gradient: gold
          ? const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [KColors.goldLight, Color(0xFFE2B35C), KColors.goldDeep],
            )
          : null,
      color: gold ? null : scheme.surfaceContainer,
      border: gold ? null : scheme.outline,
      shadow: gold ? KColors.gold.withValues(alpha: 0.3) : null,
      radius: 20,
      child: Stack(
        children: [
          if (art != null) Positioned(right: 16, top: 0, bottom: 0, child: Center(child: art)),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 116),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: gold ? ink.withValues(alpha: 0.12) : accent.withValues(alpha: 0.12),
                    ),
                    child: Icon(icon, size: 28, color: gold ? ink : accent),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        OneLine(title, style: t.titleLarge?.copyWith(color: fg, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(subtitle, style: t.bodyMedium?.copyWith(color: sub), maxLines: 2),
                        if (badge != null) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(KRadius.pill),
                              border: Border.all(color: accent),
                            ),
                            child: Text(
                              badge!,
                              style: t.labelSmall?.copyWith(color: accent, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  // Leave room for the art.
                  SizedBox(width: art == null ? 0 : 64),
                  Icon(Icons.chevron_right_rounded, color: gold ? ink : scheme.onSurfaceVariant),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    return dimmed ? Opacity(opacity: 0.7, child: card) : card;
  }
}

/// One or two pieces drawn faintly on the right of a card.
class _PieceArt extends StatelessWidget {
  const _PieceArt(this.pieces, {this.tint});
  final List<String> pieces;

  /// Recolours the pieces (used on the gold card); null keeps them as drawn.
  final Color? tint;

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: tint == null ? 0.35 : 0.25,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final p in pieces)
              SvgPicture.asset(
                'assets/pieces/cburnett/$p.svg',
                height: pieces.length == 1 ? 84 : 58,
                colorFilter: tint == null ? null : ColorFilter.mode(tint!, BlendMode.srcIn),
                excludeFromSemantics: true,
              ),
          ],
        ),
      );
}

void _showOnlineSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.public_rounded, size: 40, color: accentGold(ctx)),
            const SizedBox(height: 12),
            Text('Online play is coming soon', style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: 6),
            const Text(
              'Rated games against real people need accounts and the game server, which are next on the roadmap.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    ),
  );
}
