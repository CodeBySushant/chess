import '../../chess/chess_position.dart';
import 'puzzle.dart';

enum Verdict {
  /// Right move; the opponent replies next.
  correct,

  /// Right move and the puzzle is finished.
  solved,

  /// Not the solution. The move is not played; the player may try again.
  wrong,
}

/// Rules of one puzzle attempt, independent of UI and timing.
class PuzzleSession {
  PuzzleSession(this.puzzle) : _pos = ChessPosition(puzzle.fen);

  final Puzzle puzzle;
  final ChessPosition _pos;

  /// Index into [Puzzle.moves] of the next move to be played.
  int _next = 0;

  bool mistakeMade = false;
  bool hintUsed = false;
  bool solutionShown = false;

  ChessPosition get position => _pos;
  Side get playerSide => puzzle.playerSide;
  bool get isComplete => _next >= puzzle.moves.length;

  /// Player's turn: odd indices are the player's moves.
  bool get isPlayerTurn => !isComplete && _next.isOdd;

  /// Solved with no mistakes, hints or revealed solution (counts as a win for rating).
  bool get cleanSolve => isComplete && !mistakeMade && !hintUsed && !solutionShown;

  ChessMove? get _expected => isComplete ? null : ChessMove.parse(puzzle.moves[_next]);

  /// The move the player should find (for hints).
  ChessMove? get expectedPlayerMove => isPlayerTurn ? _expected : null;

  /// Plays the next scripted move: the opponent's reply, or the solution when revealed.
  PlayedMove? playScripted() {
    final m = _expected;
    if (m == null) return null;
    final played = _pos.play(m);
    if (played != null) _next++;
    return played;
  }

  Verdict attempt(ChessMove move) {
    final expected = _expected;
    if (!isPlayerTurn || expected == null) return Verdict.wrong;

    var accept = move == expected;
    // Any checkmate is accepted when the final move is a mate (Lichess rule).
    if (!accept && _next == puzzle.moves.length - 1) {
      final probe = ChessPosition(_pos.fen);
      accept = probe.play(move) != null && probe.outcome == GameOutcome.checkmate;
    }
    if (!accept) {
      mistakeMade = true;
      return Verdict.wrong;
    }

    _pos.play(move);
    _next++;
    if (isComplete) {
      return Verdict.solved;
    }
    return Verdict.correct;
  }

  void useHint() => hintUsed = true;

  void revealSolution() => solutionShown = true;
}
