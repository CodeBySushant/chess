import '../../chess/chess_position.dart';
import 'learn_content.dart';

enum DrillStatus { playing, won, failed }

/// Rules of an endgame drill against the engine, independent of UI and timing.
class EndgameSession {
  EndgameSession(this.drill) : position = ChessPosition(drill.fen);

  final EndgameDrill drill;
  final ChessPosition position;

  int playerMoves = 0;
  DrillStatus status = DrillStatus.playing;
  String? failReason;

  /// Set after the player promotes: the piece kind and how many the player
  /// should still have after the engine's reply.
  PieceKind? _promotedKind;
  int _promotedCount = 0;

  Side get playerSide => drill.playerSide;
  bool get isPlayerTurn => status == DrillStatus.playing && position.turn == playerSide;
  int get movesLeft => drill.maxMoves - playerMoves;

  /// Plays the player's move. Returns false if it was illegal (nothing changes).
  bool playPlayer(ChessMove move) {
    if (!isPlayerTurn) return false;
    final played = position.play(move);
    if (played == null) return false;
    playerMoves++;
    if (move.promotion != null) {
      _promotedKind = _kindFor(move.promotion!);
      _promotedCount = _count(_promotedKind!, playerSide);
    }
    _judge();
    return true;
  }

  /// Plays the engine's reply (UCI).
  void playEngine(String uci) {
    if (status != DrillStatus.playing || position.turn == playerSide) return;
    position.play(ChessMove.parse(uci));
    final kind = _promotedKind;
    if (kind != null) {
      _promotedKind = null;
      if (_count(kind, playerSide) >= _promotedCount) {
        status = DrillStatus.won;
        return;
      }
      return _fail('Your new ${kind.name} was captured.');
    }
    _judge();
    if (status == DrillStatus.playing && movesLeft <= 0) {
      _fail('Out of moves. Try a faster plan.');
    }
  }

  void _judge() {
    switch (position.outcome) {
      case GameOutcome.ongoing:
        return;
      case GameOutcome.checkmate:
        // Checkmate with the player to move would mean the player was mated.
        if (position.turn == playerSide) return _fail('You were checkmated.');
        status = DrillStatus.won;
      case GameOutcome.stalemate:
        _fail('Stalemate. Always leave the king a square to move to.');
      case GameOutcome.insufficientMaterial:
        _fail('Not enough material left to win.');
      case GameOutcome.threefoldRepetition:
        _fail('Draw by repetition.');
      case GameOutcome.fiftyMoveRule:
        _fail('Draw by the 50-move rule.');
    }
  }

  void _fail(String reason) {
    status = DrillStatus.failed;
    failReason = reason;
  }

  int _count(PieceKind kind, Side side) {
    var n = 0;
    for (final sq in ChessPosition.allSquares) {
      final p = position.pieceAt(sq);
      if (p != null && p.kind == kind && p.side == side) n++;
    }
    return n;
  }

  static PieceKind _kindFor(String letter) => switch (letter) {
        'r' => PieceKind.rook,
        'b' => PieceKind.bishop,
        'n' => PieceKind.knight,
        _ => PieceKind.queen,
      };
}
