import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/prefs.dart';

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Elo-style puzzle rating update. Faster K while the rating is still settling.
int updatedRating({required int player, required int puzzle, required bool success, required int attempts}) {
  final expected = 1 / (1 + pow(10, (puzzle - player) / 400));
  final k = attempts < 20 ? 40 : 20;
  final next = player + k * ((success ? 1 : 0) - expected);
  return next.round().clamp(400, 3000).toInt();
}

@immutable
class PuzzleProgress {
  const PuzzleProgress({
    this.rating = 1200,
    this.attempts = 0,
    this.solved = 0,
    this.seen = const {},
    this.lastDaily,
    this.dailyStreak = 0,
    this.bestDailyStreak = 0,
    this.rushBest = 0,
    this.dailyDays = const [],
  });

  final int rating;
  final int attempts;
  final int solved;

  /// Puzzle ids already attempted (rated mode avoids repeats).
  final Set<String> seen;

  /// Day key of the last completed daily puzzle.
  final String? lastDaily;
  final int dailyStreak;
  final int bestDailyStreak;
  final int rushBest;

  /// Day keys of recently completed daily puzzles (last 60), for the week view.
  final List<String> dailyDays;

  bool dailyDoneOn(DateTime day) => lastDaily == dayKey(day);

  /// Days with a solved daily puzzle. Also derives the days covered by the
  /// current streak, so progress saved before [dailyDays] existed still shows.
  Set<String> solvedDailyDays() {
    final days = {...dailyDays};
    final last = lastDaily == null ? null : DateTime.tryParse(lastDaily!);
    if (last != null) {
      for (var i = 0; i < min(dailyStreak, 60); i++) {
        days.add(dayKey(DateTime(last.year, last.month, last.day - i)));
      }
    }
    return days;
  }

  /// Streak still alive today (done today or yesterday), otherwise 0.
  int currentDailyStreak(DateTime today) {
    if (lastDaily == null) return 0;
    final y = today.subtract(const Duration(days: 1));
    return lastDaily == dayKey(today) || lastDaily == dayKey(y) ? dailyStreak : 0;
  }

  PuzzleProgress copyWith({
    int? rating,
    int? attempts,
    int? solved,
    Set<String>? seen,
    String? lastDaily,
    int? dailyStreak,
    int? bestDailyStreak,
    int? rushBest,
    List<String>? dailyDays,
  }) =>
      PuzzleProgress(
        rating: rating ?? this.rating,
        attempts: attempts ?? this.attempts,
        solved: solved ?? this.solved,
        seen: seen ?? this.seen,
        lastDaily: lastDaily ?? this.lastDaily,
        dailyStreak: dailyStreak ?? this.dailyStreak,
        bestDailyStreak: bestDailyStreak ?? this.bestDailyStreak,
        rushBest: rushBest ?? this.rushBest,
        dailyDays: dailyDays ?? this.dailyDays,
      );

  Map<String, Object?> toJson() => {
        'rating': rating,
        'attempts': attempts,
        'solved': solved,
        'seen': seen.toList(),
        'lastDaily': lastDaily,
        'dailyStreak': dailyStreak,
        'bestDailyStreak': bestDailyStreak,
        'rushBest': rushBest,
        'dailyDays': dailyDays,
      };

  factory PuzzleProgress.fromJson(Map<String, dynamic> j) => PuzzleProgress(
        rating: j['rating'] as int? ?? 1200,
        attempts: j['attempts'] as int? ?? 0,
        solved: j['solved'] as int? ?? 0,
        seen: ((j['seen'] as List?) ?? const []).cast<String>().toSet(),
        lastDaily: j['lastDaily'] as String?,
        dailyStreak: j['dailyStreak'] as int? ?? 0,
        bestDailyStreak: j['bestDailyStreak'] as int? ?? 0,
        rushBest: j['rushBest'] as int? ?? 0,
        dailyDays: ((j['dailyDays'] as List?) ?? const []).cast<String>(),
      );
}

final puzzleProgressProvider = NotifierProvider<PuzzleProgressStore, PuzzleProgress>(PuzzleProgressStore.new);

class PuzzleProgressStore extends Notifier<PuzzleProgress> {
  static const _key = 'puzzles.v1';
  static const _maxSeen = 5000;

  @override
  PuzzleProgress build() {
    final raw = ref.watch(sharedPrefsProvider).getString(_key);
    if (raw == null) return const PuzzleProgress();
    try {
      return PuzzleProgress.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const PuzzleProgress();
    }
  }

  /// Records a rated attempt and returns the rating change.
  int recordRated({required String id, required int puzzleRating, required bool success}) {
    final s = state;
    final next = updatedRating(player: s.rating, puzzle: puzzleRating, success: success, attempts: s.attempts);
    var seen = {...s.seen, id};
    if (seen.length > _maxSeen) seen = seen.skip(seen.length - _maxSeen).toSet();
    _set(
      s.copyWith(
        rating: next,
        attempts: s.attempts + 1,
        solved: s.solved + (success ? 1 : 0),
        seen: seen,
      ),
    );
    return next - s.rating;
  }

  /// Marks today's daily puzzle complete and extends the streak.
  void recordDaily(DateTime today) {
    final s = state;
    final key = dayKey(today);
    if (s.lastDaily == key) return;
    final yesterday = dayKey(today.subtract(const Duration(days: 1)));
    final streak = s.lastDaily == yesterday ? s.dailyStreak + 1 : 1;
    final days = [...s.dailyDays, key];
    _set(
      s.copyWith(
        lastDaily: key,
        dailyStreak: streak,
        bestDailyStreak: max(streak, s.bestDailyStreak),
        dailyDays: days.length > 60 ? days.sublist(days.length - 60) : days,
      ),
    );
  }

  /// Returns true if [score] is a new best.
  bool recordRush(int score) {
    if (score <= state.rushBest) return false;
    _set(state.copyWith(rushBest: score));
    return true;
  }

  void _set(PuzzleProgress p) {
    state = p;
    ref.read(sharedPrefsProvider).setString(_key, jsonEncode(p.toJson()));
  }
}
