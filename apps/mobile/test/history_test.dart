import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kingside/chess/chess_position.dart';
import 'package:kingside/core/storage/prefs.dart';
import 'package:kingside/features/game/game_result.dart';
import 'package:kingside/features/game/saved_game.dart';
import 'package:kingside/features/history/game_record.dart';
import 'package:kingside/features/history/player_stats.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProviderContainer> container() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(overrides: [sharedPrefsProvider.overrideWithValue(prefs)]);
  addTearDown(c.dispose);
  return c;
}

GameRecord rec(String id, {GameMode mode = GameMode.vsComputer, Side side = Side.white, Side? winner, int level = 3, int day = 1}) =>
    GameRecord(
      id: id,
      config: GameConfig(mode: mode, playerSide: side, level: level),
      moves: const ['e2e4'],
      result: GameResult(reason: winner == null ? EndReason.stalemate : EndReason.checkmate, winner: winner),
      endedAt: DateTime(2026, 1, day),
    );

void main() {
  test('history store adds newest first, persists, deletes and restores', () async {
    final c = await container();
    final store = c.read(historyProvider.notifier);
    const cfg = GameConfig(mode: GameMode.passAndPlay);
    const res = GameResult(reason: EndReason.checkmate, winner: Side.white);

    final a = store.add(config: cfg, moves: const ['f2f3'], result: res);
    await Future<void>.delayed(const Duration(milliseconds: 2)); // distinct ids
    final b = store.add(config: cfg, moves: const ['e2e4'], result: res);
    expect(c.read(historyProvider).map((g) => g.id), [b, a]);

    // Reload from prefs.
    final c2 = ProviderContainer(overrides: [sharedPrefsProvider.overrideWithValue(c.read(sharedPrefsProvider))]);
    addTearDown(c2.dispose);
    expect(c2.read(historyProvider).length, 2);
    expect(c2.read(historyProvider).last.moves, ['f2f3']);

    final removed = store.byId(a)!;
    store.delete(a);
    expect(c.read(historyProvider).length, 1);
    store.restore(removed);
    expect(c.read(historyProvider).map((g) => g.id), [b, a]);
  });

  test('analysis is cached on the record', () async {
    final c = await container();
    final store = c.read(historyProvider.notifier);
    final id = store.add(
      config: const GameConfig(mode: GameMode.passAndPlay),
      moves: const ['e2e4'],
      result: const GameResult(reason: EndReason.resignation, winner: Side.white),
    );
    store.update(store.byId(id)!.withAnalysis(const GameAnalysis(evals: [20, 30], bestMoves: ['e2e4', 'e7e5'])));
    expect(store.byId(id)!.analysis!.evals, [20, 30]);
  });

  test('stats: results from the player\'s side, streaks, levels', () {
    // Newest first, as stored.
    final games = [
      rec('5', winner: Side.white, day: 5), // win as white
      rec('4', side: Side.black, winner: Side.black, level: 5, day: 4), // win as black
      rec('3', winner: Side.black, day: 3), // loss
      rec('2', mode: GameMode.passAndPlay, winner: Side.white, day: 2),
      rec('1', day: 1), // draw
    ];
    final s = PlayerStats.from(games);
    expect(s.totalGames, 5);
    expect(s.passAndPlayGames, 1);
    expect(s.vsComputer.wins, 2);
    expect(s.vsComputer.losses, 1);
    expect(s.vsComputer.draws, 1);
    expect(s.currentWinStreak, 2);
    expect(s.bestWinStreak, 2);
    expect(s.byLevel[5]!.wins, 1);
    expect(s.asBlack.wins, 1);
    expect(s.vsComputer.scorePct, closeTo(62.5, 0.01));
  });

  test('outcome is null for pass & play', () {
    expect(outcomeFor(rec('x', mode: GameMode.passAndPlay, winner: Side.white)), isNull);
  });
}
