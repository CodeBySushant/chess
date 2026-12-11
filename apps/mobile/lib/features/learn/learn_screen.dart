import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import '../play/mode_tile.dart';
import '../puzzles/daily_puzzle_card.dart';
import '../puzzles/puzzle_progress.dart';

class LearnScreen extends ConsumerWidget {
  const LearnScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(puzzleProgressProvider);
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Learn')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(KSpace.lg),
            children: [
              const DailyPuzzleCard(),
              const SizedBox(height: KSpace.md),
              ModeTile(
                icon: Icons.extension_outlined,
                title: 'Puzzles',
                subtitle: 'Rating ${p.rating} · ${p.solved} solved of ${p.attempts}',
                onTap: () => context.push('/puzzles/rated'),
              ),
              const SizedBox(height: KSpace.md),
              ModeTile(
                icon: Icons.bolt,
                title: 'Puzzle Rush',
                subtitle: p.rushBest > 0 ? 'Best score ${p.rushBest}' : '3 minutes, 3 strikes',
                onTap: () => context.push('/puzzles/rush'),
              ),
              const SizedBox(height: KSpace.xl),
              Text('Coming later', style: t.titleSmall),
              const SizedBox(height: KSpace.sm),
              for (final item in const ['Interactive lessons', 'Opening trainer', 'Endgame trainer', 'AI coach'])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: KSpace.xs),
                  child: Row(
                    children: [
                      Icon(Icons.radio_button_unchecked, size: 16, color: scheme.onSurfaceVariant),
                      const SizedBox(width: KSpace.sm),
                      Text(item, style: t.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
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
