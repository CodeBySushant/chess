import 'package:flutter_test/flutter_test.dart';
import 'package:kingside/chess/chess_position.dart';
import 'package:kingside/chess/engine/engine_level.dart';
import 'package:kingside/chess/engine/search.dart';

void main() {
  final advanced = EngineLevel.byId(4);
  final expert = EngineLevel.byId(5);

  test('finds mate in one', () {
    expect(searchBestMove('6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1', advanced, seed: 1), 'a1a8');
  });

  test('wins a hanging queen', () {
    expect(searchBestMove('4k3/8/8/3q4/8/8/8/3RK3 w - - 0 1', advanced, seed: 1), 'd1d5');
  });

  test('promotes when it wins', () {
    final m = searchBestMove('8/P7/8/8/8/8/8/2k4K w - - 0 1', expert, seed: 1);
    expect(m, 'a7a8q');
  });

  test('returns null when there are no legal moves', () {
    expect(searchBestMove('7k/5Q2/6K1/8/8/8/8/8 b - - 0 1', advanced), isNull); // stalemated
  });

  test('every level returns a legal move from the start position', () {
    for (final level in EngineLevel.all) {
      for (var seed = 0; seed < 3; seed++) {
        final uci = searchBestMove(ChessPosition.startFen, level, seed: seed);
        expect(uci, isNotNull);
        expect(ChessPosition().play(ChessMove.parse(uci!)), isNotNull, reason: '${level.name}: $uci');
      }
    }
  });

  test('runs on a background isolate', () async {
    final uci = await findBestMove(ChessPosition.startFen, EngineLevel.byId(2), seed: 7);
    expect(uci, isNotNull);
  });

  test('analyzePosition reports best move and a mate score', () {
    final e = analyzePosition('6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1');
    expect(e, isNotNull);
    expect(e!.bestMove, 'a1a8');
    expect(e.score, PositionEval.mateScore);
  });

  test('analyzePosition returns null when there are no legal moves', () {
    expect(analyzePosition('7k/5Q2/6K1/8/8/8/8/8 b - - 0 1'), isNull);
  });

  test('analyzePosition scores material from the side to move', () {
    // White is a queen up; Black to move should see a large negative score.
    final e = analyzePosition('4k3/8/8/8/8/8/8/3QK3 b - - 0 1');
    expect(e!.score, lessThan(-500));
  });
}
