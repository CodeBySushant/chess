import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../chess/chess_position.dart';
import '../../chess/engine/engine_level.dart';
import '../../chess/engine/search.dart';
import '../../core/audio/sound_service.dart';
import '../history/game_record.dart';
import '../settings/settings_controller.dart';
import 'game_result.dart';
import 'saved_game.dart';

export 'game_result.dart';
export 'saved_game.dart' show GameConfig, GameMode, SavedGame;
export 'time_control.dart';

/// What a game screen is started with: a config, and optionally a saved game to resume.
class GameLaunch {
  const GameLaunch(this.config, {this.resume});
  final GameConfig config;
  final SavedGame? resume;
}

/// Overridden per game screen via a nested ProviderScope.
final gameLaunchProvider = Provider<GameLaunch>((ref) => throw UnimplementedError('scope me'));

class GameState {
  const GameState({
    required this.fen,
    required this.turn,
    required this.sanMoves,
    required this.pieces,
    this.lastMove,
    this.selected,
    this.targets = const {},
    this.checkSquare,
    this.result,
    this.engineThinking = false,
    this.flipped = false,
    this.premove,
  });

  final String fen;
  final Side turn;
  final List<String> sanMoves;

  /// square -> piece, for the board to render.
  final Map<String, BoardPiece> pieces;
  final ChessMove? lastMove;
  final String? selected;
  final Set<String> targets;
  final String? checkSquare;
  final GameResult? result;
  final bool engineThinking;
  final bool flipped;

  /// A move queued while the computer is thinking; played as soon as it's legal.
  final ChessMove? premove;

  bool get isOver => result != null;

  GameState copyWith({
    String? selected,
    Set<String>? targets,
    bool clearSelection = false,
    bool? engineThinking,
    bool? flipped,
    GameResult? result,
    ChessMove? premove,
    bool clearPremove = false,
  }) =>
      GameState(
        fen: fen,
        turn: turn,
        sanMoves: sanMoves,
        pieces: pieces,
        lastMove: lastMove,
        selected: clearSelection ? null : (selected ?? this.selected),
        targets: clearSelection ? const {} : (targets ?? this.targets),
        checkSquare: checkSquare,
        result: result ?? this.result,
        engineThinking: engineThinking ?? this.engineThinking,
        flipped: flipped ?? this.flipped,
        premove: clearPremove ? null : (premove ?? this.premove),
      );
}

/// Remaining time per side, and whose clock is running. Lives outside [GameState]
/// so 10 Hz clock ticks don't rebuild the board.
@immutable
class ClockState {
  const ClockState({required this.whiteMs, required this.blackMs, this.running});
  final int whiteMs;
  final int blackMs;
  final Side? running;

  int of(Side s) => s == Side.white ? whiteMs : blackMs;
}

final gameControllerProvider = NotifierProvider.autoDispose<GameController, GameState>(
  GameController.new,
  dependencies: [gameLaunchProvider],
);

class GameController extends AutoDisposeNotifier<GameState> {
  late ChessPosition _pos;
  late GameConfig _config;

  /// Bumped on restart/undo/game end so stale engine replies are ignored.
  int _generation = 0;

  // --- Clock ---
  final Map<Side, int> _remaining = {};
  Side? _running;
  Side? _pausedSide;
  final Stopwatch _sw = Stopwatch();
  Timer? _ticker;
  final Set<Side> _lowTimeWarned = {};

  /// Null when the game is untimed. Recreated on every build so a rebuild can't touch a disposed one.
  late ValueNotifier<ClockState?> clock;

  /// History id of the game once it has finished (for "Review").
  String? lastRecordId;

  @override
  GameState build() {
    final launch = ref.watch(gameLaunchProvider);
    _config = launch.config;
    _pos = ChessPosition();
    final clockNotifier = ValueNotifier<ClockState?>(null);
    clock = clockNotifier;
    ref.onDispose(() {
      _generation++;
      _ticker?.cancel();
      _ticker = null;
      clockNotifier.dispose();
    });

    final saved = launch.resume;
    if (saved != null) {
      for (final m in saved.moves) {
        if (_pos.play(ChessMove.parse(m)) == null) break;
      }
    }
    _resetClocks(whiteMs: saved?.whiteMs, blackMs: saved?.blackMs);

    final defaultFlip = _config.mode == GameMode.vsComputer && _config.playerSide == Side.black;
    final s = _snapshot(flipped: saved?.flipped ?? defaultFlip);
    scheduleMicrotask(() {
      if (saved == null) _sound(GameSound.gameStart);
      if (_pos.played.isNotEmpty && !_pos.isGameOver) _startClock(_pos.turn);
      if (_engineToMove) _runEngine();
    });
    return s;
  }

