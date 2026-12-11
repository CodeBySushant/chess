import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kingside/chess/chess_position.dart';
import 'package:kingside/core/storage/prefs.dart';
import 'package:kingside/features/board/chess_board.dart';
import 'package:kingside/features/puzzles/puzzle.dart';
import 'package:kingside/features/puzzles/puzzle_player.dart';
import 'package:kingside/features/puzzles/puzzle_progress.dart';
import 'package:kingside/features/puzzles/puzzle_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_app.dart';

Puzzle p(String id, String fen, String moves, int rating, String themes) =>
    Puzzle(id: id, fen: fen, moves: moves.split(' '), rating: rating, themes: themes.split(' '));

// Real Lichess puzzles (CC0) from the bundled seed set.
final mateIn1 = p('zzuDz', '4rb1k/pppb2qQ/3p1pP1/8/2B1P3/2N5/PPP5/2K4R b - - 0 23', 'g7h7 h1h7', 883, 'mate mateIn1 middlegame oneMove');
final twoStep = p('0000D', '5rk1/1p3ppp/pq3b2/8/8/1P1Q1N2/P4PPP/3R2K1 w - - 2 27', 'd3d6 f8d8 d6d8 f6d8', 1429, 'advantage endgame short');
// Constructed: after ...c4 both Ra8# and Rb8# mate.
final twoMates = p('alt', '6k1/5ppp/8/2p5/8/8/8/RR4K1 b - - 0 1', 'c5c4 a1a8', 900, 'mate mateIn1');

