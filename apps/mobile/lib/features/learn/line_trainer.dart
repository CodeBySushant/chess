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
import 'line_session.dart';

enum _Phase { waiting, yourTurn, reply, wrong, done }

/// Board that walks the player through a scripted line. Give it a new key to restart.
class LineTrainer extends ConsumerStatefulWidget {
  const LineTrainer({
    super.key,
    required this.fen,
    required this.moves,
    required this.playerSide,
    required this.onComplete,
    this.prompt = 'Your move',
    this.onProgress,
  });

  final String fen;
  final List<String> moves;
  final Side playerSide;
  final String prompt;

  /// Called once when the whole line has been played; `clean` = no mistakes or help.
  final ValueChanged<bool> onComplete;

  /// Called after every move with the number of moves played so far.
  final ValueChanged<int>? onProgress;

  @override
  ConsumerState<LineTrainer> createState() => _LineTrainerState();
}

class _LineTrainerState extends ConsumerState<LineTrainer> {
  late final LineSession _s = LineSession(fen: widget.fen, moves: widget.moves, playerSide: widget.playerSide);
  _Phase _phase = _Phase.waiting;
  String? _selected;
  Set<String> _targets = const {};
  String? _hint;
  ChessMove? _last;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_disposed && mounted) _advance(const Duration(milliseconds: 500));
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _after(Duration d, VoidCallback f) => Future<void>.delayed(d, () {
        if (!_disposed && mounted) f();
      });

  /// Plays scripted replies until it's the player's turn or the line ends.
  void _advance(Duration delay) {
    if (_s.isComplete) return _finish();
    if (_s.isPlayerTurn) {
      setState(() => _phase = _Phase.yourTurn);
      return;
    }
    setState(() => _phase = _Phase.reply);
    _after(delay, () {
      final m = _s.playScripted();
      if (m != null) {
        _last = m.move;
        _sound(m);
        widget.onProgress?.call(_s.index);
      }
      _advance(const Duration(milliseconds: 450));
    });
  }

  void _finish() {
    setState(() => _phase = _Phase.done);
    _after(const Duration(milliseconds: 150), () {
      if (ref.read(settingsProvider).sound) unawaited(ref.read(soundServiceProvider).play(GameSound.correct));
    });
    widget.onComplete(_s.clean);
  }

  void _sound(PlayedMove m) {
    if (!ref.read(settingsProvider).sound) return;
    unawaited(ref.read(soundServiceProvider).play(soundForMove(m, givesCheck: _s.position.inCheck)));
  }

  bool get _canMove => _phase == _Phase.yourTurn || _phase == _Phase.wrong;

  void _tap(String square) {
    if (!_canMove) return;
    final p = _s.position.pieceAt(square);
    setState(() {
      if (p != null && p.side == widget.playerSide && _selected != square) {
        _selected = square;
        _targets = _s.position.legalMoves(from: square).map((m) => m.to).toSet();
      } else {
        _selected = null;
        _targets = const {};
      }
    });
  }

  Future<void> _move(String from, String to) async {
    if (!_canMove) return;
    String? promo;
    if (_s.position.isPromotion(from, to)) {
      promo = await showPromotionPicker(context, widget.playerSide);
      if (promo == null || !mounted) return;
    }
    final move = ChessMove(from, to, promo);
    final ok = _s.attempt(move);
    setState(() {
      _selected = null;
      _targets = const {};
      _hint = null;
    });
    final s = ref.read(settingsProvider);
    if (!ok) {
      if (s.haptics) unawaited(HapticFeedback.heavyImpact());
      if (s.sound) unawaited(ref.read(soundServiceProvider).play(GameSound.wrong));
      setState(() => _phase = _Phase.wrong);
      return;
    }
    if (s.haptics) unawaited(HapticFeedback.selectionClick());
    _last = move;
    final played = _s.position.played;
    if (played.isNotEmpty) _sound(played.last);
    widget.onProgress?.call(_s.index);
    _advance(const Duration(milliseconds: 450));
  }

  void _showHint() {
    final m = _s.expected;
    if (m == null) return;
    _s.helped = true;
    setState(() {
      _hint = m.from;
      _selected = m.from;
      _targets = _s.position.legalMoves(from: m.from).map((x) => x.to).toSet();
    });
  }

  void _showMove() {
    if (!_s.isPlayerTurn) return;
    _s.helped = true;
    final m = _s.playScripted();
    setState(() {
      _selected = null;
      _targets = const {};
      _hint = null;
      if (m != null) _last = m.move;
    });
    if (m != null) {
      _sound(m);
      widget.onProgress?.call(_s.index);
    }
    _advance(const Duration(milliseconds: 600));
  }

  Map<String, BoardPiece> get _pieces => {
        for (final sq in ChessPosition.allSquares)
          if (_s.position.pieceAt(sq) != null) sq: _s.position.pieceAt(sq)!,
      };

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final pos = _s.position;
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    final (String text, Color color, IconData icon) = switch (_phase) {
      _Phase.waiting || _Phase.reply => ('Watch the reply…', scheme.onSurfaceVariant, Icons.hourglass_top_rounded),
      _Phase.yourTurn => (widget.prompt, scheme.onSurface, Icons.touch_app_rounded),
      _Phase.wrong => ('Not this one. Try again.', KColors.danger, Icons.cancel_rounded),
      _Phase.done => ('Well done!', KColors.emerald, Icons.check_circle_rounded),
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(KSpace.lg, KSpace.sm, KSpace.lg, KSpace.md),
          child: Semantics(
            liveRegion: true,
            child: Row(
              children: [
                Icon(icon, color: color, size: 22),
                const SizedBox(width: KSpace.sm),
                Expanded(child: Text(text, style: t.titleMedium?.copyWith(color: color))),
              ],
            ),
          ),
        ),
        ChessBoard(
          pieces: _pieces,
          theme: settings.boardTheme,
          showCoordinates: settings.coordinates,
          showLegalHints: settings.legalHints,
          flipped: widget.playerSide == Side.black,
          selected: _hint ?? _selected,
          targets: _targets,
          lastMove: _last,
          checkSquare: pos.inCheck ? pos.kingSquare(pos.turn) : null,
          canPickUp: (side) => _canMove && side == widget.playerSide,
          onTapSquare: _tap,
          onMove: _move,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(KSpace.lg, KSpace.md, KSpace.lg, 0),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _canMove ? _showHint : null,
                  icon: const Icon(Icons.tips_and_updates_outlined),
                  label: const Text('Hint'),
                ),
              ),
              const SizedBox(width: KSpace.md),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _canMove ? _showMove : null,
                  icon: const Icon(Icons.visibility_outlined),
                  label: const Text('Show move'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
