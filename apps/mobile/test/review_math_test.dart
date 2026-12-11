import 'package:flutter_test/flutter_test.dart';
import 'package:kingside/features/review/review_math.dart';

void main() {
  test('win percent is 50 at equality and symmetric', () {
    expect(winPercent(0), closeTo(50, 1e-9));
    expect(winPercent(300) + winPercent(-300), closeTo(100, 1e-9));
    expect(winPercent(300), closeTo(75.1, 0.1));
    expect(winPercent(100000), winPercent(1000)); // clamped
  });

  test('accuracy falls as win percentage is lost', () {
    expect(moveAccuracy(0), closeTo(100, 0.01));
    expect(moveAccuracy(10), closeTo(63.6, 0.1));
    expect(moveAccuracy(100), 0);
  });

  test('classification thresholds', () {
    expect(classify(winDrop: 50, playedBest: true), MoveClass.best);
    expect(classify(winDrop: 2, playedBest: false), MoveClass.good);
    expect(classify(winDrop: 6, playedBest: false), MoveClass.inaccuracy);
    expect(classify(winDrop: 12, playedBest: false), MoveClass.mistake);
    expect(classify(winDrop: 25, playedBest: false), MoveClass.blunder);
  });

  test('builds a review from evaluations, from each mover\'s point of view', () {
    final r = GameReview.build(
      moves: ['e2e4', 'd8h4', 'g1f3'],
      // White-POV: equal, equal, then Black hangs the queen (+900), White keeps it.
      evals: [20, 20, 900, 880],
      bestMoves: ['e2e4', 'e7e5', 'g1f3', null],
    );
    expect(r.moves[0].moveClass, MoveClass.best);
    expect(r.moves[1].moveClass, MoveClass.blunder); // Black: 50% -> ~4%
    expect(r.moves[1].byWhite, isFalse);
    expect(r.moves[2].moveClass, MoveClass.best);
    expect(r.count(white: false, c: MoveClass.blunder), 1);
    expect(r.whiteAccuracy, closeTo(100, 0.01));
    expect(r.blackAccuracy, lessThan(20));
  });

  test('a side with no moves has no accuracy', () {
    final r = GameReview.build(moves: ['e2e4'], evals: [20, 30], bestMoves: ['d2d4', null]);
    expect(r.blackAccuracy, isNull);
    expect(r.whiteAccuracy, isNotNull);
  });
}
