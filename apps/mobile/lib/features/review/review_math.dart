import 'dart:math' as math;

/// How a move is labelled in review.
enum MoveClass { best, good, inaccuracy, mistake, blunder }

extension MoveClassX on MoveClass {
  String get label => switch (this) {
        MoveClass.best => 'Best',
        MoveClass.good => 'Good',
        MoveClass.inaccuracy => 'Inaccuracy',
        MoveClass.mistake => 'Mistake',
        MoveClass.blunder => 'Blunder',
      };

  /// Annotation glyph shown next to the move.
  String get glyph => switch (this) {
        MoveClass.best => '★',
        MoveClass.good => '',
        MoveClass.inaccuracy => '?!',
        MoveClass.mistake => '?',
        MoveClass.blunder => '??',
      };
}

/// Expected score (0–100) for the side with [cp] centipawns, using the logistic
/// curve popularised by Lichess's accuracy model.
double winPercent(int cp) {
  final c = cp.clamp(-1000, 1000);
  return 50 + 50 * (2 / (1 + math.exp(-0.00368208 * c)) - 1);
}

/// Per-move accuracy (0–100) from the drop in win percentage.
double moveAccuracy(double winDrop) {
  final a = 103.1668100711649 * math.exp(-0.04354415386753951 * winDrop) - 3.166924740191411;
  return a.clamp(0, 100).toDouble();
}

/// Thresholds are on win-percentage drop, so losing 150cp in a won position
/// costs less than losing it in a balanced one.
MoveClass classify({required double winDrop, required bool playedBest}) {
  if (playedBest) return MoveClass.best;
  if (winDrop >= 20) return MoveClass.blunder;
  if (winDrop >= 10) return MoveClass.mistake;
  if (winDrop >= 5) return MoveClass.inaccuracy;
  return MoveClass.good;
}

class ReviewedMove {
  const ReviewedMove({
    required this.ply,
    required this.uci,
    required this.bestUci,
    required this.winDrop,
    required this.accuracy,
    required this.moveClass,
  });

  /// 0-based ply index (0 = White's first move).
  final int ply;
  final String uci;
  final String? bestUci;
  final double winDrop;
  final double accuracy;
  final MoveClass moveClass;

  bool get byWhite => ply.isEven;
}

class GameReview {
  const GameReview({required this.moves, required this.whiteAccuracy, required this.blackAccuracy});

  final List<ReviewedMove> moves;

  /// Null when that side made no moves.
  final double? whiteAccuracy;
  final double? blackAccuracy;

  int count({required bool white, required MoveClass c}) =>
      moves.where((m) => m.byWhite == white && m.moveClass == c).length;

  /// [evals] are White-POV centipawns for every position (moves.length + 1).
  /// [bestMoves] holds the engine's choice in each position.
  factory GameReview.build({
    required List<String> moves,
    required List<int> evals,
    required List<String?> bestMoves,
  }) {
    assert(evals.length == moves.length + 1 && bestMoves.length == moves.length + 1);
    final out = <ReviewedMove>[];
    for (var i = 0; i < moves.length; i++) {
      final sign = i.isEven ? 1 : -1; // mover's point of view
      final before = winPercent(sign * evals[i]);
      final after = winPercent(sign * evals[i + 1]);
      final drop = math.max(0.0, before - after);
      final best = bestMoves[i];
      final playedBest = best != null && best == moves[i];
      out.add(
        ReviewedMove(
          ply: i,
          uci: moves[i],
          bestUci: best,
          winDrop: drop,
          accuracy: playedBest ? 100 : moveAccuracy(drop),
          moveClass: classify(winDrop: drop, playedBest: playedBest),
        ),
      );
    }

    double? avg(bool white) {
      final xs = out.where((m) => m.byWhite == white).map((m) => m.accuracy).toList();
      if (xs.isEmpty) return null;
      return xs.reduce((a, b) => a + b) / xs.length;
    }

    return GameReview(moves: out, whiteAccuracy: avg(true), blackAccuracy: avg(false));
  }
}
