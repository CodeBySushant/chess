import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/prefs.dart';

/// What the player has finished in Learn, plus saved (bookmarked) items.
/// Item ids are unique across lessons, openings and endgames.
@immutable
class LearnProgress {
  const LearnProgress({
    this.lessonsDone = const {},
    this.openingReps = const {},
    this.endgamesSolved = const {},
    this.saved = const [],
  });

  final Set<String> lessonsDone;

  /// Opening id -> times the full line was played without help.
  final Map<String, int> openingReps;
  final Set<String> endgamesSolved;

  /// Bookmarked item ids, most recent first.
  final List<String> saved;

  bool isSaved(String id) => saved.contains(id);

  LearnProgress copyWith({
    Set<String>? lessonsDone,
    Map<String, int>? openingReps,
    Set<String>? endgamesSolved,
    List<String>? saved,
  }) =>
      LearnProgress(
        lessonsDone: lessonsDone ?? this.lessonsDone,
        openingReps: openingReps ?? this.openingReps,
        endgamesSolved: endgamesSolved ?? this.endgamesSolved,
        saved: saved ?? this.saved,
      );

  Map<String, Object> toJson() => {
        'lessonsDone': lessonsDone.toList(),
        'openingReps': openingReps,
        'endgamesSolved': endgamesSolved.toList(),
        'saved': saved,
      };

  factory LearnProgress.fromJson(Map<String, dynamic> j) => LearnProgress(
        lessonsDone: ((j['lessonsDone'] as List?) ?? const []).cast<String>().toSet(),
        openingReps: ((j['openingReps'] as Map?) ?? const {}).map((k, v) => MapEntry(k as String, v as int)),
        endgamesSolved: ((j['endgamesSolved'] as List?) ?? const []).cast<String>().toSet(),
        saved: ((j['saved'] as List?) ?? const []).cast<String>(),
      );
}

final learnProgressProvider = NotifierProvider<LearnProgressStore, LearnProgress>(LearnProgressStore.new);

class LearnProgressStore extends Notifier<LearnProgress> {
  static const _key = 'learn.v1';

  @override
  LearnProgress build() {
    final raw = ref.watch(sharedPrefsProvider).getString(_key);
    if (raw == null) return const LearnProgress();
    try {
      return LearnProgress.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const LearnProgress();
    }
  }

  void _set(LearnProgress p) {
    state = p;
    ref.read(sharedPrefsProvider).setString(_key, jsonEncode(p.toJson()));
  }

  void completeLesson(String id) => _set(state.copyWith(lessonsDone: {...state.lessonsDone, id}));

  void completeOpening(String id) =>
      _set(state.copyWith(openingReps: {...state.openingReps, id: (state.openingReps[id] ?? 0) + 1}));

  void solveEndgame(String id) => _set(state.copyWith(endgamesSolved: {...state.endgamesSolved, id}));

  void toggleSaved(String id) => _set(
        state.copyWith(saved: (state.isSaved(id)) ? ([...state.saved]..remove(id)) : [id, ...state.saved]),
      );
}
