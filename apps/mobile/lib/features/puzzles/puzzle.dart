import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../chess/chess_position.dart';

/// A Lichess-format puzzle. [moves][0] is the opponent's move that sets it up;
/// the player then plays moves 1, 3, 5… and the opponent replies with 2, 4….
class Puzzle {
  const Puzzle({required this.id, required this.fen, required this.moves, required this.rating, required this.themes});

  final String id;
  final String fen;
  final List<String> moves;
  final int rating;
  final List<String> themes;

  /// The side the player solves for (the side not to move in [fen]).
  Side get playerSide => ChessPosition(fen).turn.opposite;

  /// Number of moves the player has to find.
  int get playerMoves => moves.length ~/ 2;

  /// Short instruction shown above the board.
  String get goal {
    for (final t in themes) {
      final m = RegExp(r'^mateIn(\d)$').firstMatch(t);
      if (m != null) return 'Checkmate in ${m.group(1)}';
    }
    if (themes.contains('mate')) return 'Find the checkmate';
    if (themes.contains('equality')) return 'Hold the balance';
    return 'Find the best move';
  }

  factory Puzzle.fromRow(List<dynamic> r) => Puzzle(
        id: r[0] as String,
        fen: r[1] as String,
        moves: (r[2] as String).split(' '),
        rating: r[3] as int,
        themes: (r[4] as String).split(' '),
      );
}

/// All bundled puzzles, sorted by rating.
class PuzzleBank {
  PuzzleBank(List<Puzzle> puzzles) : puzzles = List<Puzzle>.unmodifiable(<Puzzle>[...puzzles]..sort((a, b) => a.rating - b.rating));

  final List<Puzzle> puzzles;

  bool get isEmpty => puzzles.isEmpty;

  factory PuzzleBank.fromJson(String json) {
    final d = jsonDecode(json) as Map<String, dynamic>;
    return PuzzleBank([for (final r in d['puzzles'] as List) Puzzle.fromRow(r as List)]);
  }

  Puzzle? byId(String id) {
    for (final p in puzzles) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// The same puzzle for everyone on a given calendar day, from the mid-rated pool.
  Puzzle daily(DateTime day) {
    final pool = puzzles.where((p) => p.rating >= 1000 && p.rating <= 1900).toList();
    final list = pool.isEmpty ? puzzles : pool;
    final days = DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
    return list[(days * 7919) % list.length];
  }

  /// A puzzle near [rating] that isn't in [seen]; widens the window if needed.
  /// With [theme], only puzzles tagged with that Lichess theme are considered.
  Puzzle next({required int rating, Set<String> seen = const {}, Random? random, String? theme}) {
    final rng = random ?? Random();
    final pool = theme == null ? puzzles : puzzles.where((p) => p.themes.contains(theme)).toList();
    if (pool.isEmpty) return next(rating: rating, seen: seen, random: rng);
    for (final window in const [150, 300, 600, 10000]) {
      final c = pool.where((p) => (p.rating - rating).abs() <= window && !seen.contains(p.id)).toList();
      if (c.isNotEmpty) return c[rng.nextInt(c.length)];
    }
    // Everything seen: fall back to the closest-rated puzzle.
    return pool.reduce((a, b) => (a.rating - rating).abs() <= (b.rating - rating).abs() ? a : b);
  }

  /// Number of puzzles tagged with [theme].
  int countTheme(String theme) => puzzles.where((p) => p.themes.contains(theme)).length;
}

final puzzleBankProvider = FutureProvider<PuzzleBank>((ref) async {
  final raw = await rootBundle.loadString('assets/puzzles/puzzles.json');
  return PuzzleBank.fromJson(raw);
});
