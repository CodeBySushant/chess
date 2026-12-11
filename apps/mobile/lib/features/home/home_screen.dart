import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import '../../core/util/format.dart';
import '../game/game_controller.dart';
import '../game/saved_game.dart' show savedGameProvider;
import '../history/game_record.dart';
import '../history/game_record_tile.dart';
import '../history/player_stats.dart';
import '../play/continue_card.dart';
import '../play/game_setup.dart';
import '../puzzles/daily_puzzle_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final saved = ref.watch(savedGameProvider);
    final history = ref.watch(historyProvider);
    final stats = PlayerStats.from(history);
    final recent = history.take(3).toList();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: KSpace.lg),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: KSpace.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(greeting(), style: t.headlineMedium),
                      const SizedBox(height: KSpace.xs),
                      Text(
                        stats.vsComputer.games == 0
                            ? 'Ready for your first game?'
                            : 'vs Computer: ${stats.vsComputer.wins}W ${stats.vsComputer.losses}L ${stats.vsComputer.draws}D'
                                '${stats.currentWinStreak > 1 ? ' · ${stats.currentWinStreak} win streak' : ''}',
                        style: t.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: KSpace.xl),
                if (saved != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(KSpace.lg, 0, KSpace.lg, KSpace.lg),
                    child: ContinueCard(saved: saved),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: KSpace.lg),
                  child: Row(
                    children: [
                      Expanded(
                        child: _QuickAction(
                          icon: Icons.memory,
                          label: 'Play Computer',
                          onTap: () => showGameSetup(context, GameMode.vsComputer, replacesSaved: saved != null),
                        ),
                      ),
                      const SizedBox(width: KSpace.md),
                      Expanded(
                        child: _QuickAction(
                          icon: Icons.people_outline,
                          label: 'Pass & Play',
                          onTap: () => showGameSetup(context, GameMode.passAndPlay, replacesSaved: saved != null),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: KSpace.md),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: KSpace.lg),
                  child: DailyPuzzleCard(),
                ),
                const SizedBox(height: KSpace.xl),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: KSpace.xl),
                  child: Row(
                    children: [
                      Expanded(child: Text('Recent games', style: t.titleMedium)),
                      if (history.isNotEmpty)
                        TextButton(onPressed: () => context.push('/history'), child: const Text('See all')),
                    ],
                  ),
                ),
                if (recent.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: KSpace.xl, vertical: KSpace.md),
                    child: Text('Finished games will show up here.', style: t.bodySmall),
                  )
                else
                  for (final g in recent) GameRecordTile(game: g),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: KSpace.xl, horizontal: KSpace.md),
          child: Column(
            children: [
              Icon(icon, size: 32, color: scheme.primary),
              const SizedBox(height: KSpace.sm),
              Text(label, style: Theme.of(context).textTheme.titleSmall, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
