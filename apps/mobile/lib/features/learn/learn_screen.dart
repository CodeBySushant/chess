import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import '../../core/widgets/ui_kit.dart';
import '../puzzles/puzzle.dart';
import '../puzzles/puzzle_progress.dart';
import 'learn_common.dart';
import 'learn_content.dart';
import 'learn_progress.dart';
import 'topic_art.dart';
import 'topic_screens.dart';

class LearnScreen extends ConsumerWidget {
  const LearnScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(puzzleProgressProvider);
    final content = ref.watch(learnContentProvider).valueOrNull;
    final progress = ref.watch(learnProgressProvider);
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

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
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                  children: [
                    Row(
                      children: [
                        const Spacer(),
                        IconButton(
                          tooltip: 'Search',
                          iconSize: 26,
                          icon: const Icon(Icons.search_rounded),
                          onPressed: content == null ? null : () => openLearnSearch(context, content),
                        ),
                        IconButton(
                          tooltip: 'Saved',
                          iconSize: 26,
                          icon: const Icon(Icons.bookmark_border_rounded),
                          onPressed: () => context.push('/saved'),
                        ),
                      ],
                    ),
                    Text('Learn', style: t.displaySmall?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                      'Improve your chess, one move at a time.',
                      style: t.titleMedium?.copyWith(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w400),
                    ),
                    const SizedBox(height: 40),
                    const _DailyBanner(),
                    const SizedBox(height: 14),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _ToolTile(
                              icon: Icons.bar_chart_rounded,
                              color: KColors.emerald,
                              title: 'Puzzles',
                              subtitle: p.attempts == 0 ? 'Train your tactics' : 'Rating ${p.rating}',
                              onTap: () => context.push('/puzzles/rated'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _ToolTile(
                              icon: Icons.bolt_rounded,
                              color: kPuzzleColor,
                              title: 'Puzzle Rush',
                              subtitle: p.rushBest > 0 ? 'Best score ${p.rushBest}' : '3 minutes, 3 strikes',
                              onTap: () => context.push('/puzzles/rush'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SectionTitle(
                      'Learn by Topic',
                      action: TextButton(
                        onPressed: () => context.push('/lessons'),
                        style: TextButton.styleFrom(foregroundColor: scheme.onSurfaceVariant),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [Text('View All'), SizedBox(width: 4), Icon(Icons.arrow_forward, size: 18)],
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 132,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: LearnTopic.values.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (context, i) => _TopicCard(topic: LearnTopic.values[i]),
                      ),
                    ),
                    const SectionTitle('Learning Tools'),
                    _ToolsGrid(content: content, progress: progress),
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

class _DailyBanner extends ConsumerWidget {
  const _DailyBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bank = ref.watch(puzzleBankProvider).valueOrNull;
    final progress = ref.watch(puzzleProgressProvider);
    final now = DateTime.now();
    final done = progress.dailyDoneOn(now);
    final streak = progress.currentDailyStreak(now);
    final daily = bank == null || bank.isEmpty ? null : bank.daily(now);
    final t = Theme.of(context).textTheme;
    const ink = Color(0xFF1B1206);

    final streakPill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: ink.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(KRadius.pill),
        border: Border.all(color: ink.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.local_fire_department_rounded, color: Color(0xFFD9480F), size: 18),
          const SizedBox(width: 4),
          Text('$streak-day streak', style: t.labelLarge?.copyWith(color: ink, fontWeight: FontWeight.w700)),
        ],
      ),
    );

    return Tappable(
      onTap: () => context.push('/puzzles/daily'),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [KColors.goldLight, Color(0xFFE2B35C), KColors.goldDeep],
      ),
      shadow: KColors.gold.withValues(alpha: 0.3),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: const Color(0xFF2A2114),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(done ? Icons.check_rounded : Icons.extension_rounded, color: KColors.goldLight, size: 30),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'DAILY PUZZLE',
                    style: t.labelSmall?.copyWith(color: ink.withValues(alpha: 0.7), letterSpacing: 1.4, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  OneLine(
                    done ? 'Solved today' : "Solve Today's Puzzle",
                    style: t.titleLarge?.copyWith(color: ink, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  OneLine(
                    daily == null ? 'Loading…' : '${daily.goal} · Rated ${daily.rating}',
                    style: t.bodyMedium?.copyWith(color: ink.withValues(alpha: 0.75)),
                  ),
                  if (streak > 0) ...[const SizedBox(height: 8), streakPill],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: ink, width: 1.5)),
              child: const Icon(Icons.chevron_right_rounded, color: ink),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolTile extends StatelessWidget {
  const _ToolTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Tappable(
      onTap: onTap,
      color: scheme.surfaceContainer,
      border: scheme.outline,
      radius: 16,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconBox(icon: icon, color: color),
                const Spacer(),
                if (badge != null)
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(KRadius.pill),
                        border: Border.all(color: accentGold(context)),
                      ),
                      child: OneLine(
                        badge!,
                        style: t.labelSmall?.copyWith(color: accentGold(context), fontWeight: FontWeight.w700),
                      ),
                    ),
                  )
                else
                  Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
              ],
            ),
            const SizedBox(height: 10),
            OneLine(title, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: t.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _TopicCard extends StatelessWidget {
  const _TopicCard({required this.topic});
  final LearnTopic topic;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 132,
      child: Tappable(
        onTap: () => context.push('/topics/${topic.name}'),
        color: scheme.surfaceContainer,
        border: scheme.outline,
        radius: 16,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Column(
            children: [
              Expanded(child: TopicArt(topic: topic)),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
                child: Row(
                  children: [
                    Icon(topic.icon, size: 18, color: accentGold(context)),
                    const SizedBox(width: 6),
                    Expanded(child: OneLine(topic.label, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700))),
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

class _ToolsGrid extends StatelessWidget {
  const _ToolsGrid({required this.content, required this.progress});
  final LearnContent? content;
  final LearnProgress progress;

  @override
  Widget build(BuildContext context) {
    final c = content;
    final lessonsDone = c == null ? 0 : c.lessons.where((l) => progress.lessonsDone.contains(l.id)).length;
    final openingsDone = progress.openingReps.length;
    final endgamesDone = progress.endgamesSolved.length;
    final tiles = [
      _ToolTile(
        icon: Icons.school_rounded,
        color: kLessonColor,
        title: 'Interactive Lessons',
        subtitle: c == null ? 'Step-by-step with practice' : '$lessonsDone of ${c.lessons.length} completed',
        onTap: () => context.push('/lessons'),
      ),
      _ToolTile(
        icon: Icons.menu_book_rounded,
        color: kOpeningColor,
        title: 'Opening Trainer',
        subtitle: c == null ? 'Master popular openings' : '$openingsDone of ${c.openings.length} lines practised',
        onTap: () => context.push('/openings'),
      ),
      _ToolTile(
        icon: Icons.flag_rounded,
        color: kEndgameColor,
        title: 'Endgame Trainer',
        subtitle: c == null ? 'Build winning techniques' : '$endgamesDone of ${c.endgames.length} positions won',
        onTap: () => context.push('/endgames'),
      ),
      _ToolTile(
        icon: Icons.auto_awesome_rounded,
        color: KColors.gold,
        title: 'AI Coach',
        subtitle: 'Get personalized guidance',
        badge: 'Coming soon',
        onTap: () => showAiCoachSheet(context),
      ),
    ];
    return Column(
      children: [
        for (var r = 0; r < 2; r++) ...[
          if (r > 0) const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: tiles[r * 2]),
                const SizedBox(width: 12),
                Expanded(child: tiles[r * 2 + 1]),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
