import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../chess/chess_position.dart';
import '../../core/storage/prefs.dart';
import 'time_control.dart';

enum GameMode { vsComputer, passAndPlay }

class GameConfig {
  const GameConfig({
    required this.mode,
    this.playerSide = Side.white,
    this.level = 3,
    this.timeControl,
  });

  final GameMode mode;

  /// Human side in vsComputer. Ignored for pass-and-play.
  final Side playerSide;

  /// EngineLevel id.
  final int level;

  /// Null means untimed.
  final TimeControl? timeControl;

  Map<String, Object?> toJson() => {
        'mode': mode.name,
        'side': playerSide.name,
        'level': level,
        'tc': timeControl?.toJson(),
      };

  factory GameConfig.fromJson(Map<String, dynamic> j) => GameConfig(
        mode: GameMode.values.byName(j['mode'] as String),
        playerSide: Side.values.byName(j['side'] as String),
        level: j['level'] as int,
        timeControl: TimeControl.fromJson(j['tc']),
      );
}

/// An unfinished game kept on the device so it can be resumed.
class SavedGame {
  const SavedGame({
    required this.config,
    required this.moves,
    required this.flipped,
    required this.savedAt,
    this.whiteMs,
    this.blackMs,
  });

  final GameConfig config;

  /// UCI moves from the start position.
  final List<String> moves;
  final bool flipped;
  final DateTime savedAt;
  final int? whiteMs;
  final int? blackMs;

  Map<String, Object?> toJson() => {
        'config': config.toJson(),
        'moves': moves,
        'flipped': flipped,
        'savedAt': savedAt.toIso8601String(),
        'whiteMs': whiteMs,
        'blackMs': blackMs,
      };

  factory SavedGame.fromJson(Map<String, dynamic> j) => SavedGame(
        config: GameConfig.fromJson(j['config'] as Map<String, dynamic>),
        moves: (j['moves'] as List).cast<String>(),
        flipped: j['flipped'] as bool? ?? false,
        savedAt: DateTime.parse(j['savedAt'] as String),
        whiteMs: j['whiteMs'] as int?,
        blackMs: j['blackMs'] as int?,
      );
}

/// The single resumable game slot.
final savedGameProvider = NotifierProvider<SavedGameStore, SavedGame?>(SavedGameStore.new);

class SavedGameStore extends Notifier<SavedGame?> {
  static const _key = 'savedGame.v1';

  @override
  SavedGame? build() {
    final raw = ref.watch(sharedPrefsProvider).getString(_key);
    if (raw == null) return null;
    try {
      final g = SavedGame.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      // Drop it if the moves no longer replay (e.g. corrupted storage).
      final p = ChessPosition();
      for (final m in g.moves) {
        if (p.play(ChessMove.parse(m)) == null) return null;
      }
      return p.isGameOver ? null : g;
    } catch (_) {
      return null;
    }
  }

  void save(SavedGame g) {
    state = g;
    ref.read(sharedPrefsProvider).setString(_key, jsonEncode(g.toJson()));
  }

  void clear() {
    if (state == null) return;
    state = null;
    ref.read(sharedPrefsProvider).remove(_key);
  }
}