  GameConfig get config => _config;
  EngineLevel get level => EngineLevel.byId(_config.level);
  bool get isTimed => _config.timeControl != null;
  AppSettings get _settings => ref.read(settingsProvider);

  bool get _engineToMove =>
      _config.mode == GameMode.vsComputer && _pos.turn != _config.playerSide && !_pos.isGameOver;

  bool get _humanCanMove => !state.isOver && !state.engineThinking && !_engineToMove;

  /// Premoves: against the computer, while it's the computer's turn.
  bool get _premoveMode =>
      _config.mode == GameMode.vsComputer && !state.isOver && _pos.turn != _config.playerSide;

  /// Whether [side]'s pieces may be picked up right now (to move or to premove).
  bool canMoveSide(Side side) =>
      (_humanCanMove && side == _pos.turn) || (_premoveMode && side == _config.playerSide);

  // --- Input --------------------------------------------------------------

  void tapSquare(String square) {
    if (_premoveMode) {
      _tapPremove(square);
      return;
    }
    if (!_humanCanMove) return;
    final sel = state.selected;
    if (sel != null && state.targets.contains(square)) return; // the board calls playMove
    final piece = _pos.pieceAt(square);
    if (piece != null && piece.side == _pos.turn) {
      if (sel == square) {
        state = state.copyWith(clearSelection: true);
      } else {
        state = state.copyWith(
          selected: square,
          targets: _pos.legalMoves(from: square).map((m) => m.to).toSet(),
        );
      }
    } else {
      state = state.copyWith(clearSelection: true);
    }
  }

  void _tapPremove(String square) {
    final piece = _pos.pieceAt(square);
    if (piece != null && piece.side == _config.playerSide && state.selected != square) {
      state = state.copyWith(selected: square, targets: ChessPosition.reachable(piece, square), clearPremove: true);
    } else {
      state = state.copyWith(clearSelection: true, clearPremove: true);
    }
  }

  /// Promotion picker only for real moves; premoves auto-queen.
  bool needsPromotion(String from, String to) => !_premoveMode && _pos.isPromotion(from, to);

  /// Human move. Returns false if illegal.
  bool playMove(String from, String to, {String? promotion}) {
    if (_premoveMode) {
      final p = _pos.pieceAt(from);
      final lastRank = _config.playerSide == Side.white ? '8' : '1';
      final promo = p?.kind == PieceKind.pawn && to[1] == lastRank ? 'q' : null;
      state = state.copyWith(clearSelection: true, premove: ChessMove(from, to, promo));
      return true;
    }
    if (!_humanCanMove) return false;
    final mover = _pos.turn;
    final played = _pos.play(ChessMove(from, to, promotion));
    if (played == null) return false;
    _afterMove(played, mover);
    if (_engineToMove) unawaited(_runEngine());
    return true;
  }

  // --- Controls -----------------------------------------------------------

  void flip() {
    state = state.copyWith(flipped: !state.flipped);
    persist();
  }

  void restart() {
    _generation++;
    lastRecordId = null;
    _pos = ChessPosition();
    _resetClocks();
    state = _snapshot(flipped: state.flipped);
    ref.read(savedGameProvider.notifier).clear();
    _sound(GameSound.gameStart);
    if (_engineToMove) unawaited(_runEngine());
  }

  /// Takes back to the human's previous turn (two plies vs computer, one in pass-and-play).
  /// Not allowed in timed games.
  void takeBack() {
    if (!canTakeBack) return;
    _generation++; // cancels a pending engine reply
    _pos.undo();
    if (_config.mode == GameMode.vsComputer && _pos.turn != _config.playerSide) _pos.undo();
    state = _snapshot(flipped: state.flipped);
    persist();
    if (_engineToMove) unawaited(_runEngine());
  }

  bool get canTakeBack =>
      !isTimed &&
      !state.isOver &&
      _pos.played.isNotEmpty &&
      !(_config.mode == GameMode.vsComputer && _pos.played.length == 1 && _config.playerSide == Side.black);

