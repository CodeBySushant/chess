import '../../chess/chess_position.dart';

enum EndReason { checkmate, stalemate, insufficientMaterial, threefold, fiftyMove, resignation, timeout }

class GameResult {
  const GameResult({required this.reason, this.winner});

  /// Null for draws.
  final Side? winner;
  final EndReason reason;

  bool get isDraw => winner == null;

  String get score => winner == null ? '½–½' : (winner == Side.white ? '1–0' : '0–1');

  /// PGN result token.
  String get pgnResult => winner == null ? '1/2-1/2' : (winner == Side.white ? '1-0' : '0-1');

  String get reasonText => switch (reason) {
        EndReason.checkmate => 'by checkmate',
        EndReason.resignation => 'by resignation',
        EndReason.timeout => winner == null ? 'timeout vs insufficient material' : 'on time',
        EndReason.stalemate => 'by stalemate',
        EndReason.insufficientMaterial => 'insufficient material',
        EndReason.threefold => 'threefold repetition',
        EndReason.fiftyMove => '50-move rule',
      };

  Map<String, Object?> toJson() => {'winner': winner?.name, 'reason': reason.name};

  factory GameResult.fromJson(Map<String, dynamic> j) => GameResult(
        winner: j['winner'] == null ? null : Side.values.byName(j['winner'] as String),
        reason: EndReason.values.byName(j['reason'] as String),
      );
}
