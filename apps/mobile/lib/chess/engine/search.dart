import 'dart:isolate';
import 'dart:math';

import 'package:chess/chess.dart' as ch;

import 'engine_level.dart';

/// Built-in offline engine: iterative-deepening negamax with alpha-beta, MVV-LVA ordering,
/// optional quiescence, and piece-square tables from Tomasz Michniewski's
/// "Simplified Evaluation Function" (public domain).
///
/// Runs on a background isolate so the board stays responsive.
Future<String?> findBestMove(String fen, EngineLevel level, {int? seed}) {
  return Isolate.run(() => searchBestMove(fen, level, seed: seed));
}

/// Best move and its score, from the side to move's point of view.
class PositionEval {
  const PositionEval({required this.bestMove, required this.score});
  final String bestMove;

  /// Centipawns for the side to move. Mates are clamped to ±[mateScore].
  final int score;

  static const mateScore = 10000;
}

/// Settings used when reviewing a finished game: deterministic, no noise.
const analysisLevel = EngineLevel(
  id: 0,
  name: 'Analysis',
  approxRating: 1600,
  depth: 3,
  noiseCp: 0,
  blunderChance: 0,
  quiescence: true,
  timeLimitMs: 1500,
);

/// Evaluates one position on a background isolate. Null when there is no legal move.
Future<PositionEval?> analyzePositionAsync(String fen, {EngineLevel level = analysisLevel}) =>
    Isolate.run(() => analyzePosition(fen, level: level));

/// Synchronous evaluation (tests, and inside the isolate).
PositionEval? analyzePosition(String fen, {EngineLevel level = analysisLevel}) {
  final root = ch.Chess.fromFEN(fen);
  final rootMoves = root.generate_moves();
  if (rootMoves.isEmpty) return null;

  final search = _Search(level, Stopwatch()..start());
  List<_Scored>? lastComplete;
  for (var depth = 1; depth <= level.depth; depth++) {
    try {
      lastComplete = search.scoreRoot(ch.Chess.fromFEN(fen), depth);
    } on _Timeout {
      break;
    }
  }
  if (lastComplete == null || lastComplete.isEmpty) {
    return PositionEval(bestMove: _uci(rootMoves.first), score: evaluate(root));
  }
  final best = lastComplete.map((s) => s.score).reduce(max);
  final pick = lastComplete.firstWhere((s) => s.score == best);
  final clamped = best.abs() > _mateThreshold
      ? (best > 0 ? PositionEval.mateScore : -PositionEval.mateScore)
      : best.clamp(-PositionEval.mateScore + 1, PositionEval.mateScore - 1).toInt();
  return PositionEval(bestMove: _uci(pick.move), score: clamped);
}

/// Synchronous search (used by tests and inside the isolate). Returns UCI or null if no moves.
String? searchBestMove(String fen, EngineLevel level, {int? seed}) {
  final rng = Random(seed);
  final root = ch.Chess.fromFEN(fen);
  final rootMoves = root.generate_moves();
  if (rootMoves.isEmpty) return null;
  if (rootMoves.length == 1) return _uci(rootMoves.first);

  if (level.blunderChance > 0 && rng.nextDouble() < level.blunderChance) {
    return _uci(rootMoves[rng.nextInt(rootMoves.length)]);
  }

  final search = _Search(level, Stopwatch()..start());
  List<_Scored>? lastComplete;
  for (var depth = 1; depth <= level.depth; depth++) {
    try {
      lastComplete = search.scoreRoot(ch.Chess.fromFEN(fen), depth);
    } on _Timeout {
      break;
    }
  }
  lastComplete ??= [for (final m in rootMoves) _Scored(m, 0)];

  // lastComplete is in search order (promotions and captures first), so on a tie the
  // first entry is the most forcing move. That stops the engine postponing a winning
  // promotion or capture "because it can do it next move anyway".
  final best = lastComplete.map((s) => s.score).reduce(max);
  // Never randomise away a forced mate.
  final noise = best.abs() > _mateThreshold ? 0 : level.noiseCp;
  if (noise == 0) return _uci(lastComplete.firstWhere((s) => s.score == best).move);
  final candidates = lastComplete.where((s) => s.score >= best - noise).toList();
  return _uci(candidates[rng.nextInt(candidates.length)].move);
}

const _inf = 1 << 30;
const _mate = 100000;
const _mateThreshold = _mate - 1000;

