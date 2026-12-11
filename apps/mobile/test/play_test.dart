import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kingside/app.dart';
import 'package:kingside/core/audio/sound_service.dart';
import 'package:kingside/core/storage/prefs.dart';
import 'package:kingside/features/game/time_control.dart';
import 'package:kingside/features/play/bots.dart';
import 'package:kingside/features/play/play_prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_app.dart';

void main() {
  test('play prefs round-trip through JSON', () {
    const p = PlayPrefs(level: 5, side: SideChoice.black, timeControl: TimeControl(minutes: 3, incrementSeconds: 2));
    final back = PlayPrefs.fromJson(p.toJson());
    expect(back.level, 5);
    expect(back.side, SideChoice.black);
    expect(back.timeControl, const TimeControl(minutes: 3, incrementSeconds: 2));
    expect(PlayPrefs.fromJson(const {}).level, 3);
  });

  test('there is a bot for every engine level', () {
    expect(Bot.all.map((b) => b.level.id).toList(), [1, 2, 3, 4, 5]);
  });

  testWidgets('Play tab shows the three modes and opens the setup sheet', (tester) async {
    usePhoneSize(tester);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPrefsProvider.overrideWithValue(prefs),
          soundServiceProvider.overrideWithValue(SoundService.silent()),
        ],
        child: const KingsideApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Play').last);
    await tester.pumpAndSettle();
    expect(find.text('Play Computer'), findsOneWidget);
    expect(find.text('Pass & Play'), findsOneWidget);
    expect(find.text('Play Online'), findsOneWidget);

    await tester.tap(find.text('Play Computer'));
    await tester.pumpAndSettle();
    expect(find.text('Start game'), findsOneWidget);
    expect(find.text('≈ ${Bot.byLevel(3).rating}'), findsOneWidget); // default opponent
  });
}