  void resign() {
    if (state.isOver) return;
    final loser = _config.mode == GameMode.vsComputer ? _config.playerSide : _pos.turn;
    _finish(GameResult(reason: EndReason.resignation, winner: loser.opposite));
  }

  /// App went to background: stop the clock and save.
  void pause() {
    if (_running != null) {
      _pausedSide = _running;
      _stopClock();
    }
    persist();
  }

  void resume() {
    final side = _pausedSide;
    _pausedSide = null;
    if (side != null && !state.isOver) _startClock(side);
  }

  /// Saves the game for "Continue game", or clears the slot if there's nothing to resume.
  void persist() {
    final store = ref.read(savedGameProvider.notifier);
    if (state.isOver || _pos.played.isEmpty) {
      store.clear();
      return;
    }
    store.save(
      SavedGame(
        config: _config,
        moves: [for (final m in _pos.played) m.move.uci],
        flipped: state.flipped,
        savedAt: DateTime.now(),
        whiteMs: isTimed ? _remainingNow(Side.white) : null,
        blackMs: isTimed ? _remainingNow(Side.black) : null,
      ),
    );
  }

  String pgn() {
    final r = state.result?.score.replaceAll('–', '-').replaceAll('½', '1/2') ?? '*';
    final engine = 'Kingside Engine (${level.name})';
    final white = _config.mode == GameMode.passAndPlay
        ? 'White'
        : (_config.playerSide == Side.white ? 'You' : engine);
    final black = _config.mode == GameMode.passAndPlay
        ? 'Black'
        : (_config.playerSide == Side.black ? 'You' : engine);
    final tc = _config.timeControl;
    return _pos.pgn(
      headers: {
        'Event': 'Casual game',
        'White': white,
        'Black': black,
        'Result': r,
        'TimeControl': tc == null ? '-' : '${tc.minutes * 60}+${tc.incrementSeconds}',
      },
    );
  }

  // --- Engine -------------------------------------------------------------

  Future<void> _runEngine() async {
    final gen = _generation;
    final engineSide = _pos.turn;
    state = state.copyWith(engineThinking: true, clearSelection: true);
    final started = DateTime.now();

    var lvl = level;
    final tc = _config.timeControl;
    if (tc != null) {
      // Don't let the engine flag itself: spend ~1/40 of its remaining time plus half the increment.
      final budget = max(150, _remainingNow(engineSide) ~/ 40 + tc.incrementMs ~/ 2);
      lvl = lvl.withTimeLimit(min(lvl.timeLimitMs, budget));
    }

    String? uci;
    try {
      uci = await findBestMove(_pos.fen, lvl);
    } catch (_) {
      uci = null;
    }
    // Small floor so instant replies don't feel jarring (skipped when short on time).
    final elapsed = DateTime.now().difference(started);
    const minThink = Duration(milliseconds: 450);
    if (elapsed < minThink && (tc == null || _remainingNow(engineSide) > 20000)) {
      await Future<void>.delayed(minThink - elapsed);
    }

    if (gen != _generation) return; // game changed (restart/undo/flag/dispose)
    final played = uci == null ? null : _pos.play(ChessMove.parse(uci));
    if (played == null) {
      state = state.copyWith(engineThinking: false);
      return;
    }
    final queued = state.premove; // _afterMove rebuilds state, so grab it first
    _afterMove(played, engineSide);
    _playPremove(queued);
  }

  void _playPremove(ChessMove? pm) {
    if (pm == null) return;
    if (state.isOver || !_humanCanMove) return;
    final mover = _pos.turn;
    final played = _pos.play(pm);
    if (played == null) return; // no longer legal: silently dropped
    _afterMove(played, mover);
    if (_engineToMove) unawaited(_runEngine());
  }

  // --- Clock --------------------------------------------------------------

  void _resetClocks({int? whiteMs, int? blackMs}) {
    _ticker?.cancel();
    _ticker = null;
    _sw
      ..stop()
      ..reset();
    _running = null;
    _pausedSide = null;
    _lowTimeWarned.clear();
    final tc = _config.timeControl;
    if (tc == null) {
      clock.value = null;
      return;
    }
    _remaining[Side.white] = whiteMs ?? tc.initialMs;
    _remaining[Side.black] = blackMs ?? tc.initialMs;
    _publishClock();
  }

  int _remainingNow(Side side) {
    final base = _remaining[side] ?? 0;
    return side == _running ? base - _sw.elapsedMilliseconds : base;
  }

