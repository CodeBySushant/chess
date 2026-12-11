import '../../chess/chess_position.dart';

/// A scripted line: the player plays [playerSide]'s moves, the other side's
/// replies are played automatically. Used by lessons and the opening trainer.
class LineSession {
  LineSession({required String fen, required this.moves, required this.playerSide}) : position = ChessPosition(fen);

  /// UCI moves; an entry may list alternatives separated by '|'. The first is
  /// the one played when scripted or shown.
  final List<String> moves;
  final Side playerSide;
  final ChessPosition position;

  int _next = 0;
  bool mistakeMade = false;
  bool helped = false;

  /// Index of the next move in [moves].
  int get index => _next;
  bool get isComplete => _next >= moves.length;
  bool get isPlayerTurn => !isComplete && position.turn == playerSide;
  bool get isScriptedTurn => !isComplete && position.turn != playerSide;

  /// Finished with no wrong moves, hints or revealed moves.
  bool get clean => isComplete && !mistakeMade && !helped;

  List<ChessMove> get _options => moves[_next].split('|').map(ChessMove.parse).toList();

  /// The move the player should play now (the first accepted option).
  ChessMove? get expected => isPlayerTurn ? _options.first : null;

  /// Plays the next move from the script (a reply, or a revealed player move).
  PlayedMove? playScripted() {
    if (isComplete) return null;
    final played = position.play(_options.first);
    if (played != null) _next++;
    return played;
  }

  /// Plays [move] if it is the expected one. Returns false (and plays nothing) otherwise.
  bool attempt(ChessMove move) {
    if (!isPlayerTurn) return false;
    if (!_options.contains(move)) {
      mistakeMade = true;
      return false;
    }
    position.play(move);
    _next++;
    return true;
  }
}
