import 'package:flutter_test/flutter_test.dart';
import 'package:kingside/chess/chess_position.dart';

void playAll(ChessPosition p, String moves) {
  for (final m in moves.split(' ')) {
    expect(p.play(ChessMove.parse(m)), isNotNull, reason: 'move $m should be legal');
  }
}

void main() {
  test('start position: 20 legal moves, white to move', () {
    final p = ChessPosition();
    expect(p.legalMoves(), hasLength(20));
    expect(p.turn, Side.white);
    expect(p.pieceAt('e1')?.code, 'wK');
    expect(p.pieceAt('d8')?.code, 'bQ');
    expect(p.pieceAt('e4'), isNull);
  });

  test('rejects illegal moves without changing state', () {
    final p = ChessPosition();
    final fen = p.fen;
    expect(p.play(const ChessMove('e2', 'e5')), isNull);
    expect(p.play(const ChessMove('e1', 'e2')), isNull);
    expect(p.fen, fen);
  });

  test('castling and SAN', () {
    final p = ChessPosition('r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1');
    expect(p.play(const ChessMove('e1', 'g1'))?.san, 'O-O');
    expect(p.play(const ChessMove('e8', 'c8'))?.san, 'O-O-O');
    expect(p.pieceAt('f1')?.code, 'wR');
    expect(p.pieceAt('d8')?.code, 'bR');
  });

  test('en passant', () {
    final p = ChessPosition();
    playAll(p, 'e2e4 a7a6 e4e5 d7d5');
    final ep = p.play(const ChessMove('e5', 'd6'));
    expect(ep?.isCapture, isTrue);
    expect(p.pieceAt('d5'), isNull);
  });

  test('promotion requires a piece choice', () {
    final p = ChessPosition('8/P7/8/8/8/8/8/2k4K w - - 0 1');
    expect(p.isPromotion('a7', 'a8'), isTrue);
    expect(p.play(const ChessMove('a7', 'a8')), isNull); // no piece chosen
    expect(p.play(const ChessMove('a7', 'a8', 'n'))?.san, 'a8=N');
    expect(p.pieceAt('a8')?.code, 'wN');
  });

  test("checkmate (Scholar's mate) and check square", () {
    final p = ChessPosition();
    playAll(p, 'e2e4 e7e5 f1c4 b8c6 d1h5 g8f6 h5f7');
    expect(p.outcome, GameOutcome.checkmate);
    expect(p.inCheck, isTrue);
    expect(p.kingSquare(Side.black), 'e8');
  });

  test('stalemate and insufficient material', () {
    final s = ChessPosition('7k/5Q2/5K2/8/8/8/8/8 w - - 0 1');
    s.play(const ChessMove('f6', 'g6'));
    expect(s.outcome, GameOutcome.stalemate);
    expect(ChessPosition('8/8/8/8/8/8/2kb4/K7 b - - 0 1').outcome, GameOutcome.insufficientMaterial);
  });

  test('threefold repetition', () {
    final p = ChessPosition();
    playAll(p, 'g1f3 g8f6 f3g1 f6g8 g1f3 g8f6 f3g1 f6g8');
    expect(p.outcome, GameOutcome.threefoldRepetition);
  });

  test('undo restores the previous position', () {
    final p = ChessPosition();
    final start = p.fen;
    playAll(p, 'e2e4 e7e5');
    expect(p.undo(), isTrue);
    expect(p.undo(), isTrue);
    expect(p.fen, start);
    expect(p.played, isEmpty);
    expect(p.undo(), isFalse);
  });

  test('PGN export', () {
    final p = ChessPosition();
    playAll(p, 'f2f3 e7e5 g2g4 d8h4');
    final pgn = p.pgn(headers: {'White': 'A', 'Black': 'B', 'Result': '0-1'});
    expect(pgn, contains('[White "A"]'));
    expect(pgn, contains('Qh4#'));
  });
}
