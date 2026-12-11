import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kingside/chess/chess_position.dart';
import 'package:kingside/core/audio/sound_service.dart';
import 'package:kingside/core/storage/prefs.dart';
import 'package:kingside/features/game/game_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('reachable (premove targets)', () {
    test('knight, king with castling squares, pawn from start', () {
      expect(ChessPosition.reachable(const BoardPiece(PieceKind.knight, Side.white), 'g1'), {'e2', 'f3', 'h3'});
      final king = ChessPosition.reachable(const BoardPiece(PieceKind.king, Side.white), 'e1');
      expect(king, containsAll(['d1', 'f1', 'd2', 'e2', 'f2', 'g1', 'c1']));
      expect(ChessPosition.reachable(const BoardPiece(PieceKind.pawn, Side.black), 'e7'), {'e6', 'e5', 'd6', 'f6'});
      expect(ChessPosition.reachable(const BoardPiece(PieceKind.rook, Side.white), 'a1').length, 14);
    });
  });

  group('soundForMove', () {
    PlayedMove pm(String uci, String san, {bool capture = false}) =>
        PlayedMove(move: ChessMove.parse(uci), san: san, isCapture: capture);

    test('picks the most important cue', () {
      expect(soundForMove(pm('e2e4', 'e4'), givesCheck: false), GameSound.move);
      expect(soundForMove(pm('e4d5', 'exd5', capture: true), givesCheck: false), GameSound.capture);
      expect(soundForMove(pm('e1g1', 'O-O'), givesCheck: false), GameSound.castle);
      expect(soundForMove(pm('a7a8q', 'a8=Q'), givesCheck: false), GameSound.promote);
      expect(soundForMove(pm('d1h5', 'Qxf7+', capture: true), givesCheck: true), GameSound.check);
    });
  });

  test('premove is queued during the engine\'s turn and played after its reply', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer(
      overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
        soundServiceProvider.overrideWithValue(SoundService.silent()),
        gameLaunchProvider.overrideWithValue(
          const GameLaunch(GameConfig(mode: GameMode.vsComputer, playerSide: Side.black, level: 1)),
        ),
      ],
    );
    addTearDown(c.dispose);
    final sub = c.listen(gameControllerProvider, (_, __) {});
    addTearDown(sub.close);
    final ctrl = c.read(gameControllerProvider.notifier);

    // White (engine) is to move: Black may pick up a piece and queue a move.
    expect(ctrl.canMoveSide(Side.black), isTrue);
    ctrl.tapSquare('e7');
    expect(c.read(gameControllerProvider).targets, contains('e5'));
    expect(ctrl.playMove('e7', 'e5'), isTrue);
    expect(c.read(gameControllerProvider).premove?.uci, 'e7e5');

    // Wait for the engine's reply; the premove should follow immediately.
    final deadline = DateTime.now().add(const Duration(seconds: 20));
    while (c.read(gameControllerProvider).sanMoves.length < 2 && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    final s = c.read(gameControllerProvider);
    expect(s.sanMoves.length, greaterThanOrEqualTo(2));
    expect(s.sanMoves[1], 'e5');
    expect(s.premove, isNull);
  });
}
