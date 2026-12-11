import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../chess/chess_position.dart';
import '../../chess/engine/engine_level.dart';
import '../../chess/engine/search.dart';
import '../../core/theme/tokens.dart';
import '../../core/util/format.dart';
import '../board/chess_board.dart';
import '../game/saved_game.dart';
import '../history/game_record.dart';
import '../settings/settings_controller.dart';
import 'eval_graph.dart';
import 'review_math.dart';

/// One position in the replay.
class _Ply {
  const _Ply({required this.fen, required this.pieces, this.lastMove, this.checkSquare, this.san});
  final String fen;
  final Map<String, BoardPiece> pieces;
  final ChessMove? lastMove;
  final String? checkSquare;

  /// SAN of the move that led here (null for the start position).
  final String? san;
}

List<_Ply> _replay(List<String> moves) {
  final pos = ChessPosition();
  _Ply snap(String? san) {
    final pieces = <String, BoardPiece>{};
    for (final sq in ChessPosition.allSquares) {
      final p = pos.pieceAt(sq);
      if (p != null) pieces[sq] = p;
    }
    final played = pos.played;
    return _Ply(
      fen: pos.fen,
      pieces: pieces,
      lastMove: played.isEmpty ? null : played.last.move,
      checkSquare: pos.inCheck ? pos.kingSquare(pos.turn) : null,
      san: san,
    );
  }

  final out = [snap(null)];
  for (final m in moves) {
    final p = pos.play(ChessMove.parse(m));
    if (p == null) break; // stored data is validated on save; stop defensively
    out.add(snap(p.san));
  }
  return out;
}

/// SAN for [uci] played from [fen], or the UCI itself if it can't be played.
String _sanOf(String fen, String uci) => ChessPosition(fen).play(ChessMove.parse(uci))?.san ?? uci;

Color classColor(MoveClass c, ColorScheme scheme) => switch (c) {
      MoveClass.best => KColors.emerald,
      MoveClass.good => scheme.onSurfaceVariant,
      MoveClass.inaccuracy => const Color(0xFFE6B84C),
      MoveClass.mistake => KColors.warning,
      MoveClass.blunder => KColors.danger,
    };

