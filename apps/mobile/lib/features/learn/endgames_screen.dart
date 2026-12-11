import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../chess/chess_position.dart';
import '../../chess/engine/engine_level.dart';
import '../../chess/engine/search.dart';
import '../../core/audio/sound_service.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/ui_kit.dart';
import '../board/chess_board.dart';
import '../board/promotion_picker.dart';
import '../settings/settings_controller.dart';
import 'endgame_session.dart';
import 'learn_common.dart';
import 'learn_content.dart';
import 'learn_progress.dart';

/// Endgame Trainer: pick a drill.
class EndgamesScreen extends ConsumerWidget {
  const EndgamesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final solved = ref.watch(learnProgressProvider.select((p) => p.endgamesSolved));
    return Scaffold(
      appBar: AppBar(title: const Text('Endgame Trainer')),
      body: SafeArea(
        top: false,
        child: WithLearnContent(
          builder: (context, c) => Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  Text(
                    'Win these positions against the computer, which defends as well as it can.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 14),
                  for (final e in c.endgames)
                    LearnRow(
                      icon: e.goal == EndgameGoal.mate ? Icons.flag_rounded : Icons.upgrade_rounded,
                      color: kEndgameColor,
                      title: e.title,
                      subtitle: '${e.level} · ${e.goalText}',
                      done: solved.contains(e.id),
                      onTap: () => context.push('/endgames/${e.id}'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class EndgameDrillScreen extends StatelessWidget {
  const EndgameDrillScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) => WithLearnContent(
        builder: (context, c) {
          final e = c.endgame(id);
          if (e == null) {
            return Scaffold(
              appBar: AppBar(),
              body: const LearnMessage(icon: Icons.search_off, text: 'This drill no longer exists.'),
            );
          }
          return _DrillView(drill: e);
        },
      );
}

class _DrillView extends ConsumerStatefulWidget {
  const _DrillView({required this.drill});
  final EndgameDrill drill;

  @override
  ConsumerState<_DrillView> createState() => _DrillViewState();
}

class _DrillViewState extends ConsumerState<_DrillView> {
  late EndgameSession _s = EndgameSession(widget.drill);
  String? _selected;
  Set<String> _targets = const {};
  ChessMove? _last;
  ChessMove? _hintArrow;
  bool _thinking = false;
  bool _hinting = false;
  int _generation = 0; // ignores engine replies from before a restart

  static final _defender = EngineLevel.byId(5).withTimeLimit(1500);

  void _restart() => setState(() {
        _generation++;
        _s = EndgameSession(widget.drill);
        _selected = null;
        _targets = const {};
        _last = null;
        _hintArrow = null;
        _thinking = false;
        _hinting = false;
      });

  void _sound(PlayedMove m) {
    if (!ref.read(settingsProvider).sound) return;
    unawaited(ref.read(soundServiceProvider).play(soundForMove(m, givesCheck: _s.position.inCheck)));
  }

  void _tap(String square) {
    if (!_s.isPlayerTurn) return;
    final p = _s.position.pieceAt(square);
    setState(() {
      if (p != null && p.side == _s.playerSide && _selected != square) {
        _selected = square;
        _targets = _s.position.legalMoves(from: square).map((m) => m.to).toSet();
      } else {
        _selected = null;
        _targets = const {};
      }
    });
  }

  Future<void> _move(String from, String to) async {
    if (!_s.isPlayerTurn) return;
    String? promo;
    if (_s.position.isPromotion(from, to)) {
      promo = await showPromotionPicker(context, _s.playerSide);
      if (promo == null || !mounted) return;
    }
    final move = ChessMove(from, to, promo);
    if (!_s.playPlayer(move)) return;
    if (ref.read(settingsProvider).haptics) unawaited(HapticFeedback.selectionClick());
    setState(() {
      _last = move;
      _selected = null;
      _targets = const {};
      _hintArrow = null;
    });
    _sound(_s.position.played.last);
    _afterMove();
    if (_s.status == DrillStatus.playing) await _engineReply();
  }

  Future<void> _engineReply() async {
    final gen = _generation;
    setState(() => _thinking = true);
    final uci = await findBestMove(_s.position.fen, _defender);
    if (!mounted || gen != _generation) return;
    if (uci != null) {
      _s.playEngine(uci);
      final played = _s.position.played;
      if (played.isNotEmpty) {
        _last = played.last.move;
        _sound(played.last);
      }
    }
    setState(() => _thinking = false);
    _afterMove();
  }

  void _afterMove() {
    if (_s.status == DrillStatus.won) {
      ref.read(learnProgressProvider.notifier).solveEndgame(widget.drill.id);
      if (ref.read(settingsProvider).sound) unawaited(ref.read(soundServiceProvider).play(GameSound.correct));
    } else if (_s.status == DrillStatus.failed) {
      if (ref.read(settingsProvider).sound) unawaited(ref.read(soundServiceProvider).play(GameSound.wrong));
    }
    setState(() {});
  }

  Future<void> _hint() async {
    if (!_s.isPlayerTurn || _hinting) return;
    final gen = _generation;
    setState(() => _hinting = true);
    final uci = await findBestMove(_s.position.fen, EngineLevel.byId(5));
    if (!mounted || gen != _generation) return;
    setState(() {
      _hinting = false;
      _hintArrow = uci == null ? null : ChessMove.parse(uci);
    });
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.drill;
    final settings = ref.watch(settingsProvider);
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final pos = _s.position;

    final (String text, Color color, IconData icon) = switch (_s.status) {
      DrillStatus.won => ('Solved! ${d.goal == EndgameGoal.mate ? 'Checkmate.' : 'Pawn promoted.'}', KColors.emerald, Icons.emoji_events_rounded),
      DrillStatus.failed => (_s.failReason ?? 'Not this time.', KColors.danger, Icons.cancel_rounded),
      DrillStatus.playing => _thinking
          ? ('Defender is thinking…', scheme.onSurfaceVariant, Icons.hourglass_top_rounded)
          : ('Your move · ${_s.movesLeft} left', scheme.onSurface, Icons.touch_app_rounded),
    };

    return Scaffold(
      appBar: AppBar(title: Text(d.title), actions: [SaveButton(id: d.id)]),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(KSpace.lg, 4, KSpace.lg, 0),
                  child: Panel(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(d.goalText, style: t.titleSmall?.copyWith(color: accentGold(context), fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(d.description, style: t.bodyMedium),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(KSpace.lg, KSpace.md, KSpace.lg, KSpace.md),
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
                  pieces: {
                    for (final sq in ChessPosition.allSquares)
                      if (pos.pieceAt(sq) != null) sq: pos.pieceAt(sq)!,
                  },
                  theme: settings.boardTheme,
                  showCoordinates: settings.coordinates,
                  showLegalHints: settings.legalHints,
                  flipped: _s.playerSide == Side.black,
                  selected: _selected,
                  targets: _targets,
                  lastMove: _last,
                  arrow: _hintArrow,
                  checkSquare: pos.inCheck ? pos.kingSquare(pos.turn) : null,
                  canPickUp: (side) => _s.isPlayerTurn && side == _s.playerSide,
                  onTapSquare: _tap,
                  onMove: _move,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(KSpace.lg, KSpace.md, KSpace.lg, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _s.isPlayerTurn && !_thinking && !_hinting ? _hint : null,
                          icon: _hinting
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.tips_and_updates_outlined),
                          label: const Text('Hint'),
                        ),
                      ),
                      const SizedBox(width: KSpace.md),
                      Expanded(
                        child: _s.status == DrillStatus.playing
                            ? OutlinedButton.icon(
                                onPressed: _restart,
                                icon: const Icon(Icons.restart_alt_rounded),
                                label: const Text('Restart'),
                              )
                            : FilledButton.icon(
                                onPressed: _restart,
                                icon: const Icon(Icons.restart_alt_rounded),
                                label: Text(_s.status == DrillStatus.won ? 'Play again' : 'Try again'),
                              ),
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