class _Timeout implements Exception {}

class _Scored {
  _Scored(this.move, this.score);
  final ch.Move move;
  final int score;
}

class _Search {
  _Search(this.level, this.clock);
  final EngineLevel level;
  final Stopwatch clock;
  int _nodes = 0;

  List<_Scored> scoreRoot(ch.Chess pos, int depth) {
    final out = <_Scored>[];
    for (final m in _ordered(pos.generate_moves())) {
      pos.make_move(m);
      // Full window per root move so every move gets an exact score (needed for noise).
      final score = -_negamax(pos, depth - 1, -_inf, _inf, 1);
      pos.undo_move();
      out.add(_Scored(m, score));
    }
    return out;
  }

  int _negamax(ch.Chess pos, int depth, int alpha, int beta, int ply) {
    if ((++_nodes & 255) == 0 && clock.elapsedMilliseconds > level.timeLimitMs) throw _Timeout();

    final moves = pos.generate_moves();
    if (moves.isEmpty) return pos.in_check ? -_mate + ply : 0;
    if (pos.half_moves >= 100) return 0;
    if (depth <= 0) {
      return level.quiescence ? _quiesce(pos, alpha, beta, 4) : evaluate(pos);
    }

    var best = -_inf;
    for (final m in _ordered(moves)) {
      pos.make_move(m);
      final score = -_negamax(pos, depth - 1, -beta, -alpha, ply + 1);
      pos.undo_move();
      if (score > best) best = score;
      if (score > alpha) alpha = score;
      if (alpha >= beta) break;
    }
    return best;
  }

  int _quiesce(ch.Chess pos, int alpha, int beta, int qDepth) {
    if ((++_nodes & 255) == 0 && clock.elapsedMilliseconds > level.timeLimitMs) throw _Timeout();

    final standPat = evaluate(pos);
    if (qDepth == 0 || standPat >= beta) return standPat;
    if (standPat > alpha) alpha = standPat;

    // Captures only (capture-promotions included). Quiet promotions are deliberately left
    // out: if they were searched here, every line would end with a "free" promotion and the
    // engine would keep postponing a winning promotion (horizon effect).
    const tactical = ch.Chess.BITS_CAPTURE | ch.Chess.BITS_EP_CAPTURE;
    final noisy = pos.generate_moves().where((m) => (m.flags & tactical) != 0).toList();
    for (final m in _ordered(noisy)) {
      pos.make_move(m);
      final score = -_quiesce(pos, -beta, -alpha, qDepth - 1);
      pos.undo_move();
      if (score >= beta) return score;
      if (score > alpha) alpha = score;
    }
    return alpha;
  }

  /// MVV-LVA: promotions and valuable captures by cheap pieces first.
  List<ch.Move> _ordered(List<ch.Move> moves) {
    int key(ch.Move m) {
      var k = 0;
      if (m.promotion != null) k += 10 * _value[m.promotion!.shift];
      if (m.captured != null) k += 10 * _value[m.captured!.shift] - _value[m.piece.shift];
      return k;
    }

    return moves..sort((a, b) => key(b).compareTo(key(a)));
  }
}

String _uci(ch.Move m) => '${m.fromAlgebraic}${m.toAlgebraic}${m.promotion?.name ?? ''}';

// ---------------------------------------------------------------------------
// Evaluation (centipawns, from the side to move's point of view)
// ---------------------------------------------------------------------------

/// Indexed by PieceType.shift: P N B R Q K.
const _value = [100, 320, 330, 500, 900, 0];

int evaluate(ch.Chess pos) {
  var white = 0;
  var black = 0;
  var nonPawnMaterial = 0;
  final board = pos.board;

  for (var i = 0; i < 128; i++) {
    if ((i & 0x88) != 0) continue;
    final p = board[i];
    if (p == null) continue;
    if (p.type != ch.PieceType.PAWN && p.type != ch.PieceType.KING) {
      nonPawnMaterial += _value[p.type.shift];
    }
  }
  final endgame = nonPawnMaterial <= 1300;

  for (var i = 0; i < 128; i++) {
    if ((i & 0x88) != 0) continue;
    final p = board[i];
    if (p == null) continue;
    final rank = i >> 4; // 0 = rank 8
    final file = i & 7;
    final isWhite = p.color == ch.Color.WHITE;
    final idx = isWhite ? rank * 8 + file : (7 - rank) * 8 + file;
    final shift = p.type.shift;
    final table = shift == 5 ? (endgame ? _kingEnd : _kingMid) : _pst[shift];
    final v = _value[shift] + table[idx];
    if (isWhite) {
      white += v;
    } else {
      black += v;
    }
  }
  final score = white - black;
  return pos.turn == ch.Color.WHITE ? score : -score;
}