void main() {
  group('PuzzleSession', () {
    test('opponent moves first, then the player', () {
      final s = PuzzleSession(mateIn1);
      expect(s.playerSide, Side.white);
      expect(s.isPlayerTurn, isFalse);
      s.playScripted();
      expect(s.isPlayerTurn, isTrue);
      expect(s.expectedPlayerMove?.uci, 'h1h7');
    });

    test('wrong move is rejected and not played; right move solves', () {
      final s = PuzzleSession(mateIn1)..playScripted();
      final fen = s.position.fen;
      expect(s.attempt(const ChessMove('h1', 'g1')), Verdict.wrong);
      expect(s.position.fen, fen);
      expect(s.attempt(const ChessMove('h1', 'h7')), Verdict.solved);
      expect(s.isComplete, isTrue);
      expect(s.cleanSolve, isFalse); // there was a mistake
    });

    test('multi-move puzzle alternates correct and opponent replies', () {
      final s = PuzzleSession(twoStep)..playScripted();
      expect(s.playerSide, Side.black);
      expect(s.attempt(ChessMove.parse('f8d8')), Verdict.correct);
      expect(s.isPlayerTurn, isFalse);
      s.playScripted();
      expect(s.attempt(ChessMove.parse('f6d8')), Verdict.solved);
      expect(s.cleanSolve, isTrue);
    });

    test('any checkmate is accepted on the final move', () {
      final s = PuzzleSession(twoMates)..playScripted();
      expect(s.attempt(ChessMove.parse('b1b8')), Verdict.solved);
      expect(s.cleanSolve, isTrue);
    });

    test('hints and revealed solutions are not clean solves', () {
      final s = PuzzleSession(mateIn1)
        ..playScripted()
        ..useHint();
      s.attempt(ChessMove.parse('h1h7'));
      expect(s.cleanSolve, isFalse);
    });
  });

  group('Puzzle', () {
    test('goal text from themes', () {
      expect(mateIn1.goal, 'Checkmate in 1');
      expect(twoStep.goal, 'Find the best move');
    });
  });

  group('PuzzleBank', () {
    final bank = PuzzleBank([
      p('a', mateIn1.fen, 'g7h7 h1h7', 800, 'x'),
      p('b', mateIn1.fen, 'g7h7 h1h7', 1200, 'x'),
      p('c', mateIn1.fen, 'g7h7 h1h7', 1300, 'x'),
      p('d', mateIn1.fen, 'g7h7 h1h7', 2000, 'x'),
    ]);

    test('daily is deterministic and from the mid-rated pool', () {
      final d1 = bank.daily(DateTime(2026, 12, 12));
      expect(bank.daily(DateTime(2026, 12, 12, 23, 59)).id, d1.id);
      expect(d1.rating, inInclusiveRange(1000, 1900));
    });

    test('next picks near the rating and skips seen puzzles', () {
      final rng = Random(1);
      for (var i = 0; i < 20; i++) {
        expect(['b', 'c'], contains(bank.next(rating: 1250, random: rng).id));
      }
      expect(bank.next(rating: 1250, seen: {'b', 'c'}, random: rng).id, isNot(anyOf('b', 'c')));
      expect(bank.next(rating: 1250, seen: {'a', 'b', 'c', 'd'}).id, anyOf('b', 'c')); // all seen: closest
    });

    test('bundled asset parses and every puzzle is legal', () {
      final raw = File('assets/puzzles/puzzles.json').readAsStringSync();
      final b = PuzzleBank.fromJson(raw);
      expect(b.puzzles, isNotEmpty);
      for (final z in b.puzzles) {
        final pos = ChessPosition(z.fen);
        for (final m in z.moves) {
          expect(pos.play(ChessMove.parse(m)), isNotNull, reason: '${z.id}: $m');
        }
      }
    });
  });

  group('PuzzleProgress', () {
    test('rating rises on success and falls on failure', () {
      expect(updatedRating(player: 1200, puzzle: 1200, success: true, attempts: 0), 1220);
      expect(updatedRating(player: 1200, puzzle: 1200, success: false, attempts: 0), 1180);
      expect(updatedRating(player: 1200, puzzle: 1200, success: true, attempts: 50), 1210);
      expect(updatedRating(player: 400, puzzle: 400, success: false, attempts: 0), 400); // floor
    });

    test('daily streak extends on consecutive days and resets after a gap', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final c = ProviderContainer(overrides: [sharedPrefsProvider.overrideWithValue(prefs)]);
      addTearDown(c.dispose);
      final store = c.read(puzzleProgressProvider.notifier);

      store.recordDaily(DateTime(2026, 12, 10));
      store.recordDaily(DateTime(2026, 12, 11));
      store.recordDaily(DateTime(2026, 12, 11)); // same day: no change
      expect(c.read(puzzleProgressProvider).dailyStreak, 2);
      expect(c.read(puzzleProgressProvider).currentDailyStreak(DateTime(2026, 12, 12)), 2);
      expect(c.read(puzzleProgressProvider).currentDailyStreak(DateTime(2026, 12, 14)), 0);

      store.recordDaily(DateTime(2026, 12, 14));
      expect(c.read(puzzleProgressProvider).dailyStreak, 1);
      expect(c.read(puzzleProgressProvider).bestDailyStreak, 2);

      expect(store.recordRush(5), isTrue);
      expect(store.recordRush(3), isFalse);
      final d = store.recordRated(id: 'x', puzzleRating: 1200, success: true);
      expect(d, greaterThan(0));
      expect(jsonDecode(prefs.getString('puzzles.v1')!)['rushBest'], 5);
    });
  });

  testWidgets('PuzzlePlayer: opponent moves, player solves mate in one', (tester) async {
    usePhoneSize(tester);
    PuzzleEnd? ended;
    await tester.pumpWidget(await testApp(Scaffold(body: PuzzlePlayer(puzzle: mateIn1, onEnd: (e) => ended = e))));
    await tester.pump(const Duration(milliseconds: 700)); // setup move
    await tester.pumpAndSettle();
    expect(find.textContaining('Checkmate in 1'), findsOneWidget);

    Offset at(String sq) {
      final r = tester.getRect(find.byType(ChessBoard));
      final s = r.width / 8;
      return r.topLeft + Offset(('abcdefgh'.indexOf(sq[0]) + 0.5) * s, (8 - int.parse(sq[1]) + 0.5) * s);
    }

    await tester.tapAt(at('h1'));
    await tester.pump();
    await tester.tapAt(at('h7'));
    await tester.pumpAndSettle();
    expect(ended, PuzzleEnd.clean);
    expect(find.text('Solved!'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300)); // let the success cue timer fire
  });
}
