import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../chess/engine/engine_level.dart';
import '../../core/theme/tokens.dart';
import '../../core/util/format.dart';
import '../game/saved_game.dart';
import 'game_record.dart';
import 'player_stats.dart';

/// One row in the game history list.
class GameRecordTile extends StatelessWidget {
  const GameRecordTile({super.key, required this.game});
  final GameRecord game;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final c = game.config;
    final outcome = outcomeFor(game);

    final (badge, badgeColor) = switch (outcome) {
      Outcome.win => ('W', KColors.emerald),
      Outcome.loss => ('L', KColors.danger),
      Outcome.draw => ('D', scheme.onSurfaceVariant),
      null => (game.result.score, scheme.onSurfaceVariant),
    };

    final opponent = c.mode == GameMode.passAndPlay
        ? 'Pass & Play'
        : 'vs ${EngineLevel.byId(c.level).name} · as ${c.playerSide.name}';
    final tc = c.timeControl?.label ?? 'No clock';
    final fullMoves = (game.moves.length + 1) ~/ 2;

    return ListTile(
      onTap: () => context.push('/history/${game.id}'),
      leading: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: badgeColor.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(KRadius.sm),
        ),
        child: Text(
          badge,
          style: t.labelLarge?.copyWith(color: badgeColor, fontWeight: FontWeight.w800),
        ),
      ),
      title: Text(opponent, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text('${game.result.reasonText} · $fullMoves moves · $tc', maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(formatWhen(game.endedAt), style: t.bodySmall),
          if (game.analysis != null) ...[
            const SizedBox(height: KSpace.xxs),
            Icon(Icons.insights, size: 16, color: scheme.primary, semanticLabel: 'Reviewed'),
          ],
        ],
      ),
    );
  }
}