class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key, required this.gameId});
  final String gameId;

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  GameRecord? _game;
  late List<_Ply> _plies;
  int _index = 0;

  bool _analyzing = false;
  double _progress = 0;
  bool _cancelled = false;

  @override
  void initState() {
    super.initState();
    _game = ref.read(historyProvider.notifier).byId(widget.gameId);
    _plies = _replay(_game?.moves ?? const []);
    _index = _plies.length - 1;
  }

  @override
  void dispose() {
    _cancelled = true;
    super.dispose();
  }

  GameReview? get _review {
    final a = _game?.analysis;
    if (_game == null || a == null) return null;
    if (a.evals.length != _plies.length) return null; // stale/corrupt cache
    return GameReview.build(moves: _game!.moves.take(_plies.length - 1).toList(), evals: a.evals, bestMoves: a.bestMoves);
  }

  void _go(int i) {
    final next = i.clamp(0, _plies.length - 1).toInt();
    if (next == _index) return;
    setState(() => _index = next);
    if (ref.read(settingsProvider).haptics) HapticFeedback.selectionClick();
  }

  Future<void> _analyze() async {
    final game = _game;
    if (game == null || _analyzing) return;
    setState(() {
      _analyzing = true;
      _progress = 0;
    });

    final evals = <int>[];
    final best = <String?>[];
    for (var i = 0; i < _plies.length; i++) {
      if (_cancelled) return;
      final fen = _plies[i].fen;
      final pos = ChessPosition(fen);
      PositionEval? e;
      try {
        e = await analyzePositionAsync(fen);
      } catch (_) {
        e = null;
      }
      if (e == null) {
        // No legal move: checkmate (side to move lost) or stalemate.
        final mated = pos.inCheck;
        evals.add(!mated ? 0 : (pos.turn == Side.white ? -PositionEval.mateScore : PositionEval.mateScore));
        best.add(null);
      } else {
        evals.add(pos.turn == Side.white ? e.score : -e.score);
        best.add(e.bestMove);
      }
      if (!mounted) return;
      setState(() => _progress = (i + 1) / _plies.length);
    }

    final updated = game.withAnalysis(GameAnalysis(evals: evals, bestMoves: best));
    ref.read(historyProvider.notifier).update(updated);
    if (!mounted) return;
    setState(() {
      _game = updated;
      _analyzing = false;
    });
  }

  Future<void> _copyPgn() async {
    final g = _game;
    if (g == null) return;
    final pos = ChessPosition();
    for (final m in g.moves) {
      if (pos.play(ChessMove.parse(m)) == null) break;
    }
    final pgn = pos.pgn(headers: {'Event': 'Casual game', 'Result': g.result.pgnResult});
    await Clipboard.setData(ClipboardData(text: pgn));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PGN copied')));
  }

  @override
  Widget build(BuildContext context) {
    final game = _game;
    if (game == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('This game is no longer in your history.')),
      );
    }
    final settings = ref.watch(settingsProvider);
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final review = _review;
    final ply = _plies[_index];
    final flipped = game.config.mode == GameMode.vsComputer && game.config.playerSide == Side.black;

    // Engine's preferred move in the position on screen.
    final bestHere = review == null || _index >= game.analysis!.bestMoves.length ? null : game.analysis!.bestMoves[_index];
    // Feedback on the move that led here.
    final lastReviewed = review == null || _index == 0 ? null : review.moves[_index - 1];

    final marks = <int, Color>{
      if (review != null)
        for (final m in review.moves)
          if (m.moveClass == MoveClass.mistake || m.moveClass == MoveClass.blunder) m.ply + 1: classColor(m.moveClass, scheme),
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(review == null ? 'Game' : 'Game review'),
        actions: [
          IconButton(tooltip: 'Copy PGN', icon: const Icon(Icons.content_copy_outlined), onPressed: _copyPgn),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    children: [
                      _Header(game: game),
                      ChessBoard(
                        pieces: ply.pieces,
                        theme: settings.boardTheme,
                        showCoordinates: settings.coordinates,
                        flipped: flipped,
                        lastMove: ply.lastMove,
                        checkSquare: ply.checkSquare,
                        arrow: bestHere == null ? null : ChessMove.parse(bestHere),
                        canPickUp: (_) => false,
                        onTapSquare: (_) {},
                        onMove: (from, to) {},
                      ),
                      if (review != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(KSpace.lg, KSpace.md, KSpace.lg, 0),
                          child: _MoveFeedback(
                            moveNo: _index == 0 ? null : (_index + 1) ~/ 2,
                            byWhite: _index.isOdd,
                            san: ply.san,
                            reviewed: lastReviewed,
                            bestSan: lastReviewed?.bestUci == null || lastReviewed!.moveClass == MoveClass.best
                                ? null
                                : _sanOf(_plies[_index - 1].fen, lastReviewed.bestUci!),
                            bestHereSan: bestHere == null ? null : _sanOf(ply.fen, bestHere),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.all(KSpace.lg),
                        child: review != null
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  EvalGraph(
                                    evals: game.analysis!.evals,
                                    currentPly: _index,
                                    marks: marks,
                                    onSelect: _go,
                                  ),
                                  const SizedBox(height: KSpace.md),
                                  _Summary(review: review),
                                ],
                              )
                            : _AnalyzeButton(analyzing: _analyzing, progress: _progress, onPressed: _analyze),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: KSpace.lg),
                        child: _MoveList(
                          plies: _plies,
                          current: _index,
                          review: review,
                          onSelect: _go,
                        ),
                      ),
                      const SizedBox(height: KSpace.lg),
                    ],
                  ),
                ),
                _NavBar(
                  canBack: _index > 0,
                  canForward: _index < _plies.length - 1,
                  onFirst: () => _go(0),
                  onPrev: () => _go(_index - 1),
                  onNext: () => _go(_index + 1),
                  onLast: () => _go(_plies.length - 1),
                  label: _index == 0 ? 'Start' : 'Move ${(_index + 1) ~/ 2}${_index.isOdd ? '' : '…'}',
                  style: t.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.game});
  final GameRecord game;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = game.config;
    final who = c.mode == GameMode.passAndPlay
        ? 'Pass & Play'
        : 'You (${c.playerSide.name}) vs ${EngineLevel.byId(c.level).name}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(KSpace.lg, KSpace.sm, KSpace.lg, KSpace.md),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(who, style: t.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(
                  '${game.result.reasonText} · ${c.timeControl?.label ?? 'No clock'} · ${formatWhen(game.endedAt)}',
                  style: t.bodySmall,
                ),
              ],
            ),
          ),
          Text(game.result.score, style: t.titleLarge),
        ],
      ),
    );
  }
}

class _AnalyzeButton extends StatelessWidget {
  const _AnalyzeButton({required this.analyzing, required this.progress, required this.onPressed});
  final bool analyzing;
  final double progress;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    if (!analyzing) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: onPressed,
            icon: const Icon(Icons.insights),
            label: const Text('Review with engine'),
          ),
          const SizedBox(height: KSpace.xs),
          Text(
            'Runs on your phone. The built-in engine is club strength, so treat it as a guide.',
            style: t.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LinearProgressIndicator(value: progress),
        const SizedBox(height: KSpace.sm),
        Text('Analysing… ${(progress * 100).round()}%', style: t.bodySmall, textAlign: TextAlign.center),
      ],
    );
  }
}

class _MoveFeedback extends StatelessWidget {
  const _MoveFeedback({
    required this.moveNo,
    required this.byWhite,
    required this.san,
    required this.reviewed,
    required this.bestSan,
    required this.bestHereSan,
  });

