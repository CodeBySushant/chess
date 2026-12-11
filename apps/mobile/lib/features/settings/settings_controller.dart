import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/prefs.dart';
import '../../core/theme/board_theme.dart';

@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.boardThemeId = 'emerald',
    this.sound = true,
    this.haptics = true,
    this.coordinates = true,
    this.legalHints = true,
    this.playerName = '',
    this.avatar = 'wN',
  });

  final ThemeMode themeMode;
  final String boardThemeId;
  final bool sound;
  final bool haptics;
  final bool coordinates;
  final bool legalHints;

  /// Shown in the Home greeting. Empty until the user sets it (no account yet).
  final String playerName;

  /// Piece shown as the profile picture, e.g. 'wN' or 'bQ'.
  final String avatar;

  BoardTheme get boardTheme =>
      BoardTheme.all.firstWhere((t) => t.id == boardThemeId, orElse: () => BoardTheme.emerald);

  AppSettings copyWith({
    ThemeMode? themeMode,
    String? boardThemeId,
    bool? sound,
    bool? haptics,
    bool? coordinates,
    bool? legalHints,
    String? playerName,
    String? avatar,
  }) =>
      AppSettings(
        themeMode: themeMode ?? this.themeMode,
        boardThemeId: boardThemeId ?? this.boardThemeId,
        sound: sound ?? this.sound,
        haptics: haptics ?? this.haptics,
        coordinates: coordinates ?? this.coordinates,
        legalHints: legalHints ?? this.legalHints,
        playerName: playerName ?? this.playerName,
        avatar: avatar ?? this.avatar,
      );

  Map<String, Object> toJson() => {
        'themeMode': themeMode.name,
        'boardThemeId': boardThemeId,
        'sound': sound,
        'haptics': haptics,
        'coordinates': coordinates,
        'legalHints': legalHints,
        'playerName': playerName,
        'avatar': avatar,
      };

  factory AppSettings.fromJson(Map<String, dynamic> j) {
    const d = AppSettings();
    return AppSettings(
      themeMode: ThemeMode.values.firstWhere((m) => m.name == j['themeMode'], orElse: () => d.themeMode),
      boardThemeId: j['boardThemeId'] as String? ?? d.boardThemeId,
      sound: j['sound'] as bool? ?? d.sound,
      haptics: j['haptics'] as bool? ?? d.haptics,
      coordinates: j['coordinates'] as bool? ?? d.coordinates,
      legalHints: j['legalHints'] as bool? ?? d.legalHints,
      playerName: j['playerName'] as String? ?? d.playerName,
      avatar: j['avatar'] as String? ?? d.avatar,
    );
  }
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

class SettingsController extends Notifier<AppSettings> {
  static const _key = 'settings.v1';

  @override
  AppSettings build() {
    final raw = ref.watch(sharedPrefsProvider).getString(_key);
    if (raw == null) return const AppSettings();
    try {
      return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const AppSettings(); // corrupt or old format: fall back to defaults
    }
  }

  void update(AppSettings Function(AppSettings s) change) {
    state = change(state);
    ref.read(sharedPrefsProvider).setString(_key, jsonEncode(state.toJson()));
  }
}