// Tables are from White's side, a8 first (rank 8 → rank 1).
const _pawn = [
  0, 0, 0, 0, 0, 0, 0, 0, //
  50, 50, 50, 50, 50, 50, 50, 50,
  10, 10, 20, 30, 30, 20, 10, 10,
  5, 5, 10, 25, 25, 10, 5, 5,
  0, 0, 0, 20, 20, 0, 0, 0,
  5, -5, -10, 0, 0, -10, -5, 5,
  5, 10, 10, -20, -20, 10, 10, 5,
  0, 0, 0, 0, 0, 0, 0, 0,
];
const _knight = [
  -50, -40, -30, -30, -30, -30, -40, -50, //
  -40, -20, 0, 0, 0, 0, -20, -40,
  -30, 0, 10, 15, 15, 10, 0, -30,
  -30, 5, 15, 20, 20, 15, 5, -30,
  -30, 0, 15, 20, 20, 15, 0, -30,
  -30, 5, 10, 15, 15, 10, 5, -30,
  -40, -20, 0, 5, 5, 0, -20, -40,
  -50, -40, -30, -30, -30, -30, -40, -50,
];
const _bishop = [
  -20, -10, -10, -10, -10, -10, -10, -20, //
  -10, 0, 0, 0, 0, 0, 0, -10,
  -10, 0, 5, 10, 10, 5, 0, -10,
  -10, 5, 5, 10, 10, 5, 5, -10,
  -10, 0, 10, 10, 10, 10, 0, -10,
  -10, 10, 10, 10, 10, 10, 10, -10,
  -10, 5, 0, 0, 0, 0, 5, -10,
  -20, -10, -10, -10, -10, -10, -10, -20,
];
const _rook = [
  0, 0, 0, 0, 0, 0, 0, 0, //
  5, 10, 10, 10, 10, 10, 10, 5,
  -5, 0, 0, 0, 0, 0, 0, -5,
  -5, 0, 0, 0, 0, 0, 0, -5,
  -5, 0, 0, 0, 0, 0, 0, -5,
  -5, 0, 0, 0, 0, 0, 0, -5,
  -5, 0, 0, 0, 0, 0, 0, -5,
  0, 0, 0, 5, 5, 0, 0, 0,
];
const _queen = [
  -20, -10, -10, -5, -5, -10, -10, -20, //
  -10, 0, 0, 0, 0, 0, 0, -10,
  -10, 0, 5, 5, 5, 5, 0, -10,
  -5, 0, 5, 5, 5, 5, 0, -5,
  0, 0, 5, 5, 5, 5, 0, -5,
  -10, 5, 5, 5, 5, 5, 0, -10,
  -10, 0, 5, 0, 0, 0, 0, -10,
  -20, -10, -10, -5, -5, -10, -10, -20,
];
const _kingMid = [
  -30, -40, -40, -50, -50, -40, -40, -30, //
  -30, -40, -40, -50, -50, -40, -40, -30,
  -30, -40, -40, -50, -50, -40, -40, -30,
  -30, -40, -40, -50, -50, -40, -40, -30,
  -20, -30, -30, -40, -40, -30, -30, -20,
  -10, -20, -20, -20, -20, -20, -20, -10,
  20, 20, 0, 0, 0, 0, 20, 20,
  20, 30, 10, 0, 0, 10, 30, 20,
];
const _kingEnd = [
  -50, -40, -30, -20, -20, -30, -40, -50, //
  -30, -20, -10, 0, 0, -10, -20, -30,
  -30, -10, 20, 30, 30, 20, -10, -30,
  -30, -10, 30, 40, 40, 30, -10, -30,
  -30, -10, 30, 40, 40, 30, -10, -30,
  -30, -10, 20, 30, 30, 20, -10, -30,
  -30, -30, 0, 0, 0, 0, -30, -30,
  -50, -30, -30, -30, -30, -30, -30, -50,
];
const _pst = [_pawn, _knight, _bishop, _rook, _queen];
