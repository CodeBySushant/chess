import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../game/game_result.dart';
import '../history/game_record.dart';
import '../history/player_stats.dart';
import '../puzzles/puzzle_progress.dart';

/// Numbers the achievements are measured against. All derived from data on
/// this phone, so nothing extra has to be stored.
class AchievementInputs {
  const AchievementInputs({
    required this.gamesFinished,
    required this.wins,
    required this.checkmateWins,
    required this.bestWinLevel,
    required this.bestWinStreak,
    required this.puzzlesSolved,
    required this.bestDailyStreak,
    required this.rushBest,
  });

  factory AchievementInputs.from(List<GameRecord> history, PuzzleProgress p) {
    final stats = PlayerStats.from(history);
    var mates = 0;
    var bestLevel = 0;
    for (final g in history) {
      if (outcomeFor(g) != Outcome.win) continue;
      if (g.result.reason == EndReason.checkmate) mates++;
      if (g.config.level > bestLevel) bestLevel = g.config.level;
    }
    return AchievementInputs(
      gamesFinished: history.length,
      wins: stats.vsComputer.wins,
      checkmateWins: mates,
      bestWinLevel: bestLevel,
      bestWinStreak: stats.bestWinStreak,
      puzzlesSolved: p.solved,
      bestDailyStreak: p.bestDailyStreak,
      rushBest: p.rushBest,
    );
  }

  final int gamesFinished;
  final int wins;
  final int checkmateWins;

  /// Highest engine level id beaten, 0 if none.
  final int bestWinLevel;
  final int bestWinStreak;
  final int puzzlesSolved;
  final int bestDailyStreak;
  final int rushBest;
}

class Achievement {
  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.target,
    required this.measure,
  });

  final String id;
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final int target;
  final int Function(AchievementInputs) measure;

  static const all = <Achievement>[
    Achievement(
      id: 'first_win',
      title: 'First Victory',
      description: 'Win a game against the computer',
      icon: Icons.emoji_events_rounded,
      color: Color(0xFFC9A66B),
      target: 1,
      measure: _wins,
    ),
    Achievement(
      id: 'puzzles_10',
      title: 'Puzzle Solver',
      description: 'Solve 10 puzzles',
      icon: Icons.extension_rounded,
      color: Color(0xFF8A7CA6),
      target: 10,
      measure: _puzzles,
    ),
    Achievement(
      id: 'streak_3',
      title: 'On Fire',
      description: 'Reach a 3-day daily puzzle streak',
      icon: Icons.local_fire_department_rounded,
      color: Color(0xFFC07A52),
      target: 3,
      measure: _dailyStreak,
    ),
    Achievement(
      id: 'games_10',
      title: 'Regular',
      description: 'Finish 10 games',
      icon: Icons.calendar_month_rounded,
      color: Color(0xFF6F87A3),
      target: 10,
      measure: _games,
    ),
    Achievement(
      id: 'mates_5',
      title: 'Checkmate Artist',
      description: 'Win 5 games by checkmate',
      icon: Icons.bolt_rounded,
      color: Color(0xFF9E5A55),
      target: 5,
      measure: _mates,
    ),
    Achievement(
      id: 'beat_advanced',
      title: 'Giant Slayer',
      description: 'Beat the Advanced bot or a stronger one',
      icon: Icons.workspace_premium_rounded,
      color: Color(0xFF5F9A92),
      target: 1,
      measure: _beatAdvanced,
    ),
    Achievement(
      id: 'win_streak_5',
      title: 'Unstoppable',
      description: 'Win 5 games in a row',
      icon: Icons.trending_up_rounded,
      color: Color(0xFF6E9E7C),
      target: 5,
      measure: _winStreak,
    ),
    Achievement(
      id: 'rush_15',
      title: 'Rush Hour',
      description: 'Score 15 in Puzzle Rush',
      icon: Icons.timer_rounded,
      color: Color(0xFF6694A8),
      target: 15,
      measure: _rush,
    ),
    Achievement(
      id: 'streak_7',
      title: 'Week Warrior',
      description: 'Reach a 7-day daily puzzle streak',
      icon: Icons.whatshot_rounded,
      color: Color(0xFFB0674A),
      target: 7,
      measure: _dailyStreak,
    ),
    Achievement(
      id: 'puzzles_100',
      title: 'Puzzle Master',
      description: 'Solve 100 puzzles',
      icon: Icons.psychology_rounded,
      color: Color(0xFF7C6A9E),
      target: 100,
      measure: _puzzles,
    ),
    Achievement(
      id: 'games_50',
      title: 'Veteran',
      description: 'Finish 50 games',
      icon: Icons.military_tech_rounded,
      color: Color(0xFF6E7684),
      target: 50,
      measure: _games,
    ),
  ];
}

int _wins(AchievementInputs i) => i.wins;
int _puzzles(AchievementInputs i) => i.puzzlesSolved;
int _dailyStreak(AchievementInputs i) => i.bestDailyStreak;
int _games(AchievementInputs i) => i.gamesFinished;
int _mates(AchievementInputs i) => i.checkmateWins;
int _beatAdvanced(AchievementInputs i) => i.bestWinLevel >= 4 ? 1 : 0;
int _winStreak(AchievementInputs i) => i.bestWinStreak;
int _rush(AchievementInputs i) => i.rushBest;

class AchievementStatus {
  const AchievementStatus(this.achievement, this.value);
  final Achievement achievement;
  final int value;

  bool get earned => value >= achievement.target;
  double get progress => (value / achievement.target).clamp(0.0, 1.0);
}

/// Every achievement with its progress, earned ones first (keeping list order otherwise).
final achievementsProvider = Provider<List<AchievementStatus>>((ref) {
  final inputs = AchievementInputs.from(ref.watch(historyProvider), ref.watch(puzzleProgressProvider));
  final list = [for (final a in Achievement.all) AchievementStatus(a, a.measure(inputs))];
  return [...list.where((s) => s.earned), ...list.where((s) => !s.earned)];
});
