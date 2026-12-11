import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum GameSound { move, capture, check, gameEnd, lowTime }

/// Short UI sounds. Original sounds synthesised for Kingside (assets/sounds).
class SoundService {
  SoundService();

  /// No-op implementation for tests.
  factory SoundService.silent() = _SilentSoundService;

  final Map<GameSound, Future<AudioPool>> _pools = {};

  static const _files = {
    GameSound.move: 'sounds/move.wav',
    GameSound.capture: 'sounds/capture.wav',
    GameSound.check: 'sounds/check.wav',
    GameSound.gameEnd: 'sounds/game_end.wav',
    GameSound.lowTime: 'sounds/low_time.wav',
  };

  /// Mix with other audio instead of taking focus, so a move sound
  /// doesn't pause the user's music or podcast.
  static final _context = AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build();

  Future<void> play(GameSound sound) async {
    try {
      final pool = await _pools.putIfAbsent(
        sound,
        () => AudioPool.create(
          source: AssetSource(_files[sound]!),
          maxPlayers: 3,
          audioContext: _context,
        ),
      );
      await pool.start(volume: 0.8);
    } catch (_) {
      // Sound is never worth crashing a game over.
      _pools.remove(sound);
    }
  }

  Future<void> dispose() async {
    for (final p in _pools.values) {
      try {
        await (await p).dispose();
      } catch (_) {}
    }
    _pools.clear();
  }
}

class _SilentSoundService extends SoundService {
  _SilentSoundService();

  @override
  Future<void> play(GameSound sound) async {}
}

final soundServiceProvider = Provider<SoundService>((ref) {
  final s = SoundService();
  ref.onDispose(s.dispose);
  return s;
});
