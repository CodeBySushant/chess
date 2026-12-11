import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kingside/app.dart';
import 'package:kingside/core/audio/sound_service.dart';
import 'package:kingside/core/storage/prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_app.dart';

void main() {
  testWidgets('rename, then switch theme back and forth without errors', (tester) async {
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

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Your name'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Sushant');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Sushant'), findsOneWidget);

    for (final mode in ['Dark', 'Light', 'System', 'Dark']) {
      await tester.tap(find.text(mode));
      await tester.pumpAndSettle();
    }

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Sushant'), findsOneWidget); // profile header shows the new name
  });
}
