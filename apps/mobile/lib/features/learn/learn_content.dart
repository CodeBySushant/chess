import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../chess/chess_position.dart';

/// Learn content, built and validated by tools/learn/build_learn.mjs.

enum LearnTopic {
  tactics('Tactics', 'Forks, pins, skewers and mating patterns', 'wP', Icons.gps_fixed_rounded),
  openings('Openings', 'Principles and popular lines', 'wB', Icons.menu_book_rounded),
  middlegame('Middlegame', 'Plans, outposts and open files', 'wN', Icons.lightbulb_rounded),
  endgame('Endgame', 'Convert your advantage', 'wK', Icons.emoji_flags_rounded);

  const LearnTopic(this.label, this.blurb, this.piece, this.icon);
  final String label;
  final String blurb;

  /// Piece drawn on the topic card.
  final String piece;
  final IconData icon;

  static LearnTopic? byName(String name) {
    for (final t in values) {
      if (t.name == name) return t;
    }
    return null;
  }

  /// Lichess puzzle themes practised under this topic, with display names.
  List<(String, String)> get puzzleThemes => switch (this) {
        LearnTopic.tactics => const [
            ('fork', 'Forks'),
            ('pin', 'Pins'),
            ('skewer', 'Skewers'),
            ('discoveredAttack', 'Discovered attacks'),
            ('doubleCheck', 'Double check'),
            ('hangingPiece', 'Hanging pieces'),
            ('deflection', 'Deflection'),
            ('attraction', 'Attraction'),
            ('mateIn1', 'Mate in 1'),
            ('mateIn2', 'Mate in 2'),
            ('backRankMate', 'Back-rank mate'),
            ('smotheredMate', 'Smothered mate'),
          ],
        LearnTopic.openings => const [('opening', 'Opening tactics')],
        LearnTopic.middlegame => const [
            ('middlegame', 'Middlegame'),
            ('kingsideAttack', 'Kingside attack'),
            ('attackingF2F7', 'Attacking f2/f7'),
            ('sacrifice', 'Sacrifices'),
            ('advancedPawn', 'Advanced pawns'),
          ],
        LearnTopic.endgame => const [
            ('endgame', 'Endgames'),
            ('pawnEndgame', 'Pawn endgames'),
            ('rookEndgame', 'Rook endgames'),
            ('queenEndgame', 'Queen endgames'),
            ('zugzwang', 'Zugzwang'),
          ],
      };
}

/// Display name for a puzzle theme key.
String themeLabel(String theme) {
  for (final t in LearnTopic.values) {
    for (final (key, label) in t.puzzleThemes) {
      if (key == theme) return label;
    }
  }
  return theme;
}

class LessonStep {
  const LessonStep({required this.text, required this.fen, required this.moves, required this.san, this.done});

  final String text;
  final String fen;

  /// UCI line; '|' separates accepted alternatives (last player move only).
  final List<String> moves;
  final List<String> san;
  final String? done;

  bool get readOnly => moves.isEmpty;
  Side get playerSide => ChessPosition(fen).turn;

  factory LessonStep.fromJson(Map<String, dynamic> j) => LessonStep(
        text: j['text'] as String,
        fen: j['fen'] as String,
        moves: (j['moves'] as List).cast<String>(),
        san: (j['san'] as List).cast<String>(),
        done: j['done'] as String?,
      );
}

class Lesson {
  const Lesson({required this.id, required this.topic, required this.title, required this.summary, required this.steps});

  final String id;
  final LearnTopic topic;
  final String title;
  final String summary;
  final List<LessonStep> steps;

  factory Lesson.fromJson(Map<String, dynamic> j) => Lesson(
        id: j['id'] as String,
        topic: LearnTopic.byName(j['topic'] as String) ?? LearnTopic.tactics,
        title: j['title'] as String,
        summary: j['summary'] as String,
        steps: [for (final s in j['steps'] as List) LessonStep.fromJson(s as Map<String, dynamic>)],
      );
}

class OpeningLine {
  const OpeningLine({
    required this.id,
    required this.name,
    required this.side,
    required this.family,
    required this.description,
    required this.moves,
    required this.san,
  });

  final String id;
  final String name;

  /// The side the player practises.
  final Side side;
  final String family;
  final String description;
  final List<String> moves;
  final List<String> san;

  /// "1.e4 e5 2.Nf3 …"
  String get pgn {
    final b = StringBuffer();
    for (var i = 0; i < san.length; i++) {
      if (i.isEven) b.write('${i ~/ 2 + 1}.');
      b.write(san[i]);
      if (i < san.length - 1) b.write(' ');
    }
    return b.toString();
  }

  factory OpeningLine.fromJson(Map<String, dynamic> j) => OpeningLine(
        id: j['id'] as String,
        name: j['name'] as String,
        side: j['side'] == 'b' ? Side.black : Side.white,
        family: j['family'] as String,
        description: j['description'] as String,
        moves: (j['moves'] as List).cast<String>(),
        san: (j['san'] as List).cast<String>(),
      );
}

enum EndgameGoal { mate, promote }

class EndgameDrill {
  const EndgameDrill({
    required this.id,
    required this.title,
    required this.level,
    required this.goal,
    required this.maxMoves,
    required this.fen,
    required this.description,
  });

  final String id;
  final String title;
  final String level;
  final EndgameGoal goal;

  /// Player moves allowed before the drill counts as failed.
  final int maxMoves;
  final String fen;
  final String description;

  Side get playerSide => ChessPosition(fen).turn;

  String get goalText => switch (goal) {
        EndgameGoal.mate => 'Checkmate within $maxMoves moves',
        EndgameGoal.promote => 'Promote a pawn and keep it ($maxMoves moves)',
      };

  factory EndgameDrill.fromJson(Map<String, dynamic> j) => EndgameDrill(
        id: j['id'] as String,
        title: j['title'] as String,
        level: j['level'] as String,
        goal: j['goal'] == 'promote' ? EndgameGoal.promote : EndgameGoal.mate,
        maxMoves: j['maxMoves'] as int,
        fen: j['fen'] as String,
        description: j['description'] as String,
      );
}

class LearnContent {
  const LearnContent({required this.lessons, required this.openings, required this.endgames});

  final List<Lesson> lessons;
  final List<OpeningLine> openings;
  final List<EndgameDrill> endgames;

  factory LearnContent.fromJson(String raw) {
    final d = jsonDecode(raw) as Map<String, dynamic>;
    return LearnContent(
      lessons: [for (final l in d['lessons'] as List) Lesson.fromJson(l as Map<String, dynamic>)],
      openings: [for (final o in d['openings'] as List) OpeningLine.fromJson(o as Map<String, dynamic>)],
      endgames: [for (final e in d['endgames'] as List) EndgameDrill.fromJson(e as Map<String, dynamic>)],
    );
  }

  List<Lesson> lessonsFor(LearnTopic topic) => lessons.where((l) => l.topic == topic).toList();

  Lesson? lesson(String id) => _find(lessons, (l) => l.id == id);
  OpeningLine? opening(String id) => _find(openings, (o) => o.id == id);
  EndgameDrill? endgame(String id) => _find(endgames, (e) => e.id == id);

  static T? _find<T>(List<T> list, bool Function(T) test) {
    for (final x in list) {
      if (test(x)) return x;
    }
    return null;
  }
}

final learnContentProvider = FutureProvider<LearnContent>((ref) async {
  final raw = await rootBundle.loadString('assets/learn/learn.json');
  return LearnContent.fromJson(raw);
});
