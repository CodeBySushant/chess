import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kingside/chess/chess_position.dart';
import 'package:kingside/features/learn/endgame_session.dart';
import 'package:kingside/features/learn/learn_content.dart';
import 'package:kingside/features/learn/line_session.dart';

const start = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

/// Plays a whole line as a perfect student would.
bool playThrough(LineSession s) {
  var guard = 0;
  while (!s.isComplete && guard++ < 200) {
    if (s.isPlayerTurn) {
      if (!s.attempt(s.expected!)) return false;
    } else {
      if (s.playScripted() == null) return false;
    }
  }
  return s.clean;
}

EndgameDrill drill(String fen, EndgameGoal goal) =>
    EndgameDrill(id: 't', title: 't', level: 't', goal: goal, maxMoves: 10, fen: fen, description: '');

void main() {
  final content = LearnContent.fromJson(File('assets/learn/learn.json').readAsStringSync());

  test('content has lessons for every topic, openings and endgames', () {
    for (final t in LearnTopic.values) {
      expect(content.lessonsFor(t), isNotEmpty, reason: t.name);
    }
    expect(content.openings.length, greaterThanOrEqualTo(10));
    expect(content.endgames, isNotEmpty);
  });

  test('every lesson step can be played through', () {
    for (final l in content.lessons) {
      for (final step in l.steps.where((s) => !s.readOnly)) {
        final s = LineSession(fen: step.fen, moves: step.moves, playerSide: step.playerSide);
        expect(playThrough(s), isTrue, reason: '${l.id}: ${step.text}');
      }
    }
  });

  test('every opening line can be played through from either side', () {
    for (final o in content.openings) {
      final s = LineSession(fen: start, moves: o.moves, playerSide: o.side);
      expect(playThrough(s), isTrue, reason: o.id);
    }
  });

  test('every endgame drill starts with the player to move', () {
    for (final e in content.endgames) {
      expect(ChessPosition.isValidFen(e.fen), isTrue, reason: e.id);
      expect(EndgameSession(e).isPlayerTurn, isTrue, reason: e.id);
    }
  });

  test('line session rejects wrong moves and accepts listed alternatives', () {
    final s = LineSession(
      fen: 'r4rk1/pp3ppp/8/8/8/8/PP3PPP/R4RK1 w - - 0 1',
      moves: const ['f1d1|a1d1'],
      playerSide: Side.white,
    );
    expect(s.attempt(ChessMove.parse('f1e1')), isFalse);
    expect(s.mistakeMade, isTrue);
    expect(s.attempt(ChessMove.parse('a1d1')), isTrue);
    expect(s.isComplete, isTrue);
  });

  group('endgame session', () {
    test('checkmate wins', () {
      final s = EndgameSession(drill('7k/8/6K1/8/8/8/8/1Q6 w - - 0 1', EndgameGoal.mate));
      expect(s.playPlayer(ChessMove.parse('b1b8')), isTrue);
      expect(s.status, DrillStatus.won);
    });

    test('stalemate fails', () {
      final s = EndgameSession(drill('7k/8/5K2/8/8/8/8/6Q1 w - - 0 1', EndgameGoal.mate));
      s.playPlayer(ChessMove.parse('g1g6'));
      expect(s.status, DrillStatus.failed);
      expect(s.failReason, contains('Stalemate'));
    });

    test('promotion counts once the new queen survives the reply', () {
      final s = EndgameSession(drill('8/4P3/8/8/8/k7/8/K7 w - - 0 1', EndgameGoal.promote));
      s.playPlayer(const ChessMove('e7', 'e8', 'q'));
      expect(s.status, DrillStatus.playing);
      s.playEngine('a3b3');
      expect(s.status, DrillStatus.won);
    });

    test('promotion fails if the new queen is captured', () {
      final s = EndgameSession(drill('8/4Pk2/8/8/8/8/8/K7 w - - 0 1', EndgameGoal.promote));
      s.playPlayer(const ChessMove('e7', 'e8', 'q'));
      s.playEngine('f7e8');
      expect(s.status, DrillStatus.failed);
    });

    test('running out of moves fails', () {
      const d = EndgameDrill(
        id: 't',
        title: 't',
        level: 't',
        goal: EndgameGoal.mate,
        maxMoves: 1,
        fen: '8/8/8/4k3/8/8/8/3QK3 w - - 0 1',
        description: '',
      );
      final s = EndgameSession(d);
      s.playPlayer(ChessMove.parse('d1d4'));
      s.playEngine('e5e6');
      expect(s.status, DrillStatus.failed);
    });
  });
}
