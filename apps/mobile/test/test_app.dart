import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kingside/core/audio/sound_service.dart';
import 'package:kingside/core/storage/prefs.dart';
import 'package:kingside/core/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Wraps [child] with the app's theme and test-safe providers (in-memory prefs, silent sound).
Future<Widget> testApp(Widget child, {Map<String, Object> prefs = const {}}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final p = await SharedPreferences.getInstance();
  return ProviderScope(
    overrides: [
      sharedPrefsProvider.overrideWithValue(p),
      soundServiceProvider.overrideWithValue(SoundService.silent()),
    ],
    child: MaterialApp(theme: AppTheme.dark(), home: child),
  );
}

void usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
}
