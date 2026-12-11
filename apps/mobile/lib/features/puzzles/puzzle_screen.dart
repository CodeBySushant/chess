import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import 'puzzle.dart';
import 'puzzle_player.dart';
import 'puzzle_progress.dart';

enum PuzzleMode { daily, rated, themed }

/// Daily puzzle, rated training, or rated training on one theme.
class PuzzleScreen extends ConsumerStatefulWidget {
  const PuzzleScreen({super.key, required this.mode, this.theme, this.title});
  final PuzzleMode mode;

  /// Lichess theme for [PuzzleMode.themed].
  final String? theme;
  final String? title;

  @override
  ConsumerState<PuzzleScreen> createState() => _PuzzleScreenState();
}

class _PuzzleScreenState extends ConsumerState<PuzzleScreen> {
  Puzzle? _puzzle;
  int _round = 0; // bumps the player's key for a new puzzle
  bool _recorded = false;
  int? _delta;
  PuzzleEnd? _end;

  /// Daily already done today: replay for fun, no rating or streak changes.
  bool _practiceOnly = false;

  DateTime get _today => DateTime.now();

  void _pick(PuzzleBank bank) {
    final progress = ref.read(puzzleProgressProvider);
    if (widget.mode == PuzzleMode.daily) {
      _puzzle = bank.daily(_today);
      _practiceOnly = progress.dailyDoneOn(_today);
    } else {
      _puzzle = bank.next(rating: progress.rating, seen: progress.seen, theme: widget.theme);
      _practiceOnly = false;
    }
    _recorded = false;
    _delta = null;
    _end = null;
  }

  void _record(bool success) {
    final p = _puzzle;
    if (p == null || _recorded || _practiceOnly) return;
    _recorded = true;
    final d = ref.read(puzzleProgressProvider.notifier).recordRated(id: p.id, puzzleRating: p.rating, success: success);
    setState(() => _delta = d);
  }

  void _onEnd(PuzzleEnd end) {
    _record(end == PuzzleEnd.clean);
    if (widget.mode == PuzzleMode.daily && !_practiceOnly) {
      ref.read(puzzleProgressProvider.notifier).recordDaily(_today);
    }
    setState(() => _end = end);
  }

  void _next(PuzzleBank bank) {
    setState(() {
      _pick(bank);
      _round++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bank = ref.watch(puzzleBankProvider);
    final progress = ref.watch(puzzleProgressProvider);
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title ?? (widget.mode == PuzzleMode.daily ? 'Daily puzzle' : 'Puzzles')),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: KSpace.lg),
            child: Center(child: Text('Rating ${progress.rating}', style: t.titleSmall)),
          ),
        ],
      ),
      body: bank.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _Message(icon: Icons.error_outline, text: 'Could not load puzzles.\n$e'),
        data: (b) {
          if (b.isEmpty) return const _Message(icon: Icons.extension_off, text: 'No puzzles are bundled yet.');
          if (_puzzle == null) _pick(b);
          final puzzle = _puzzle!;
          return SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: ListView(
                  children: [
                    if (_practiceOnly)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(KSpace.lg, KSpace.sm, KSpace.lg, 0),
                        child: Text(
                          "You've already solved today's puzzle. Replaying won't change your rating or streak.",
                          style: t.bodySmall,
                        ),
                      ),
                    PuzzlePlayer(
                      key: ValueKey('${puzzle.id}-$_round'),
                      puzzle: puzzle,
                      onEnd: _onEnd,
                      onFirstMistake: () => _record(false),
                    ),
                    if (_end != null)
                      Padding(
                        padding: const EdgeInsets.all(KSpace.lg),
                        child: _ResultPanel(
                          end: _end!,
                          delta: _delta,
                          rating: progress.rating,
                          streak: widget.mode == PuzzleMode.daily ? progress.currentDailyStreak(_today) : null,
                          primaryLabel: widget.mode != PuzzleMode.daily ? 'Next puzzle' : 'More puzzles',
                          onPrimary: widget.mode != PuzzleMode.daily
                              ? () => _next(b)
                              : () => context.pushReplacement('/puzzles/rated'),
                          onRetry: () => setState(() {
                            _round++;
                            _end = null;
                          }),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ResultPanel extends StatelessWidget {
  const _ResultPanel({
    required this.end,
    required this.delta,
    required this.rating,
    required this.streak,
    required this.primaryLabel,
    required this.onPrimary,
    required this.onRetry,
  });

  final PuzzleEnd end;
  final int? delta;
  final int rating;
  final int? streak;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final d = delta;
    final deltaText = d == null ? '' : (d >= 0 ? '+$d' : '$d');
    final deltaColor = d == null || d == 0 ? scheme.onSurfaceVariant : (d > 0 ? KColors.emerald : KColors.danger);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(KSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    end == PuzzleEnd.clean ? 'Clean solve' : 'Completed with help',
                    style: t.titleMedium,
                  ),
                ),
                if (d != null) Text(deltaText, style: t.titleMedium?.copyWith(color: deltaColor)),
              ],
            ),
            const SizedBox(height: KSpace.xs),
            Text(
              'Puzzle rating $rating'
              '${streak != null && streak! > 0 ? ' · daily streak $streak' : ''}',
              style: t.bodySmall,
            ),
            const SizedBox(height: KSpace.lg),
            Row(
              children: [
                Expanded(child: OutlinedButton(onPressed: onRetry, child: const Text('Retry'))),
                const SizedBox(width: KSpace.md),
                Expanded(child: FilledButton(onPressed: onPrimary, child: Text(primaryLabel))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(KSpace.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 40, color: Theme.of(context).colorScheme.onSurfaceVariant),
              const SizedBox(height: KSpace.md),
              Text(text, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}
