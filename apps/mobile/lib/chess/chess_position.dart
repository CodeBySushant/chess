import 'package:chess/chess.dart' as ch;

/// The only file that touches package:chess directly. Everything else in the app uses these types.

enum Side { white, black }

extension SideX on Side {
  Side get opposite => this == Side.white ? Side.black : Side.white;
}

enum PieceKind { pawn, knight, bishop, rook, queen, king }

class BoardPiece {
  const BoardPiece(this.kind, this.side);
  final PieceKind kind;
  final Side side;

  /// Asset code like `wN`, `bQ`.
  String get code =>
      '${side == Side.white ? 'w' : 'b'}${const ['P', 'N', 'B', 'R', 'Q', 'K'][kind.index]}';
}

/// A move in UCI form, e.g. `e2e4`, `e7e8q`.
class ChessMove {
  const ChessMove(this.from, this.to, [this.promotion]);
  final String from;
  final String to;

  /// One of q r b n.
  final String? promotion;

  String get uci => '$from$to${promotion ?? ''}';

  static ChessMove parse(String uci) =>
      ChessMove(uci.substring(0, 2), uci.substring(2, 4), uci.length > 4 ? uci.substring(4, 5) : null);

  @override
  bool operator ==(Object other) => other is ChessMove && other.uci == uci;

  @override
  int get hashCode => uci.hashCode;

  @override
  String toString() => uci;
}

enum GameOutcome {
  ongoing,
  checkmate,
  stalemate,
  insufficientMaterial,
  threefoldRepetition,
  fiftyMoveRule,
}

class PlayedMove {
  const PlayedMove({required this.move, required this.san, required this.isCapture});
  final ChessMove move;
  final String san;
  final bool isCapture;
}

class ChessPosition {
  ChessPosition([String? fen]) : _c = fen == null ? ch.Chess() : ch.Chess.fromFEN(fen);

  final ch.Chess _c;
  final List<PlayedMove> _played = [];

  static const startFen = ch.Chess.DEFAULT_POSITION;

  static bool isValidFen(String fen) => ch.Chess.validate_fen(fen)['valid'] == true;

  String get fen => _c.fen;
  Side get turn => _c.turn == ch.Color.WHITE ? Side.white : Side.black;
  bool get inCheck => _c.in_check;
  List<PlayedMove> get played => List.unmodifiable(_played);

  BoardPiece? pieceAt(String square) {
    final p = _c.get(square);
    if (p == null) return null;
    return BoardPiece(
      PieceKind.values[const ['p', 'n', 'b', 'r', 'q', 'k'].indexOf(p.type.name)],
      p.color == ch.Color.WHITE ? Side.white : Side.black,
    );
  }

  /// Square of the king of [side] (for the check highlight).
  String? kingSquare(Side side) {
    for (final sq in allSquares) {
      final p = pieceAt(sq);
      if (p != null && p.kind == PieceKind.king && p.side == side) return sq;
    }
    return null;
  }

  /// All legal moves, optionally only those starting on [from].
  List<ChessMove> legalMoves({String? from}) {
    final moves = _c.generate_moves();
    return [
      for (final m in moves)
        if (from == null || m.fromAlgebraic == from)
          ChessMove(m.fromAlgebraic, m.toAlgebraic, m.promotion?.name),
    ];
  }

  /// True if moving [from]→[to] needs a promotion choice.
  bool isPromotion(String from, String to) =>
      legalMoves(from: from).any((m) => m.to == to && m.promotion != null);

  /// Plays [move] if legal. Returns the played move, or null if illegal.
  PlayedMove? play(ChessMove move) {
    for (final m in _c.generate_moves()) {
      if (m.fromAlgebraic == move.from &&
          m.toAlgebraic == move.to &&
          (m.promotion?.name) == move.promotion) {
        final san = _c.move_to_san(m); // must be computed before the move is made
        final capture = (m.flags & (ch.Chess.BITS_CAPTURE | ch.Chess.BITS_EP_CAPTURE)) != 0;
        _c.make_move(m);
        final played = PlayedMove(move: move, san: san, isCapture: capture);
        _played.add(played);
        return played;
      }
    }
    return null;
  }

  /// Takes back the last move. Returns false if there is none.
  bool undo() {
    if (_played.isEmpty) return false;
    _c.undo_move();
    _played.removeLast();
    return true;
  }

  GameOutcome get outcome {
    if (_c.in_checkmate) return GameOutcome.checkmate;
    if (_c.in_stalemate) return GameOutcome.stalemate;
    if (_c.insufficient_material) return GameOutcome.insufficientMaterial;
    if (_c.half_moves >= 100) return GameOutcome.fiftyMoveRule;
    if (_c.in_threefold_repetition) return GameOutcome.threefoldRepetition;
    return GameOutcome.ongoing;
  }

  bool get isGameOver => outcome != GameOutcome.ongoing;

  String pgn({Map<String, String> headers = const {}}) {
    headers.forEach((k, v) => _c.set_header([k, v]));
    return _c.pgn();
  }

  /// Squares [piece] on [square] could reach on an empty board (premove targets).
  /// Legality is checked only when the premove is played.
  static Set<String> reachable(BoardPiece piece, String square) {
    const files = 'abcdefgh';
    final f = files.indexOf(square[0]);
    final r = int.parse(square[1]) - 1;
    final out = <String>{};
    void add(int ff, int rr) {
      if (ff >= 0 && ff < 8 && rr >= 0 && rr < 8 && !(ff == f && rr == r)) out.add('${files[ff]}${rr + 1}');
    }

    void ray(int df, int dr) {
      for (var i = 1; i < 8; i++) {
        add(f + df * i, r + dr * i);
      }
    }

    switch (piece.kind) {
      case PieceKind.pawn:
        final dir = piece.side == Side.white ? 1 : -1;
        add(f, r + dir);
        if ((piece.side == Side.white && r == 1) || (piece.side == Side.black && r == 6)) add(f, r + 2 * dir);
        add(f - 1, r + dir);
        add(f + 1, r + dir);
      case PieceKind.knight:
        for (final (df, dr) in const [(1, 2), (2, 1), (2, -1), (1, -2), (-1, -2), (-2, -1), (-2, 1), (-1, 2)]) {
          add(f + df, r + dr);
        }
      case PieceKind.bishop:
        for (final (df, dr) in const [(1, 1), (1, -1), (-1, 1), (-1, -1)]) {
          ray(df, dr);
        }
      case PieceKind.rook:
        for (final (df, dr) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
          ray(df, dr);
        }
      case PieceKind.queen:
        for (final (df, dr) in const [(1, 1), (1, -1), (-1, 1), (-1, -1), (1, 0), (-1, 0), (0, 1), (0, -1)]) {
          ray(df, dr);
        }
      case PieceKind.king:
        for (var df = -1; df <= 1; df++) {
          for (var dr = -1; dr <= 1; dr++) {
            add(f + df, r + dr);
          }
        }
        final home = piece.side == Side.white ? 0 : 7;
        if (f == 4 && r == home) {
          add(6, home);
          add(2, home);
        }
    }
    return out;
  }

  static final List<String> allSquares = [
    for (var rank = 8; rank >= 1; rank--)
      for (final file in const ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h']) '$file$rank',
  ];
}
