import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kingside/app.dart';
import 'package:kingside/core/audio/sound_service.dart';
import 'package:kingside/core/storage/prefs.dart';
import 'package:kingside/features/board/chess_board.dart';
import 'package:kingside/features/learn/learn_content.dart';
import 'package:kingside/features/puzzles/puzzle.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_app.dart';

Offset squareCenter(WidgetTester tester, String square) {
  final rect = tester.getRect(find.byType(ChessBoard));
  final sq = rect.width / 8;
  final col = 'abcdefgh'.indexOf(square[0]);
  final row = 8 - int.parse(square[1]);
  return rect.topLeft + Offset((col + 0.5) * sq, (row + 0.5) * sq);
}

Future<void> move(WidgetTester tester, String from, String to) async {
  await tester.tapAt(squareCenter(tester, from));
  await tester.pump();
  await tester.tapAt(squareCenter(tester, to));
  await tester.pump();
}

void main() {
  final content = LearnContent.fromJson(File('assets/learn/learn.json').readAsStringSync());

  testWidgets('Learn tab opens a lesson and the student solves the first step', (tester) async {
    usePhoneSize(tester);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPrefsProvider.overrideWithValue(prefs),
          soundServiceProvider.overrideWithValue(SoundService.silent()),
          // Read the data directly: asset loading can stall inside widget tests.
          learnContentProvider.overrideWith((ref) => content),
          puzzleBankProvider.overrideWith((ref) => PuzzleBank(const [])),
        ],
        child: const KingsideApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Learn').last);
    await tester.pumpAndSettle();
    expect(find.text('Learning Tools'), findsOneWidget);
    expect(find.text('AI Coach'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Interactive Lessons'), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Interactive Lessons'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Forks'));
    await tester.pumpAndSettle();
    expect(find.text('Step 1 of 3'), findsOneWidget);
    expect(find.text('Your move as White'), findsOneWidget);

    // Wrong move first: not played.
    await move(tester, 'b5', 'd6');
    expect(find.text('Not this one. Try again.'), findsOneWidget);

    await tester.pumpAndSettle();

    await move(tester, 'b5', 'c7');
    expect(find.text('Watch the reply…'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 600)); // scripted reply Ke7
    await tester.pumpAndSettle();
    expect(find.text('Your move as White'), findsOneWidget);

    await move(tester, 'c7', 'a8');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('Well done!'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Next step'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Next step'), findsOneWidget);
  });

  testWidgets('Opening Trainer lists lines for both colours', (tester) async {
    usePhoneSize(tester);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPrefsProvider.overrideWithValue(prefs),
          soundServiceProvider.overrideWithValue(SoundService.silent()),
          // Read the data directly: asset loading can stall inside widget tests.
          learnContentProvider.overrideWith((ref) => content),
          puzzleBankProvider.overrideWith((ref) => PuzzleBank(const [])),
        ],
        child: const KingsideApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Learn').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Opening Trainer'), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Opening Trainer'));
    await tester.pumpAndSettle();
    expect(find.text('Play as White'), findsOneWidget);
    expect(find.text('Italian Game'), findsOneWidget);
  });
}
