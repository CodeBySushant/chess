import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import 'puzzle.dart';
import 'puzzle_progress.dart';

/// Today's puzzle with streak status. Used on Home and Learn.
class DailyPuzzleCard extends ConsumerWidget {
  const DailyPuzzleCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bank = ref.watch(puzzleBankProvider);
    final progress = ref.watch(puzzleProgressProvider);
    final now = DateTime.now();
    final done = progress.dailyDoneOn(now);
    final streak = progress.currentDailyStreak(now);
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    final subtitle = bank.maybeWhen(
      data: (b) => b.isEmpty ? 'No puzzles available' : '${b.daily(now).goal} · rated ${b.daily(now).rating}',
      orElse: () => 'Loading…',
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/puzzles/daily'),
        child: Padding(
          padding: const EdgeInsets.all(KSpace.lg),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: done ? KColors.emerald.withValues(alpha: 0.15) : KColors.gold.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(KRadius.md),
                ),
                child: Icon(done ? Icons.check : Icons.extension, color: done ? KColors.emerald : KColors.gold),
              ),
              const SizedBox(width: KSpace.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(done ? 'Daily puzzle solved' : 'Daily puzzle', style: t.titleMedium),
                    const SizedBox(height: KSpace.xxs),
                    Text(subtitle, style: t.bodySmall),
                  ],
                ),
              ),
              if (streak > 0) ...[
                const Icon(Icons.local_fire_department, color: KColors.warning, size: 20),
                Text('$streak', style: t.titleSmall),
              ] else
                Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
