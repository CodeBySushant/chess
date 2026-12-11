import 'package:flutter_test/flutter_test.dart';
import 'package:kingside/chess/chess_position.dart';
import 'package:kingside/features/game/game_result.dart';
import 'package:kingside/features/game/saved_game.dart';
import 'package:kingside/features/history/game_record.dart';
import 'package:kingside/features/profile/achievements.dart';
import 'package:kingside/features/puzzles/puzzle_progress.dart';

GameRecord win(String id, {int level = 3, EndReason reason = EndReason.checkmate}) => GameRecord(
      id: id,
      config: GameConfig(mode: GameMode.vsComputer, playerSide: Side.white, level: level),
      moves: const ['e2e4'],
      result: GameResult(reason: reason, winner: Side.white),
      endedAt: DateTime(2026, 1, 1),
    );

int value(String id, AchievementInputs i) => Achievement.all.firstWhere((a) => a.id == id).measure(i);

void main() {
  test('inputs come from games and puzzle progress', () {
    final i = AchievementInputs.from(
      [win('a'), win('b', level: 4, reason: EndReason.resignation)],
      const PuzzleProgress(solved: 12, bestDailyStreak: 3, rushBest: 9),
    );
    expect(i.wins, 2);
    expect(i.checkmateWins, 1);
    expect(i.bestWinLevel, 4);
    expect(value('first_win', i), 2); // counts wins; earned once >= 1
    expect(value('beat_advanced', i), 1);
    expect(value('puzzles_10', i), 12);
    expect(value('rush_15', i), 9);
  });

  test('achievement ids are unique', () {
    final ids = Achievement.all.map((a) => a.id).toSet();
    expect(ids.length, Achievement.all.length);
  });
}
