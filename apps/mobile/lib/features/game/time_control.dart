/// A chess clock setting: base time plus increment per move.
class TimeControl {
  const TimeControl({required this.minutes, this.incrementSeconds = 0});

  final int minutes;
  final int incrementSeconds;

  int get initialMs => minutes * 60 * 1000;
  int get incrementMs => incrementSeconds * 1000;

  String get label => '$minutes | $incrementSeconds';

  String get category {
    // Estimated duration for 40 moves, the usual way of classing time controls.
    final est = minutes * 60 + 40 * incrementSeconds;
    if (est < 180) return 'Bullet';
    if (est < 480) return 'Blitz';
    if (est < 1500) return 'Rapid';
    return 'Classical';
  }

  static const presets = <TimeControl>[
    TimeControl(minutes: 1),
    TimeControl(minutes: 3),
    TimeControl(minutes: 3, incrementSeconds: 2),
    TimeControl(minutes: 5),
    TimeControl(minutes: 10),
    TimeControl(minutes: 15, incrementSeconds: 10),
    TimeControl(minutes: 30),
  ];

  Map<String, int> toJson() => {'m': minutes, 'i': incrementSeconds};

  static TimeControl? fromJson(Object? j) {
    if (j is! Map) return null;
    return TimeControl(minutes: j['m'] as int, incrementSeconds: j['i'] as int? ?? 0);
  }

  @override
  bool operator ==(Object other) =>
      other is TimeControl && other.minutes == minutes && other.incrementSeconds == incrementSeconds;

  @override
  int get hashCode => Object.hash(minutes, incrementSeconds);
}

/// mm:ss, or s.t under 10 seconds.
String formatClock(int ms) {
  if (ms <= 0) return '0:00';
  if (ms < 10000) return '${ms ~/ 1000}.${(ms % 1000) ~/ 100}';
  final totalSeconds = (ms + 999) ~/ 1000;
  final h = totalSeconds ~/ 3600;
  final m = (totalSeconds % 3600) ~/ 60;
  final s = (totalSeconds % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$s' : '$m:$s';
}
