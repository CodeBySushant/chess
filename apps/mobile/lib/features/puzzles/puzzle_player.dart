import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../chess/chess_position.dart';
import '../../core/audio/sound_service.dart';
import '../../core/theme/tokens.dart';
import '../board/chess_board.dart';
import '../board/promotion_picker.dart';
import '../settings/settings_controller.dart';
import 'puzzle.dart';
import 'puzzle_session.dart';

enum PuzzleEnd {
  /// Solved without mistakes, hints or solution.
  clean,

  /// Finished, but with help or after a mistake.
  assisted,

  /// Wrong move in a mode that doesn't allow retries (Puzzle Rush).
  failed,
}

enum _Phase { opening, yourTurn, opponent, wrong, done }

/// Board + status line for one puzzle. Recreate it (new key) for each puzzle.
class PuzzlePlayer extends ConsumerStatefulWidget {
  const PuzzlePlayer({
    super.key,
    required this.puzzle,
    required this.onEnd,
    this.retryOnWrong = true,
    this.showAssists = true,
    this.onFirstMistake,
  });

  final Puzzle puzzle;
  final ValueChanged<PuzzleEnd> onEnd;

  /// Rated/daily: a wrong move can be retried. Rush: a wrong move ends the puzzle.
  final bool retryOnWrong;

  /// Show the Hint / Solution buttons.
  final bool showAssists;

  /// Called once, on the first wrong move (used to record a failed rated attempt).
  final VoidCallback? onFirstMistake;

  @override
  ConsumerState<PuzzlePlayer> createState() => _PuzzlePlayerState();
}

