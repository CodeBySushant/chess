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

    final lessonsDone = content == null ? 0 : content.lessons.where((l) => progress.lessonsDone.contains(l.id)).length;

    return Scaffold(
      body: Stack(
        children: [
          const HeroBackdrop(maxHeight: 300),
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
                          icon: const Icon(Icons.search_rounded),
                          onPressed: content == null ? null : () => openLearnSearch(context, content),
                        ),
                        IconButton(
                          tooltip: 'Saved',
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
                    SectionTitle(
                      'Topics',
                      action: TextButton(
                        onPressed: () => context.push('/lessons'),
                        style: TextButton.styleFrom(foregroundColor: scheme.onSurfaceVariant),
                        child: const Text('All lessons'),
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
                    const SectionTitle('Train'),
                    _Group(
                      rows: [
                        _Row(
                          icon: Icons.extension_rounded,
                          title: 'Puzzles',
                          subtitle: p.attempts == 0 ? 'Train your tactics' : 'Rating ${p.rating} · ${p.solved} solved',
                          onTap: () => context.push('/puzzles/rated'),
                        ),
                        _Row(
                          icon: Icons.bolt_rounded,
                          title: 'Puzzle Rush',
                          subtitle: p.rushBest > 0 ? 'Best score ${p.rushBest}' : '3 minutes, 3 strikes',
                          onTap: () => context.push('/puzzles/rush'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _Group(
                      rows: [
                        _Row(
                          icon: Icons.school_rounded,
                          title: 'Interactive Lessons',
                          subtitle: content == null
                              ? 'Step-by-step with practice'
                              : '$lessonsDone of ${content.lessons.length} completed',
                          onTap: () => context.push('/lessons'),
                        ),
                        _Row(
                          icon: Icons.menu_book_rounded,
                          title: 'Opening Trainer',
                          subtitle: content == null
                              ? 'Master popular openings'
                              : '${progress.openingReps.length} of ${content.openings.length} lines practised',
                          onTap: () => context.push('/openings'),
                        ),
                        _Row(
                          icon: Icons.flag_rounded,
                          title: 'Endgame Trainer',
                          subtitle: content == null
                              ? 'Build winning techniques'
                              : '${progress.endgamesSolved.length} of ${content.endgames.length} positions won',
                          onTap: () => context.push('/endgames'),
                        ),
                        _Row(
                          icon: Icons.auto_awesome_rounded,
                          title: 'AI Coach',
                          subtitle: 'Personal guidance',
                          trailingText: 'Soon',
                          onTap: () => showAiCoachSheet(context),
                        ),
                      ],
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
    const ink = KColors.onGold;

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
          const Icon(Icons.local_fire_department_rounded, color: KColors.fire, size: 18),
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
        colors: KColors.goldGradient,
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


/// Rows grouped in one rounded panel with hairline dividers.
class _Group extends StatelessWidget {
  const _Group({required this.rows});
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(color: scheme.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 68, color: scheme.outline),
            rows[i],
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailingText,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? trailingText;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final accent = accentGold(context);
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accent, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      style: t.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (trailingText != null)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Text(trailingText!, style: t.labelMedium?.copyWith(color: accent, fontWeight: FontWeight.w700)),
                ),
              Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
