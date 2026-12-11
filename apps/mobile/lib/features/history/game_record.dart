import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/prefs.dart';
import '../game/game_result.dart';
import '../game/saved_game.dart';

/// Engine evaluation of every position in a game, cached after the first review.
class GameAnalysis {
  const GameAnalysis({required this.evals, required this.bestMoves});

  /// Centipawns from White's point of view, one per position (moves.length + 1).
  /// Mates are stored as ±10000.
  final List<int> evals;

  /// Engine's preferred move (UCI) in each position; null where there was no legal move.
  final List<String?> bestMoves;

  Map<String, Object?> toJson() => {'e': evals, 'b': bestMoves};

  factory GameAnalysis.fromJson(Map<String, dynamic> j) => GameAnalysis(
        evals: (j['e'] as List).cast<int>(),
        bestMoves: (j['b'] as List).cast<String?>(),
      );
}

/// A finished game kept on the device.
class GameRecord {
  const GameRecord({
    required this.id,
    required this.config,
    required this.moves,
    required this.result,
    required this.endedAt,
    this.analysis,
  });

  final String id;
  final GameConfig config;

  /// UCI moves from the start position.
  final List<String> moves;
  final GameResult result;
  final DateTime endedAt;
  final GameAnalysis? analysis;

  GameRecord withAnalysis(GameAnalysis a) =>
      GameRecord(id: id, config: config, moves: moves, result: result, endedAt: endedAt, analysis: a);

  Map<String, Object?> toJson() => {
        'id': id,
        'config': config.toJson(),
        'moves': moves,
        'result': result.toJson(),
        'endedAt': endedAt.toIso8601String(),
        'analysis': analysis?.toJson(),
      };

  factory GameRecord.fromJson(Map<String, dynamic> j) => GameRecord(
        id: j['id'] as String,
        config: GameConfig.fromJson(j['config'] as Map<String, dynamic>),
        moves: (j['moves'] as List).cast<String>(),
        result: GameResult.fromJson(j['result'] as Map<String, dynamic>),
        endedAt: DateTime.parse(j['endedAt'] as String),
        analysis: j['analysis'] == null ? null : GameAnalysis.fromJson(j['analysis'] as Map<String, dynamic>),
      );
}

/// Finished games, newest first. Stored on the device only (until accounts exist).
final historyProvider = NotifierProvider<HistoryStore, List<GameRecord>>(HistoryStore.new);

class HistoryStore extends Notifier<List<GameRecord>> {
  static const _key = 'history.v1';
  static const maxGames = 300;

  @override
  List<GameRecord> build() {
    final raw = ref.watch(sharedPrefsProvider).getString(_key);
    if (raw == null) return const [];
    try {
      final list = jsonDecode(raw) as List;
      final out = <GameRecord>[];
      for (final item in list) {
        try {
          out.add(GameRecord.fromJson(item as Map<String, dynamic>));
        } catch (_) {
          // Skip a single unreadable entry rather than losing the whole history.
        }
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  GameRecord? byId(String id) {
    for (final g in state) {
      if (g.id == id) return g;
    }
    return null;
  }

  /// Adds a finished game and returns its id.
  String add({required GameConfig config, required List<String> moves, required GameResult result}) {
    final now = DateTime.now();
    final record = GameRecord(
      id: now.microsecondsSinceEpoch.toString(),
      config: config,
      moves: moves,
      result: result,
      endedAt: now,
    );
    _set([record, ...state].take(maxGames).toList());
    return record.id;
  }

  void update(GameRecord record) {
    _set([for (final g in state) g.id == record.id ? record : g]);
  }

  void delete(String id) => _set(state.where((g) => g.id != id).toList());

  /// Puts a deleted record back (for undo), keeping newest-first order.
  void restore(GameRecord record) {
    final list = [...state.where((g) => g.id != record.id), record]
      ..sort((a, b) => b.endedAt.compareTo(a.endedAt));
    _set(list);
  }

  void _set(List<GameRecord> games) {
    state = games;
    ref.read(sharedPrefsProvider).setString(_key, jsonEncode([for (final g in games) g.toJson()]));
  }
}