class _PuzzlePlayerState extends ConsumerState<PuzzlePlayer> {
  late final PuzzleSession _session = PuzzleSession(widget.puzzle);
  _Phase _phase = _Phase.opening;
  String? _selected;
  Set<String> _targets = const {};
  String? _hintSquare;
  ChessMove? _lastMove;
  bool _mistakeReported = false;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    // Show the position briefly, then play the opponent's setup move.
    _after(const Duration(milliseconds: 600), () {
      _playScripted();
      _setPhase(_Phase.yourTurn);
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _after(Duration d, VoidCallback f) {
    Future<void>.delayed(d, () {
      if (!_disposed && mounted) f();
    });
  }

  void _setPhase(_Phase p) => setState(() => _phase = p);

  void _sound(PlayedMove m) {
    final s = ref.read(settingsProvider);
    if (!s.sound) return;
    unawaited(ref.read(soundServiceProvider).play(soundForMove(m, givesCheck: _session.position.inCheck)));
  }

  void _cue(GameSound s) {
    if (ref.read(settingsProvider).sound) unawaited(ref.read(soundServiceProvider).play(s));
  }

  void _haptic({bool heavy = false}) {
    if (!ref.read(settingsProvider).haptics) return;
    heavy ? HapticFeedback.heavyImpact() : HapticFeedback.selectionClick();
  }

  void _playScripted() {
    final m = _session.playScripted();
    if (m != null) {
      _lastMove = m.move;
      _sound(m);
    }
  }

  bool get _canMove => _phase == _Phase.yourTurn || _phase == _Phase.wrong;

  void _tap(String square) {
    if (!_canMove) return;
    final p = _session.position.pieceAt(square);
    setState(() {
      if (p != null && p.side == _session.playerSide && _selected != square) {
        _selected = square;
        _targets = _session.position.legalMoves(from: square).map((m) => m.to).toSet();
      } else {
        _selected = null;
        _targets = const {};
      }
    });
  }

  Future<void> _move(String from, String to) async {
    if (!_canMove) return;
    String? promo;
    if (_session.position.isPromotion(from, to)) {
      promo = await showPromotionPicker(context, _session.playerSide);
      if (promo == null || !mounted) return;
    }
    final move = ChessMove(from, to, promo);
    final verdict = _session.attempt(move);
    setState(() {
      _selected = null;
      _targets = const {};
      _hintSquare = null;
    });

    switch (verdict) {
      case Verdict.wrong:
        _haptic(heavy: true);
        _cue(GameSound.wrong);
        if (!_mistakeReported) {
          _mistakeReported = true;
          widget.onFirstMistake?.call();
        }
        if (!widget.retryOnWrong) {
          _setPhase(_Phase.done);
          widget.onEnd(PuzzleEnd.failed);
          return;
        }
        _setPhase(_Phase.wrong);
      case Verdict.correct:
        _lastMove = move;
        _haptic();
        _soundForLast();
        _setPhase(_Phase.opponent);
        _after(const Duration(milliseconds: 450), () {
          _playScripted();
          _setPhase(_Phase.yourTurn);
        });
      case Verdict.solved:
        _lastMove = move;
        _haptic();
        _soundForLast();
        _after(const Duration(milliseconds: 180), () => _cue(GameSound.correct));
        _finish();
    }
  }

  void _soundForLast() {
    final played = _session.position.played;
    if (played.isNotEmpty) _sound(played.last);
  }

  void _finish() {
    _setPhase(_Phase.done);
    widget.onEnd(_session.cleanSolve ? PuzzleEnd.clean : PuzzleEnd.assisted);
  }

  void _hint() {
    final m = _session.expectedPlayerMove;
    if (m == null) return;
    _session.useHint();
    setState(() {
      _hintSquare = m.from;
      _selected = m.from;
      _targets = _session.position.legalMoves(from: m.from).map((x) => x.to).toSet();
    });
  }

  void _showSolution() {
    if (_session.isComplete) return;
    _session.revealSolution();
    if (!_mistakeReported) {
      _mistakeReported = true;
      widget.onFirstMistake?.call();
    }
    setState(() {
      _selected = null;
      _targets = const {};
      _hintSquare = null;
      _phase = _Phase.opponent;
    });
    void step() {
      _playScripted();
      setState(() {});
      if (_session.isComplete) {
        _finish();
      } else {
        _after(const Duration(milliseconds: 650), step);
      }
    }

    _after(const Duration(milliseconds: 300), step);
  }

  Map<String, BoardPiece> get _pieces {
    final out = <String, BoardPiece>{};
    for (final sq in ChessPosition.allSquares) {
      final p = _session.position.pieceAt(sq);
      if (p != null) out[sq] = p;
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final pos = _session.position;
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final side = _session.playerSide == Side.white ? 'White' : 'Black';

    final (String text, Color color, IconData icon) = switch (_phase) {
      _Phase.opening => ('Get ready…', scheme.onSurfaceVariant, Icons.hourglass_top),
      _Phase.yourTurn => ('${widget.puzzle.goal} · you play $side', scheme.onSurface, Icons.lightbulb_outline),
      _Phase.opponent => _session.solutionShown
          ? ('Showing the solution…', scheme.onSurfaceVariant, Icons.visibility)
          : ('Correct! Keep going', KColors.emerald, Icons.check_circle),
      _Phase.wrong => ("That's not it. Try again.", KColors.danger, Icons.cancel),
      _Phase.done => _session.solutionShown
          ? ('Solution shown', scheme.onSurfaceVariant, Icons.visibility)
          : (_session.isComplete ? ('Solved!', KColors.emerald, Icons.emoji_events) : ('Wrong move', KColors.danger, Icons.cancel)),
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: KSpace.lg, vertical: KSpace.md),
          child: Semantics(
            liveRegion: true,
            child: Row(
              children: [
                Icon(icon, color: color, size: 22),
                const SizedBox(width: KSpace.sm),
                Expanded(child: Text(text, style: t.titleMedium?.copyWith(color: color))),
                Text('${widget.puzzle.rating}', style: t.bodySmall),
              ],
            ),
          ),
        ),
        ChessBoard(
          pieces: _pieces,
          theme: settings.boardTheme,
          showCoordinates: settings.coordinates,
          showLegalHints: settings.legalHints,
          flipped: _session.playerSide == Side.black,
          selected: _hintSquare ?? _selected,
          targets: _targets,
          lastMove: _lastMove,
          checkSquare: pos.inCheck ? pos.kingSquare(pos.turn) : null,
          canPickUp: (s) => _canMove && s == _session.playerSide,
          onTapSquare: _tap,
          onMove: _move,
        ),
        if (widget.showAssists)
          Padding(
            padding: const EdgeInsets.fromLTRB(KSpace.lg, KSpace.md, KSpace.lg, 0),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _canMove ? _hint : null,
                    icon: const Icon(Icons.tips_and_updates_outlined),
                    label: const Text('Hint'),
                  ),
                ),
                const SizedBox(width: KSpace.md),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _canMove ? _showSolution : null,
                    icon: const Icon(Icons.visibility_outlined),
                    label: const Text('Solution'),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
