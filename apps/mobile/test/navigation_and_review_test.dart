import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kingside/app.dart';
import 'package:kingside/core/audio/sound_service.dart';
import 'package:kingside/core/storage/prefs.dart';
import 'package:kingside/features/board/chess_board.dart';
import 'package:kingside/features/game/game_controller.dart';
import 'package:kingside/features/game/game_screen.dart';
import 'package:kingside/features/history/game_record.dart';
import 'package:kingside/features/review/review_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_app.dart';

Offset squareCenter(WidgetTester tester, String square) {
  final rect = tester.getRect(find.byType(ChessBoard));
  final sq = rect.width / 8;
  final col = 'abcdefgh'.indexOf(square[0]);
  final row = 8 - int.parse(square[1]);
  return rect.topLeft + Offset((col + 0.5) * sq, (row + 0.5) * sq);
}

Future<void> playMove(WidgetTester tester, String from, String to) async {
  await tester.tapAt(squareCenter(tester, from));
  await tester.pump();
  await tester.tapAt(squareCenter(tester, to));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('five tabs switch between Home, Play, Learn, Compete and Profile', (tester) async {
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
    expect(find.text('Recent games'), findsOneWidget);

    await tester.tap(find.text('Learn'));
    await tester.pumpAndSettle();
    expect(find.text('Puzzles and lessons are coming'), findsOneWidget);

    await tester.tap(find.text('Compete'));
    await tester.pumpAndSettle();
    expect(find.text('Online play is coming'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Guest'), findsOneWidget);

    await tester.tap(find.text('Play').last);
    await tester.pumpAndSettle();
    expect(find.text('Pass & Play'), findsOneWidget);
  });

  testWidgets('a finished game is saved to history', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(await testApp(const GameScreen(config: GameConfig(mode: GameMode.passAndPlay))));
    await tester.pumpAndSettle();

    // Fool's mate.
    await playMove(tester, 'f2', 'f3');
    await playMove(tester, 'e7', 'e5');
    await playMove(tester, 'g2', 'g4');
    await playMove(tester, 'd8', 'h4');
    await tester.pump(const Duration(milliseconds: 500)); // result dialog delay
    await tester.pumpAndSettle();

    expect(find.text('Black wins'), findsOneWidget);
    final container = ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
    final history = container.read(historyProvider);
    expect(history, hasLength(1));
    expect(history.first.moves, ['f2f3', 'e7e5', 'g2g4', 'd8h4']);
    expect(history.first.result.winner?.name, 'black');
  });

  testWidgets('review screen replays moves and shows cached analysis', (tester) async {
    usePhoneSize(tester);
    const moves = ['f2f3', 'e7e5', 'g2g4', 'd8h4'];
    final record = GameRecord(
      id: 'g1',
      config: const GameConfig(mode: GameMode.passAndPlay),
      moves: moves,
      result: const GameResult(reason: EndReason.checkmate),
      endedAt: DateTime(2026, 12, 1),
      analysis: const GameAnalysis(
        evals: [20, -40, -30, -400, -10000],
        bestMoves: ['e2e4', 'd7d5', 'd2d4', 'd8h4', null],
      ),
    );
    final app = await testApp(
      const ReviewScreen(gameId: 'g1'),
      prefs: {'history.v1': jsonEncode([record.toJson()])},
    );
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    expect(find.text('Accuracy'), findsOneWidget);
    expect(find.textContaining('Qh4#'), findsWidgets);

    await tester.tap(find.byTooltip('First move'));
    await tester.pumpAndSettle();
    expect(find.text('Start'), findsOneWidget);

    await tester.tap(find.byTooltip('Next move'));
    await tester.pumpAndSettle();
    expect(find.textContaining('f3'), findsWidgets);
  });
}
