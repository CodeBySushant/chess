import 'package:flutter_test/flutter_test.dart';
import 'package:kingside/features/puzzles/puzzle_progress.dart';

void main() {
  test('solved days include the current streak even without dailyDays', () {
    const p = PuzzleProgress(lastDaily: '2026-12-01', dailyStreak: 3);
    expect(p.solvedDailyDays(), {'2026-12-01', '2026-11-30', '2026-11-29'});
  });

  test('solved days merge stored dailyDays', () {
    const p = PuzzleProgress(lastDaily: '2026-12-12', dailyStreak: 1, dailyDays: ['2026-12-09']);
    expect(p.solvedDailyDays(), {'2026-12-12', '2026-12-09'});
  });
}