  void _startClock(Side side) {
    if (!isTimed) return;
    _running = side;
    _sw
      ..reset()
      ..start();
    _ticker ??= Timer.periodic(const Duration(milliseconds: 100), (_) => _tick());
    _publishClock();
  }

  void _stopClock() {
    final side = _running;
    if (side == null) return;
    _remaining[side] = _remainingNow(side);
    _sw.stop();
    _running = null;
    _publishClock();
  }

  void _tick() {
    final side = _running;
    if (side == null) return;
    final left = _remainingNow(side);
    if (left <= 0) {
      _remaining[side] = 0;
      _sw.stop();
      _running = null;
      _publishClock();
      _flag(side);
      return;
    }
    final humanSide = _config.mode == GameMode.passAndPlay || side == _config.playerSide;
    if (humanSide && left < 10000 && _lowTimeWarned.add(side)) _sound(GameSound.lowTime);
    _publishClock();
  }

  void _publishClock() {
    if (!isTimed) return;
    clock.value = ClockState(
      whiteMs: max(0, _remainingNow(Side.white)),
      blackMs: max(0, _remainingNow(Side.black)),
      running: _running,
    );
  }

  /// [side] ran out of time. Draw if the opponent has no mating material (bare king).
  void _flag(Side side) {
    final winner = side.opposite;
    final winnerHasMaterial = ChessPosition.allSquares.any((sq) {
      final p = _pos.pieceAt(sq);
      return p != null && p.side == winner && p.kind != PieceKind.king;
    });
    _finish(GameResult(reason: EndReason.timeout, winner: winnerHasMaterial ? winner : null));
  }

  // --- Internals ----------------------------------------------------------

  void _afterMove(PlayedMove played, Side mover) {
    if (isTimed) {
      final wasRunning = _running == mover;
      _stopClock();
      if (wasRunning) _remaining[mover] = _remainingNow(mover) + _config.timeControl!.incrementMs;
    }

    final next = _snapshot(flipped: state.flipped);
    state = next;

    if (next.isOver) {
      _onGameOver();
    } else {
      _startClock(_pos.turn);
      _sound(soundForMove(played, givesCheck: next.checkSquare != null));
      persist();
    }
    if (_settings.haptics) HapticFeedback.selectionClick();
  }

  void _finish(GameResult result) {
    _generation++;
    _stopClock();
    state = state.copyWith(clearSelection: true, engineThinking: false, result: result);
    _onGameOver();
  }

  void _onGameOver() {
    _stopClock();
    _ticker?.cancel();
    _ticker = null;
    _sound(GameSound.gameEnd);
    ref.read(savedGameProvider.notifier).clear();
    final result = state.result;
    if (lastRecordId == null && result != null && _pos.played.isNotEmpty) {
      lastRecordId = ref.read(historyProvider.notifier).add(
            config: _config,
            moves: [for (final m in _pos.played) m.move.uci],
            result: result,
          );
    }
  }

  void _sound(GameSound s) {
    if (_settings.sound) unawaited(ref.read(soundServiceProvider).play(s));
  }

  GameState _snapshot({required bool flipped}) {
    final pieces = <String, BoardPiece>{};
    for (final sq in ChessPosition.allSquares) {
      final p = _pos.pieceAt(sq);
      if (p != null) pieces[sq] = p;
    }
    final played = _pos.played;
    return GameState(
      fen: _pos.fen,
      turn: _pos.turn,
      sanMoves: [for (final m in played) m.san],
      pieces: pieces,
      lastMove: played.isEmpty ? null : played.last.move,
      checkSquare: _pos.inCheck ? _pos.kingSquare(_pos.turn) : null,
      result: _resultFor(_pos.outcome),
      flipped: flipped,
    );
  }

  GameResult? _resultFor(GameOutcome o) => switch (o) {
        GameOutcome.ongoing => null,
        GameOutcome.checkmate => GameResult(reason: EndReason.checkmate, winner: _pos.turn.opposite),
        GameOutcome.stalemate => const GameResult(reason: EndReason.stalemate),
        GameOutcome.insufficientMaterial => const GameResult(reason: EndReason.insufficientMaterial),
        GameOutcome.threefoldRepetition => const GameResult(reason: EndReason.threefold),
        GameOutcome.fiftyMoveRule => const GameResult(reason: EndReason.fiftyMove),
      };
}