  final int? moveNo;
  final bool byWhite;
  final String? san;
  final ReviewedMove? reviewed;
  final String? bestSan;
  final String? bestHereSan;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final r = reviewed;

    final String headline;
    Color color = scheme.onSurfaceVariant;
    if (r == null || san == null || moveNo == null) {
      headline = 'Start position';
    } else {
      color = classColor(r.moveClass, scheme);
      final no = byWhite ? '$moveNo.' : '$moveNo…';
      headline = '$no $san${r.moveClass.glyph} · ${r.moveClass.label}';
    }

    return Container(
      padding: const EdgeInsets.all(KSpace.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(KRadius.md),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(headline, style: t.titleSmall?.copyWith(color: color, fontWeight: FontWeight.w700)),
          if (bestSan != null) Text('Engine preferred $bestSan', style: t.bodySmall),
          if (bestHereSan != null) Text('Best now: $bestHereSan (arrow)', style: t.bodySmall),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.review});
  final GameReview review;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    String acc(double? a) => a == null ? '–' : '${a.toStringAsFixed(1)}%';

    Widget row(MoveClass c) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              Container(width: 8, height: 8, decoration: BoxDecoration(color: classColor(c, scheme), shape: BoxShape.circle)),
              const SizedBox(width: KSpace.sm),
              Expanded(child: Text(c.label, style: t.bodyMedium)),
              SizedBox(width: 48, child: Text('${review.count(white: true, c: c)}', textAlign: TextAlign.center)),
              SizedBox(width: 48, child: Text('${review.count(white: false, c: c)}', textAlign: TextAlign.center)),
            ],
          ),
        );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(KSpace.lg),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: Text('Accuracy', style: t.titleSmall)),
                SizedBox(width: 48, child: Text('White', style: t.labelSmall, textAlign: TextAlign.center)),
                SizedBox(width: 48, child: Text('Black', style: t.labelSmall, textAlign: TextAlign.center)),
              ],
            ),
            Row(
              children: [
                const Expanded(child: SizedBox()),
                SizedBox(width: 48, child: Text(acc(review.whiteAccuracy), style: t.titleMedium, textAlign: TextAlign.center)),
                SizedBox(width: 48, child: Text(acc(review.blackAccuracy), style: t.titleMedium, textAlign: TextAlign.center)),
              ],
            ),
            const Divider(height: KSpace.xl),
            for (final c in MoveClass.values) row(c),
          ],
        ),
      ),
    );
  }
}

class _MoveList extends StatelessWidget {
  const _MoveList({required this.plies, required this.current, required this.review, required this.onSelect});
  final List<_Ply> plies;
  final int current;
  final GameReview? review;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: KSpace.xs,
      runSpacing: KSpace.xs,
      children: [
        for (var i = 1; i < plies.length; i++)
          Builder(
            builder: (context) {
              final r = review == null || i - 1 >= review!.moves.length ? null : review!.moves[i - 1];
              final selected = i == current;
              final prefix = i.isOdd ? '${(i + 1) ~/ 2}. ' : '';
              final glyph = r?.moveClass.glyph ?? '';
              final color = r == null ? scheme.onSurface : classColor(r.moveClass, scheme);
              return InkWell(
                borderRadius: BorderRadius.circular(KRadius.sm),
                onTap: () => onSelect(i),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: KSpace.sm, vertical: KSpace.xs),
                  decoration: BoxDecoration(
                    color: selected ? scheme.primaryContainer : null,
                    borderRadius: BorderRadius.circular(KRadius.sm),
                  ),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        if (prefix.isNotEmpty) TextSpan(text: prefix, style: t.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                        TextSpan(
                          text: '${plies[i].san}$glyph',
                          style: t.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: r != null && r.moveClass.index >= MoveClass.inaccuracy.index ? color : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({
    required this.canBack,
    required this.canForward,
    required this.onFirst,
    required this.onPrev,
    required this.onNext,
    required this.onLast,
    required this.label,
    this.style,
  });

  final bool canBack;
  final bool canForward;
  final VoidCallback onFirst;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onLast;
  final String label;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: KSpace.sm, vertical: KSpace.xs),
        child: Row(
          children: [
            IconButton(tooltip: 'First move', onPressed: canBack ? onFirst : null, icon: const Icon(Icons.first_page)),
            IconButton(tooltip: 'Previous move', onPressed: canBack ? onPrev : null, icon: const Icon(Icons.chevron_left)),
            Expanded(child: Text(label, style: style, textAlign: TextAlign.center)),
            IconButton(tooltip: 'Next move', onPressed: canForward ? onNext : null, icon: const Icon(Icons.chevron_right)),
            IconButton(tooltip: 'Last move', onPressed: canForward ? onLast : null, icon: const Icon(Icons.last_page)),
          ],
        ),
      ),
    );
  }
}
