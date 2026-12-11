import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../chess/chess_position.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/ui_kit.dart';
import '../board/chess_board.dart';
import '../game/game_controller.dart';
import '../settings/settings_controller.dart';
import 'bots.dart';
import 'game_setup.dart';

/// Gold banner to resume the unfinished game, with a thumbnail of the position.
class ContinueCard extends ConsumerWidget {
  const ContinueCard({super.key, required this.saved});
  final SavedGame saved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final board = ref.watch(settingsProvider.select((s) => s.boardTheme));
    final c = saved.config;
    final vsComputer = c.mode == GameMode.vsComputer;
    final who = vsComputer ? 'vs ${Bot.byLevel(c.level).name} · you play ${c.playerSide.name}' : 'Pass & Play';
    final tc = c.timeControl == null ? 'No clock' : c.timeControl!.label;
    final moveNo = (saved.moves.length + 2) ~/ 2;
    const ink = Color(0xFF1B1206);

    final pos = ChessPosition();
    for (final m in saved.moves) {
      if (pos.play(ChessMove.parse(m)) == null) break;
    }

    return Tappable(
      onTap: () => context.push('/game', extra: GameRouteArgs(c, resume: saved)),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [KColors.goldLight, Color(0xFFE2B35C), KColors.goldDeep],
      ),
      shadow: KColors.gold.withValues(alpha: 0.3),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 76,
                height: 76,
                child: IgnorePointer(
                  child: ChessBoard(
                    pieces: {
                      for (final sq in ChessPosition.allSquares)
                        if (pos.pieceAt(sq) != null) sq: pos.pieceAt(sq)!,
                    },
                    theme: board,
                    showCoordinates: false,
                    flipped: vsComputer && c.playerSide == Side.black,
                    canPickUp: (_) => false,
                    onTapSquare: (_) {},
                    onMove: (_, __) {},
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'IN PROGRESS',
                    style: t.labelSmall?.copyWith(color: ink.withValues(alpha: 0.7), letterSpacing: 1.4, fontWeight: FontWeight.w700),
                  ),
                  OneLine('Continue your game', style: t.titleLarge?.copyWith(color: ink, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(
                    '$who\n$tc · move $moveNo',
                    style: t.bodySmall?.copyWith(color: ink.withValues(alpha: 0.75)),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: ink, width: 1.5)),
              child: const Icon(Icons.play_arrow_rounded, color: ink),
            ),
          ],
        ),
      ),
    );
  }
}
