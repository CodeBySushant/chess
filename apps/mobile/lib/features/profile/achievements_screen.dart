import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/tokens.dart';
import '../../core/widgets/ui_kit.dart';
import 'achievements.dart';
import 'trophy_badge.dart';

class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(achievementsProvider);
    final earned = list.where((s) => s.earned).length;
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Achievements')),
      body: SafeArea(
        top: false,
        child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              Text(
                '$earned of ${list.length} unlocked',
                style: t.titleMedium?.copyWith(color: accentGold(context), fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'Earned from your games and puzzles on this phone.',
                style: t.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: KSpace.lg),
              for (final s in list) ...[
                Panel(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      TrophyBadge(status: s, size: 48),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.achievement.title, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                            Text(
                              s.achievement.description,
                              style: t.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: s.progress,
                                      minHeight: 6,
                                      backgroundColor: scheme.outline.withValues(alpha: 0.5),
                                      color: s.earned ? const Color(0xFF34C759) : accentGold(context),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  s.earned
                                      ? 'Done'
                                      : '${s.value.clamp(0, s.achievement.target)}/${s.achievement.target}',
                                  style: t.labelMedium?.copyWith(
                                    color: s.earned ? const Color(0xFF2EB350) : scheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ),
      ),
    );
  }
}
