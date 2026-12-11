import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../chess/chess_position.dart';
import '../../core/storage/prefs.dart';
import '../game/time_control.dart';

enum SideChoice { white, random, black }

/// The last new-game choices, so the setup sheet and Quick Game start from them.
@immutable
class PlayPrefs {
  const PlayPrefs({this.level = 3, this.side = SideChoice.white, this.timeControl});

  final int level;
  final SideChoice side;

  /// Null = no clock.
  final TimeControl? timeControl;

  Side resolveSide() => switch (side) {
        SideChoice.white => Side.white,
        SideChoice.black => Side.black,
        SideChoice.random => DateTime.now().microsecond.isEven ? Side.white : Side.black,
      };

  Map<String, Object?> toJson() => {'level': level, 'side': side.name, 'tc': timeControl?.toJson()};

  factory PlayPrefs.fromJson(Map<String, dynamic> j) => PlayPrefs(
        level: j['level'] as int? ?? 3,
        side: SideChoice.values.firstWhere((s) => s.name == j['side'], orElse: () => SideChoice.white),
        timeControl: TimeControl.fromJson(j['tc']),
      );
}

final playPrefsProvider = NotifierProvider<PlayPrefsStore, PlayPrefs>(PlayPrefsStore.new);

class PlayPrefsStore extends Notifier<PlayPrefs> {
  static const _key = 'play.v1';

  @override
  PlayPrefs build() {
    final raw = ref.watch(sharedPrefsProvider).getString(_key);
    if (raw == null) return const PlayPrefs();
    try {
      return PlayPrefs.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const PlayPrefs();
    }
  }

  void save(PlayPrefs p) {
    state = p;
    ref.read(sharedPrefsProvider).setString(_key, jsonEncode(p.toJson()));
  }
}
