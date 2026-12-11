/// Difficulty presets for the built-in engine.
class EngineLevel {
  const EngineLevel({
    required this.id,
    required this.name,
    required this.approxRating,
    required this.depth,
    required this.noiseCp,
    required this.blunderChance,
    required this.quiescence,
    required this.timeLimitMs,
  });

  final int id;
  final String name;
  final int approxRating;

  /// Full-width search depth in plies.
  final int depth;

  /// Picks randomly among root moves within this many centipawns of the best.
  final int noiseCp;

  /// Probability of playing a random legal move instead.
  final double blunderChance;
  final bool quiescence;
  final int timeLimitMs;

  static const all = <EngineLevel>[
    EngineLevel(id: 1, name: 'Beginner', approxRating: 400, depth: 1, noiseCp: 150, blunderChance: 0.25, quiescence: false, timeLimitMs: 1000),
    EngineLevel(id: 2, name: 'Novice', approxRating: 800, depth: 2, noiseCp: 80, blunderChance: 0.10, quiescence: false, timeLimitMs: 1500),
    EngineLevel(id: 3, name: 'Intermediate', approxRating: 1100, depth: 2, noiseCp: 30, blunderChance: 0.03, quiescence: true, timeLimitMs: 2000),
    EngineLevel(id: 4, name: 'Advanced', approxRating: 1400, depth: 3, noiseCp: 10, blunderChance: 0, quiescence: true, timeLimitMs: 3000),
    EngineLevel(id: 5, name: 'Expert', approxRating: 1700, depth: 4, noiseCp: 0, blunderChance: 0, quiescence: true, timeLimitMs: 4000),
  ];

  /// Same strength with a different thinking budget (used under a chess clock).
  EngineLevel withTimeLimit(int ms) => EngineLevel(
        id: id,
        name: name,
        approxRating: approxRating,
        depth: depth,
        noiseCp: noiseCp,
        blunderChance: blunderChance,
        quiescence: quiescence,
        timeLimitMs: ms,
      );

  static EngineLevel byId(int id) => all.firstWhere((l) => l.id == id, orElse: () => all[2]);
}
