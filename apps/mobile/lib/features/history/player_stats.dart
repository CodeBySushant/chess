import '../../chess/chess_position.dart';
import '../game/saved_game.dart';
import 'game_record.dart';

enum Outcome { win, loss, draw }

/// The result from the human's point of view. Null for pass & play (two humans).
Outcome? outcomeFor(GameRecord g) {
  if (g.config.mode != GameMode.vsComputer) return null;
  final w = g.result.winner;
  if (w == null) return Outcome.draw;
  return w == g.config.playerSide ? Outcome.win : Outcome.loss;
}

class WinLoss {
  const WinLoss({this.wins = 0, this.losses = 0, this.draws = 0});
  final int wins;
  final int losses;
  final int draws;

  int get games => wins + losses + draws;

  /// Score percentage, draws counting half. Null with no games.
  double? get scorePct => games == 0 ? null : (wins + draws / 2) / games * 100;

  WinLoss plus(Outcome o) => WinLoss(
        wins: wins + (o == Outcome.win ? 1 : 0),
        losses: losses + (o == Outcome.loss ? 1 : 0),
        draws: draws + (o == Outcome.draw ? 1 : 0),
      );
}

/// Offline statistics derived from local history.
class PlayerStats {
  const PlayerStats({
    required this.totalGames,
    required this.passAndPlayGames,
    required this.vsComputer,
    required this.byLevel,
    required this.currentWinStreak,
    required this.bestWinStreak,
    required this.asWhite,
    required this.asBlack,
  });

  final int totalGames;
  final int passAndPlayGames;
  final WinLoss vsComputer;

  /// EngineLevel id -> record.
  final Map<int, WinLoss> byLevel;
  final int currentWinStreak;
  final int bestWinStreak;
  final WinLoss asWhite;
  final WinLoss asBlack;

  /// [games] newest first, as stored.
  factory PlayerStats.from(List<GameRecord> games) {
    var vs = const WinLoss();
    var white = const WinLoss();
    var black = const WinLoss();
    final byLevel = <int, WinLoss>{};
    var pnp = 0;

    for (final g in games) {
      final o = outcomeFor(g);
      if (o == null) {
        pnp++;
        continue;
      }
      vs = vs.plus(o);
      byLevel[g.config.level] = (byLevel[g.config.level] ?? const WinLoss()).plus(o);
      if (g.config.playerSide == Side.white) {
        white = white.plus(o);
      } else {
        black = black.plus(o);
      }
    }

    // Streaks over vs-computer games in chronological order.
    var current = 0;
    var best = 0;
    for (final g in games.reversed) {
      final o = outcomeFor(g);
      if (o == null) continue;
      current = o == Outcome.win ? current + 1 : 0;
      if (current > best) best = current;
    }

    return PlayerStats(
      totalGames: games.length,
      passAndPlayGames: pnp,
      vsComputer: vs,
      byLevel: byLevel,
      currentWinStreak: current,
      bestWinStreak: best,
      asWhite: white,
      asBlack: black,
    );
  }
}
