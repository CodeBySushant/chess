import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../chess/chess_position.dart';
import '../../core/theme/tokens.dart';
import 'learn_common.dart';
import 'learn_content.dart';
import 'learn_progress.dart';
import 'line_trainer.dart';

/// Opening Trainer: pick a line to practise.
class OpeningsScreen extends ConsumerWidget {
  const OpeningsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reps = ref.watch(learnProgressProvider.select((p) => p.openingReps));
    return Scaffold(
      appBar: AppBar(title: const Text('Opening Trainer')),
      body: SafeArea(
        top: false,
        child: WithLearnContent(
          builder: (context, c) {
            Widget group(String title, Side side) {
              final lines = c.openings.where((o) => o.side == side).toList();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionTitle(title),
                  for (final o in lines)
                    LearnRow(
                      icon: Icons.menu_book_rounded,
                      color: kOpeningColor,
                      title: o.name,
                      subtitle: (reps[o.id] ?? 0) > 0
                          ? '${o.family} · practised ${reps[o.id]}×'
                          : '${o.family} · ${o.san.length} moves',
                      done: (reps[o.id] ?? 0) > 0,
                      onTap: () => context.push('/openings/${o.id}'),
                    ),
                ],
              );
            }

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  children: [
                    const SizedBox(height: 8),
                    Text(
                      'Play the main line from memory. The trainer replies with the book move; a wrong move is not played, so you can try again.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                    group('Play as White', Side.white),
                    group('Play as Black', Side.black),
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

/// Practise one opening line.
class OpeningTrainerScreen extends StatelessWidget {
  const OpeningTrainerScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) => WithLearnContent(
        builder: (context, c) {
          final o = c.opening(id);
          if (o == null) {
            return Scaffold(
              appBar: AppBar(),
              body: const LearnMessage(icon: Icons.search_off, text: 'This opening no longer exists.'),
            );
          }
          final same = c.openings.where((x) => x.side == o.side).toList();
          final i = same.indexOf(o);
          return _OpeningView(opening: o, next: same[(i + 1) % same.length]);
        },
      );
}

class _OpeningView extends ConsumerStatefulWidget {
  const _OpeningView({required this.opening, required this.next});
  final OpeningLine opening;
  final OpeningLine next;

  @override
  ConsumerState<_OpeningView> createState() => _OpeningViewState();
}

class _OpeningViewState extends ConsumerState<_OpeningView> {
  int _round = 0;
  int _played = 0;
  bool? _clean; // null while in progress

  void _complete(bool clean) {
    setState(() => _clean = clean);
    if (clean) ref.read(learnProgressProvider.notifier).completeOpening(widget.opening.id);
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.opening;
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final white = o.side == Side.white;

    return Scaffold(
      appBar: AppBar(title: Text(o.name), actions: [SaveButton(id: o.id)]),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(KSpace.lg, 4, KSpace.lg, 8),
                  child: Text(
                    '${white ? 'You play White' : 'You play Black'} · ${o.description}',
                    style: t.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
                LineTrainer(
                  key: ValueKey('${o.id}-$_round'),
                  fen: kStartFen,
                  moves: o.moves,
                  playerSide: o.side,
                  prompt: 'Play the book move',
                  onProgress: (n) => setState(() => _played = n),
                  onComplete: _complete,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(KSpace.lg, 16, KSpace.lg, 0),
                  child: _MoveList(san: o.san, played: _played),
                ),
                if (_clean != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(KSpace.lg, 16, KSpace.lg, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _clean! ? 'Line complete without help!' : 'Line complete. Try it again without hints.',
                          style: t.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: _clean! ? KColors.emerald : null,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => setState(() {
                                  _round++;
                                  _played = 0;
                                  _clean = null;
                                }),
                                child: const Text('Again'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: FilledButton(
                                onPressed: () => context.pushReplacement('/openings/${widget.next.id}'),
                                child: Text('Next: ${widget.next.name}', overflow: TextOverflow.ellipsis),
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
        ),
      ),
    );
  }
}

const kStartFen = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

/// The line in notation; played moves are shown, upcoming ones hidden.
class _MoveList extends StatelessWidget {
  const _MoveList({required this.san, required this.played});
  final List<String> san;
  final int played;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (var i = 0; i < san.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: i < played ? scheme.surfaceContainerHigh : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: scheme.outline),
            ),
            child: Text(
              '${i.isEven ? '${i ~/ 2 + 1}. ' : ''}${i < played ? san[i] : '?'}',
              style: t.labelLarge?.copyWith(
                color: i < played ? scheme.onSurface : scheme.onSurfaceVariant,
                fontWeight: i == played - 1 ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
      ],
    );
  }
}
