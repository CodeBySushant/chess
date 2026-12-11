import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../chess/engine/engine_level.dart';
import '../../core/theme/tokens.dart';
import '../game/game_controller.dart';
import 'game_setup.dart';

/// Resume the unfinished game.
class ContinueCard extends StatelessWidget {
  const ContinueCard({super.key, required this.saved});
  final SavedGame saved;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final c = saved.config;
    final who = c.mode == GameMode.passAndPlay
        ? 'Pass & Play'
        : 'vs ${EngineLevel.byId(c.level).name} · you play ${c.playerSide.name}';
    final tc = c.timeControl == null ? '' : ' · ${c.timeControl!.label}';
    final moveNo = (saved.moves.length + 1) ~/ 2;
    return Card(
      color: scheme.primaryContainer,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/game', extra: GameRouteArgs(c, resume: saved)),
        child: Padding(
          padding: const EdgeInsets.all(KSpace.lg),
          child: Row(
            children: [
              Icon(Icons.play_circle_fill, size: 40, color: scheme.primary),
              const SizedBox(width: KSpace.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Continue game', style: t.titleMedium?.copyWith(color: scheme.onPrimaryContainer)),
                    const SizedBox(height: KSpace.xxs),
                    Text(
                      '$who$tc · move $moveNo',
                      style: t.bodySmall?.copyWith(color: scheme.onPrimaryContainer.withValues(alpha: 0.8)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

