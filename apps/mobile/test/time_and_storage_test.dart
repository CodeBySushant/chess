import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kingside/chess/chess_position.dart';
import 'package:kingside/core/storage/prefs.dart';
import 'package:kingside/features/game/saved_game.dart';
import 'package:kingside/features/game/time_control.dart';
import 'package:kingside/features/settings/settings_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProviderContainer> container([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(overrides: [sharedPrefsProvider.overrideWithValue(prefs)]);
  addTearDown(c.dispose);
  return c;
}

void main() {
  group('formatClock', () {
    test('minutes and seconds', () {
      expect(formatClock(180000), '3:00');
      expect(formatClock(61000), '1:01');
      expect(formatClock(60500), '1:01'); // rounds up, so 0:00 only at true zero
    });
    test('tenths under ten seconds', () {
      expect(formatClock(9400), '9.4');
      expect(formatClock(0), '0:00');
      expect(formatClock(-5), '0:00');
    });
    test('hours', () => expect(formatClock(3723000), '1:02:03'));
  });

  test('time control categories', () {
    expect(const TimeControl(minutes: 1).category, 'Bullet');
    expect(const TimeControl(minutes: 3, incrementSeconds: 2).category, 'Blitz');
    expect(const TimeControl(minutes: 10).category, 'Rapid');
    expect(const TimeControl(minutes: 30).category, 'Classical');
  });

  test('saved game survives a JSON round trip', () {
    final g = SavedGame(
      config: const GameConfig(
        mode: GameMode.vsComputer,
        playerSide: Side.black,
        level: 4,
        timeControl: TimeControl(minutes: 5),
      ),
      moves: const ['e2e4', 'c7c5'],
      flipped: true,
      savedAt: DateTime(2026, 12, 12),
      whiteMs: 290000,
      blackMs: 299000,
    );
    final back = SavedGame.fromJson(jsonDecode(jsonEncode(g.toJson())) as Map<String, dynamic>);
    expect(back.config.mode, GameMode.vsComputer);
    expect(back.config.playerSide, Side.black);
    expect(back.config.level, 4);
    expect(back.config.timeControl, const TimeControl(minutes: 5));
    expect(back.moves, ['e2e4', 'c7c5']);
    expect(back.flipped, isTrue);
    expect(back.whiteMs, 290000);
  });

  test('saved game store persists, reloads and clears', () async {
    final c = await container();
    final g = SavedGame(
      config: const GameConfig(mode: GameMode.passAndPlay),
      moves: const ['d2d4'],
      flipped: false,
      savedAt: DateTime(2026),
    );
    c.read(savedGameProvider.notifier).save(g);

    // A fresh container reading the same prefs sees it.
    final prefs = c.read(sharedPrefsProvider);
    final c2 = ProviderContainer(overrides: [sharedPrefsProvider.overrideWithValue(prefs)]);
    addTearDown(c2.dispose);
    expect(c2.read(savedGameProvider)?.moves, ['d2d4']);

    c.read(savedGameProvider.notifier).clear();
    expect(c.read(savedGameProvider), isNull);
  });

  test('saved game store ignores corrupt or illegal data', () async {
    final bad = jsonEncode({
      'config': {'mode': 'passAndPlay', 'side': 'white', 'level': 3, 'tc': null},
      'moves': ['e2e5'],
      'flipped': false,
      'savedAt': '2026-01-01T00:00:00.000',
    });
    expect((await container({'savedGame.v1': bad})).read(savedGameProvider), isNull);
    expect((await container({'savedGame.v1': '{not json'})).read(savedGameProvider), isNull);
  });

  test('settings persist and survive bad data', () async {
    final c = await container();
    c.read(settingsProvider.notifier).update((s) => s.copyWith(sound: false, boardThemeId: 'walnut'));
    expect(c.read(settingsProvider).sound, isFalse);
    expect(c.read(settingsProvider).boardTheme.id, 'walnut');

    final stored = c.read(sharedPrefsProvider).getString('settings.v1')!;
    expect(jsonDecode(stored)['sound'], false);

    final broken = await container({'settings.v1': 'nope'});
    expect(broken.read(settingsProvider).sound, isTrue); // defaults
  });
}
