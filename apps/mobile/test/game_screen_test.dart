import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kingside/chess/chess_position.dart';
import 'package:kingside/features/board/chess_board.dart';
import 'package:kingside/features/game/game_controller.dart';
import 'package:kingside/features/game/game_screen.dart';

import 'test_app.dart';

/// Screen centre of [square] on an unflipped board.
Offset squareCenter(WidgetTester tester, String square) {
  final rect = tester.getRect(find.byType(ChessBoard));
  final sq = rect.width / 8;
  final col = 'abcdefgh'.indexOf(square[0]);
  final row = 8 - int.parse(square[1]);
  return rect.topLeft + Offset((col + 0.5) * sq, (row + 0.5) * sq);
}

void main() {
  const passAndPlay = GameConfig(mode: GameMode.passAndPlay);

  testWidgets('pass & play: tapping e2 then e4 plays 1. e4', (tester) async {
    usePhoneSize(tester);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(await testApp(const GameScreen(config: passAndPlay)));
    await tester.pumpAndSettle();
    expect(find.text('Make your first move'), findsOneWidget);

    await tester.tapAt(squareCenter(tester, 'e2'));
    await tester.pump();
    await tester.tapAt(squareCenter(tester, 'e4'));
    await tester.pumpAndSettle();

    expect(find.text('Make your first move'), findsNothing);
    expect(find.bySemanticsLabel('e4, white pawn'), findsOneWidget);
    expect(find.bySemanticsLabel('e2'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('pass & play: illegal tap does not move', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(await testApp(const GameScreen(config: passAndPlay)));
    await tester.pumpAndSettle();

    await tester.tapAt(squareCenter(tester, 'e2'));
    await tester.pump();
    await tester.tapAt(squareCenter(tester, 'e5'));
    await tester.pumpAndSettle();

    expect(find.text('Make your first move'), findsOneWidget);
  });

  testWidgets('resumes a saved game', (tester) async {
    usePhoneSize(tester);
    final semantics = tester.ensureSemantics();
    final saved = SavedGame(
      config: passAndPlay,
      moves: const ['e2e4', 'e7e5'],
      flipped: false,
      savedAt: DateTime(2026),
    );
    await tester.pumpWidget(await testApp(GameScreen(config: passAndPlay, resume: saved)));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('e4, white pawn'), findsOneWidget);
    expect(find.bySemanticsLabel('e5, black pawn'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('timed game shows both clocks and hides take back', (tester) async {
    usePhoneSize(tester);
    const timed = GameConfig(mode: GameMode.passAndPlay, timeControl: TimeControl(minutes: 3, incrementSeconds: 2));
    await tester.pumpWidget(await testApp(const GameScreen(config: timed)));
    await tester.pump();

    expect(find.text('3:00'), findsNWidgets(2));
    expect(find.text('Take back'), findsNothing);

    // Clocks don't run before the first move.
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('3:00'), findsNWidgets(2));
  });

  test('Side helper sanity', () => expect(Side.white.opposite, Side.black));

  testWidgets('rebuilding the screen keeps the game (regression)', (tester) async {
    usePhoneSize(tester);
    final semantics = tester.ensureSemantics();
    late StateSetter rebuild;
    var tick = 0;
    await tester.pumpWidget(
      await testApp(
        StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            // A fresh (non-const) config each rebuild, like a route rebuilding its page.
            return GameScreen(
              key: const ValueKey('game'),
              config: GameConfig(mode: GameMode.passAndPlay, level: 3 + tick * 0),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tapAt(squareCenter(tester, 'e2'));
    await tester.pump();
    await tester.tapAt(squareCenter(tester, 'e4'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('e4, white pawn'), findsOneWidget);

    rebuild(() => tick++);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('e4, white pawn'), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
