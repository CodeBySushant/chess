import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/tokens.dart';
import '../game/time_control.dart' show formatClock;
import 'puzzle.dart';
import 'puzzle_player.dart';
import 'puzzle_progress.dart';

/// Rush rules: 3 minutes, 3 wrong moves ends the run, puzzles get harder as you solve.
class RushRules {
  static const duration = Duration(minutes: 3);
  static const maxStrikes = 3;
  static const startRating = 600;
  static const ratingStep = 60;
}

enum _RushPhase { intro, running, over }

class RushScreen extends ConsumerStatefulWidget {
  const RushScreen({super.key});

  @override
  ConsumerState<RushScreen> createState() => _RushScreenState();
}

class _RushScreenState extends ConsumerState<RushScreen> {
  _RushPhase _phase = _RushPhase.intro;
  final Stopwatch _clock = Stopwatch();
  Timer? _ticker;
  late final AppLifecycleListener _lifecycle;

  int _score = 0;
  int _strikes = 0;
  int _target = RushRules.startRating;
  final Set<String> _used = {};
  Puzzle? _puzzle;
  int _round = 0;
  bool _newBest = false;

  int get _remainingMs => RushRules.duration.inMilliseconds - _clock.elapsedMilliseconds;

  @override
  void initState() {
    super.initState();
    // Pause the clock when the app goes to the background.
    _lifecycle = AppLifecycleListener(
      onHide: () => _clock.stop(),
      onShow: () {
        if (_phase == _RushPhase.running) _clock.start();
      },
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  void _start(PuzzleBank bank) {
    setState(() {
      _phase = _RushPhase.running;
      _score = 0;
      _strikes = 0;
      _target = RushRules.startRating;
      _used.clear();
      _newBest = false;
      _nextPuzzle(bank);
    });
    _clock
      ..reset()
      ..start();
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted) return;
      if (_remainingMs <= 0) {
        _finish();
      } else {
        setState(() {});
      }
    });
  }

  void _nextPuzzle(PuzzleBank bank) {
    // Allow repeats only once every puzzle has been used in this run.
    if (_used.length >= bank.puzzles.length) _used.clear();
    final p = bank.next(rating: _target, seen: _used);
    _used.add(p.id);
    _puzzle = p;
    _round++;
  }

  void _onEnd(PuzzleBank bank, PuzzleEnd end) {
    if (_phase != _RushPhase.running) return;
    if (end == PuzzleEnd.failed) {
      _strikes++;
    } else {
      _score++;
      _target += RushRules.ratingStep;
    }
    if (_strikes >= RushRules.maxStrikes) {
      _finish();
      return;
    }
    // Short pause so the result of the last move is visible.
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      if (!mounted || _phase != _RushPhase.running) return;
      setState(() => _nextPuzzle(bank));
    });
  }

  void _finish() {
    if (_phase == _RushPhase.over) return;
    _ticker?.cancel();
    _clock.stop();
    final best = ref.read(puzzleProgressProvider.notifier).recordRush(_score);
    setState(() {
      _phase = _RushPhase.over;
      _newBest = best;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bank = ref.watch(puzzleBankProvider);
    final best = ref.watch(puzzleProgressProvider.select((p) => p.rushBest));
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Puzzle Rush')),
      body: bank.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Could not load puzzles.\n$e', textAlign: TextAlign.center)),
        data: (b) => SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: switch (_phase) {
                _RushPhase.intro => _Intro(best: best, onStart: b.isEmpty ? null : () => _start(b)),
                _RushPhase.over => _Over(score: _score, best: best, newBest: _newBest, onAgain: () => _start(b)),
                _RushPhase.running => ListView(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(KSpace.lg, KSpace.md, KSpace.lg, 0),
                        child: Row(
                          children: [
                            Icon(Icons.timer_outlined, color: _remainingMs < 20000 ? KColors.danger : scheme.onSurface),
                            const SizedBox(width: KSpace.xs),
                            Text(
                              formatClock(_remainingMs),
                              style: t.titleLarge?.copyWith(
                                fontFeatures: const [FontFeature.tabularFigures()],
                                color: _remainingMs < 20000 ? KColors.danger : null,
                              ),
                            ),
                            const Spacer(),
                            for (var i = 0; i < RushRules.maxStrikes; i++)
                              Padding(
                                padding: const EdgeInsets.only(left: KSpace.xs),
                                child: Icon(
                                  Icons.close,
                                  color: i < _strikes ? KColors.danger : scheme.outline,
                                  semanticLabel: i < _strikes ? 'strike' : 'no strike',
                                ),
                              ),
                            const SizedBox(width: KSpace.lg),
                            Text('$_score', style: t.headlineMedium?.copyWith(color: KColors.emerald)),
                          ],
                        ),
                      ),
                      if (_puzzle != null)
                        PuzzlePlayer(
                          key: ValueKey('rush-$_round'),
                          puzzle: _puzzle!,
                          retryOnWrong: false,
                          showAssists: false,
                          onEnd: (end) => _onEnd(b, end),
                        ),
                    ],
                  ),
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro({required this.best, required this.onStart});
  final int best;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(KSpace.xl),
      children: [
        const Icon(Icons.bolt, size: 56, color: KColors.gold),
        const SizedBox(height: KSpace.md),
        Text('Puzzle Rush', style: t.headlineMedium, textAlign: TextAlign.center),
        const SizedBox(height: KSpace.sm),
        Text(
          'Solve as many puzzles as you can in 3 minutes. They get harder as you go. '
          'Three wrong moves and the run is over.',
          style: t.bodyMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: KSpace.xl),
        Text('Best score: $best', style: t.titleMedium, textAlign: TextAlign.center),
        const SizedBox(height: KSpace.xl),
        FilledButton.icon(onPressed: onStart, icon: const Icon(Icons.play_arrow), label: const Text('Start')),
      ],
    );
  }
}

class _Over extends StatelessWidget {
  const _Over({required this.score, required this.best, required this.newBest, required this.onAgain});
  final int score;
  final int best;
  final bool newBest;
  final VoidCallback onAgain;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(KSpace.xl),
      children: [
        Icon(newBest ? Icons.emoji_events : Icons.flag_outlined, size: 56, color: newBest ? KColors.gold : null),
        const SizedBox(height: KSpace.md),
        Text(newBest ? 'New best!' : 'Run over', style: t.headlineMedium, textAlign: TextAlign.center),
        const SizedBox(height: KSpace.sm),
        Text('$score solved', style: t.displaySmall, textAlign: TextAlign.center),
        const SizedBox(height: KSpace.xs),
        Text('Best: $best', style: t.bodyMedium, textAlign: TextAlign.center),
        const SizedBox(height: KSpace.xl),
        FilledButton.icon(onPressed: onAgain, icon: const Icon(Icons.replay), label: const Text('Play again')),
      ],
    );
  }
}
