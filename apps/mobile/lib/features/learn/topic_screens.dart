import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/ui_kit.dart';
import '../puzzles/puzzle.dart';
import 'learn_common.dart';
import 'learn_content.dart';
import 'learn_progress.dart';
import 'topic_art.dart';

/// Everything for one topic: lessons, its trainer, and themed puzzles.
class TopicScreen extends ConsumerWidget {
  const TopicScreen({super.key, required this.topic});
  final LearnTopic topic;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final done = ref.watch(learnProgressProvider.select((p) => p.lessonsDone));
    final bank = ref.watch(puzzleBankProvider).valueOrNull;
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(topic.label)),
      body: SafeArea(
        top: false,
        child: WithLearnContent(
          builder: (context, c) {
            final lessons = c.lessonsFor(topic);
            final themes = [
              for (final (key, label) in topic.puzzleThemes)
                if (bank != null && bank.countTheme(key) > 0) (key, label, bank.countTheme(key)),
            ];
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  children: [
                    SizedBox(height: 150, child: TopicArt(topic: topic, large: true)),
                    const SizedBox(height: 12),
                    Text(topic.blurb, style: t.bodyLarge?.copyWith(color: scheme.onSurfaceVariant)),
                    if (lessons.isNotEmpty) ...[
                      const SectionTitle('Lessons'),
                      for (final l in lessons)
                        LearnRow(
                          icon: Icons.school_rounded,
                          color: kLessonColor,
                          title: l.title,
                          subtitle: '${l.summary} · ${l.steps.length} ${l.steps.length == 1 ? 'step' : 'steps'}',
                          done: done.contains(l.id),
                          onTap: () => context.push('/lessons/${l.id}'),
                        ),
                    ],
                    if (topic == LearnTopic.openings || topic == LearnTopic.endgame) ...[
                      const SectionTitle('Trainer'),
                      if (topic == LearnTopic.openings)
                        LearnRow(
                          icon: Icons.menu_book_rounded,
                          color: kOpeningColor,
                          title: 'Opening Trainer',
                          subtitle: '${c.openings.length} lines for White and Black',
                          onTap: () => context.push('/openings'),
                        )
                      else
                        LearnRow(
                          icon: Icons.flag_rounded,
                          color: kEndgameColor,
                          title: 'Endgame Trainer',
                          subtitle: '${c.endgames.length} positions to win against the computer',
                          onTap: () => context.push('/endgames'),
                        ),
                    ],
                    if (themes.isNotEmpty) ...[
                      const SectionTitle('Practice puzzles'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final (key, label, n) in themes)
                            ActionChip(
                              avatar: const Icon(Icons.extension_rounded, size: 18, color: kPuzzleColor),
                              label: Text('$label · $n'),
                              onPressed: () => context.push('/puzzles/theme/$key'),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Interactive Lessons: every lesson, grouped by topic.
class LessonsScreen extends ConsumerWidget {
  const LessonsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final done = ref.watch(learnProgressProvider.select((p) => p.lessonsDone));
    return Scaffold(
      appBar: AppBar(title: const Text('Interactive Lessons')),
      body: SafeArea(
        top: false,
        child: WithLearnContent(
          builder: (context, c) => Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                children: [
                  for (final topic in LearnTopic.values)
                    if (c.lessonsFor(topic).isNotEmpty) ...[
                      SectionTitle(
                        topic.label,
                        action: TextButton(
                          onPressed: () => context.push('/topics/${topic.name}'),
                          child: const Text('Topic'),
                        ),
                      ),
                      for (final l in c.lessonsFor(topic))
                        LearnRow(
                          icon: Icons.school_rounded,
                          color: kLessonColor,
                          title: l.title,
                          subtitle: l.summary,
                          done: done.contains(l.id),
                          onTap: () => context.push('/lessons/${l.id}'),
                        ),
                    ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One searchable/saveable Learn item.
class LearnItem {
  const LearnItem({required this.id, required this.title, required this.subtitle, required this.route, required this.icon, required this.color});
  final String id;
  final String title;
  final String subtitle;
  final String route;
  final IconData icon;
  final Color color;

  static List<LearnItem> all(LearnContent c) => [
        for (final l in c.lessons)
          LearnItem(
            id: l.id,
            title: l.title,
            subtitle: 'Lesson · ${l.topic.label} · ${l.summary}',
            route: '/lessons/${l.id}',
            icon: Icons.school_rounded,
            color: kLessonColor,
          ),
        for (final o in c.openings)
          LearnItem(
            id: o.id,
            title: o.name,
            subtitle: 'Opening · ${o.pgn}',
            route: '/openings/${o.id}',
            icon: Icons.menu_book_rounded,
            color: kOpeningColor,
          ),
        for (final e in c.endgames)
          LearnItem(
            id: e.id,
            title: e.title,
            subtitle: 'Endgame · ${e.level} · ${e.goalText}',
            route: '/endgames/${e.id}',
            icon: Icons.flag_rounded,
            color: kEndgameColor,
          ),
      ];
}

/// Bookmarked lessons, openings and endgames.
class SavedScreen extends ConsumerWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(learnProgressProvider.select((p) => p.saved));
    return Scaffold(
      appBar: AppBar(title: const Text('Saved')),
      body: SafeArea(
        top: false,
        child: WithLearnContent(
          builder: (context, c) {
            final byId = {for (final i in LearnItem.all(c)) i.id: i};
            final items = [
              for (final id in saved)
                if (byId[id] != null) byId[id]!,
            ];
            if (items.isEmpty) {
              return const LearnMessage(
                icon: Icons.bookmark_border_rounded,
                text: 'Nothing saved yet.\nTap the bookmark on a lesson, opening or endgame to keep it here.',
              );
            }
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  children: [
                    for (final i in items)
                      LearnRow(
                        icon: i.icon,
                        color: i.color,
                        title: i.title,
                        subtitle: i.subtitle,
                        onTap: () => context.push(i.route),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Search across lessons, openings and endgames.
class LearnSearchDelegate extends SearchDelegate<String?> {
  LearnSearchDelegate(this.items) : super(searchFieldLabel: 'Search lessons, openings, endgames');
  final List<LearnItem> items;

  @override
  ThemeData appBarTheme(BuildContext context) {
    final base = Theme.of(context);
    return base.copyWith(
      appBarTheme: base.appBarTheme.copyWith(backgroundColor: base.scaffoldBackgroundColor),
      inputDecorationTheme: const InputDecorationTheme(border: InputBorder.none),
    );
  }

  @override
  List<Widget> buildActions(BuildContext context) => [
        if (query.isNotEmpty) IconButton(tooltip: 'Clear', icon: const Icon(Icons.close_rounded), onPressed: () => query = ''),
      ];

  @override
  Widget buildLeading(BuildContext context) =>
      IconButton(tooltip: 'Back', icon: const Icon(Icons.arrow_back_rounded), onPressed: () => close(context, null));

  List<LearnItem> _matches() {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return items;
    return items.where((i) => '${i.title} ${i.subtitle}'.toLowerCase().contains(q)).toList();
  }

  Widget _list(BuildContext context) {
    final m = _matches();
    if (m.isEmpty) return LearnMessage(icon: Icons.search_off_rounded, text: 'Nothing matches "$query".');
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        for (final i in m)
          LearnRow(
            icon: i.icon,
            color: i.color,
            title: i.title,
            subtitle: i.subtitle,
            onTap: () => close(context, i.route),
          ),
      ],
    );
  }

  @override
  Widget buildResults(BuildContext context) => _list(context);

  @override
  Widget buildSuggestions(BuildContext context) => _list(context);
}

/// Opens search and navigates to the picked item.
Future<void> openLearnSearch(BuildContext context, LearnContent content) async {
  final route = await showSearch<String?>(context: context, delegate: LearnSearchDelegate(LearnItem.all(content)));
  if (route != null && context.mounted) unawaited(context.push(route));
}

/// Shown for the AI Coach tile until it exists.
void showAiCoachSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_awesome_rounded, size: 40, color: accentGold(ctx)),
            const SizedBox(height: 12),
            Text('AI Coach is coming soon', style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: 6),
            const Text(
              'Personal guidance based on your games and puzzles. It will arrive together with online accounts.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    ),
  );
}
