import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../chess/engine/engine_level.dart';
import '../../core/theme/tokens.dart';
import '../../core/util/format.dart';
import '../../core/widgets/ui_kit.dart';
import '../history/game_record.dart';
import '../history/player_stats.dart';
import '../puzzles/puzzle_progress.dart';
import '../settings/edit_name_dialog.dart';
import '../settings/settings_controller.dart';
import 'achievements.dart';
import 'trophy_badge.dart';

enum StatsPeriod {
  week('Last 7 days', 7),
  month('Last 30 days', 30),
  all('All time', null);

  const StatsPeriod(this.label, this.days);
  final String label;
  final int? days;
}

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  StatsPeriod _period = StatsPeriod.all;

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(historyProvider);
    final puzzles = ref.watch(puzzleProgressProvider);
    final achievements = ref.watch(achievementsProvider);
    final t = Theme.of(context).textTheme;

    final now = DateTime.now();
    final inPeriod = _period.days == null
        ? history
        : history.where((g) => now.difference(g.endedAt).inDays < _period.days!).toList();

    return Scaffold(
      body: Stack(
        children: [
          const HeroBackdrop(maxHeight: 380),
          SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text('Profile', style: t.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
                        ),
                        IconButton(
                          tooltip: 'Settings',
                          iconSize: 26,
                          icon: const Icon(Icons.settings_outlined),
                          onPressed: () => context.push('/settings'),
                        ),
                        IconButton(
                          tooltip: 'Notifications',
                          iconSize: 26,
                          icon: const Icon(Icons.notifications_none_rounded),
                          onPressed: () => showNotificationsSheet(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _Identity(history: history),
                    const SizedBox(height: 24),
                    _RatingsStrip(history: history, puzzles: puzzles),
                    const SizedBox(height: 14),
                    _StatsOverview(
                      stats: PlayerStats.from(inPeriod),
                      period: _period,
                      onPeriod: (p) => setState(() => _period = p),
                    ),
                    const SizedBox(height: 14),
                    _LinkGrid(history: history, puzzles: puzzles, achievements: achievements),
                    const SizedBox(height: 14),
                    _Trophies(achievements: achievements),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Identity ────────────────────────────────────────────────────────────────

class _Identity extends ConsumerWidget {
  const _Identity({required this.history});
  final List<GameRecord> history;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final ctrl = ref.read(settingsProvider.notifier);
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final accent = accentGold(context);
    final name = settings.playerName.trim();

    // Strongest bot beaten, for the badge under the name.
    EngineLevel? bestWin;
    for (final g in history) {
      if (outcomeFor(g) != Outcome.win) continue;
      final l = EngineLevel.byId(g.config.level);
      if (bestWin == null || l.id > bestWin.id) bestWin = l;
    }
    final since = history.isEmpty ? null : history.last.endedAt; // history is newest first

    return Row(
      children: [
        _Avatar(
          piece: settings.avatar,
          onTap: () => _pickAvatar(context, ctrl, settings.avatar),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => editPlayerName(context, ctrl, settings.playerName),
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        name.isEmpty ? 'Guest' : name,
                        style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(Icons.edit_rounded, size: 16, color: scheme.onSurfaceVariant),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                since == null ? 'Offline player · on this phone' : 'Playing since ${monthYear(since)}',
                style: t.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(KRadius.pill),
                  border: Border.all(color: accent.withValues(alpha: 0.7)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      bestWin == null ? Icons.auto_awesome_rounded : Icons.workspace_premium_rounded,
                      size: 18,
                      color: accent,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        bestWin == null ? 'New challenger' : 'Beat ${bestWin.name} bot',
                        style: t.labelLarge?.copyWith(color: accent, fontWeight: FontWeight.w700),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

const _avatarPieces = ['wN', 'wK', 'wQ', 'wR', 'wB', 'wP', 'bN', 'bK', 'bQ', 'bR', 'bB', 'bP'];

Future<void> _pickAvatar(BuildContext context, SettingsController ctrl, String current) async {
  final picked = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Choose your piece', style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: 14),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final p in _avatarPieces)
                  _Avatar(piece: p, size: 64, selected: p == current, onTap: () => Navigator.pop(ctx, p)),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  if (picked != null) ctrl.update((s) => s.copyWith(avatar: picked));
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.piece, required this.onTap, this.size = 96, this.selected = false});

  final String piece;
  final VoidCallback onTap;
  final double size;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final accent = accentGold(context);
    final big = size >= 80;
    final valid = _avatarPieces.contains(piece) ? piece : 'wN';
    return Semantics(
      button: true,
      label: big ? 'Change profile piece' : 'Piece $valid',
      child: GestureDetector(
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: size,
              height: size,
              padding: EdgeInsets.all(size * 0.14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(size * 0.24),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF3A3122), Color(0xFF15120D)],
                ),
                border: Border.all(color: selected || big ? accent : Colors.transparent, width: big ? 2.5 : 2),
                boxShadow: big ? [BoxShadow(color: accent.withValues(alpha: 0.25), blurRadius: 18)] : null,
              ),
              child: SvgPicture.asset('assets/pieces/cburnett/$valid.svg'),
            ),
            if (big)
              Positioned(
                right: -6,
                bottom: -6,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: const Color(0xFF15120D),
                    shape: BoxShape.circle,
                    border: Border.all(color: accent, width: 2),
                  ),
                  child: Icon(Icons.edit_rounded, size: 16, color: accent),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Ratings strip ───────────────────────────────────────────────────────────

class _RatingsStrip extends StatelessWidget {
  const _RatingsStrip({required this.history, required this.puzzles});
  final List<GameRecord> history;
  final PuzzleProgress puzzles;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    var bestWin = 0;
    for (final g in history) {
      if (outcomeFor(g) == Outcome.win) bestWin = math.max(bestWin, EngineLevel.byId(g.config.level).approxRating);
    }
    final cells = [
      _Cell(Icons.extension_rounded, const Color(0xFFA889FF), '${puzzles.rating}', 'Puzzles'),
      _Cell(Icons.bolt_rounded, const Color(0xFFF5C542), bestWin == 0 ? '–' : '$bestWin', 'Best win'),
      _Cell(Icons.timer_rounded, const Color(0xFF4CD27A), '${puzzles.rushBest}', 'Rush best'),
      _Cell(Icons.local_fire_department_rounded, const Color(0xFFFF7A1A), '${puzzles.bestDailyStreak}', 'Best streak'),
    ];
    return Panel(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
      child: Row(
        children: [
          for (var i = 0; i < cells.length; i++) ...[
            if (i > 0) Container(width: 1, height: 52, color: scheme.outline),
            Expanded(child: cells[i]),
          ],
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell(this.icon, this.color, this.value, this.label);
  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Semantics(
      label: '$label $value',
      excludeSemantics: true,
      child: Column(
        children: [
          Icon(icon, color: color, size: 26),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, style: t.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ),
        ],
      ),
    );
  }
}

// ── Stats overview ──────────────────────────────────────────────────────────

class _StatsOverview extends StatelessWidget {
  const _StatsOverview({required this.stats, required this.period, required this.onPeriod});
  final PlayerStats stats;
  final StatsPeriod period;
  final ValueChanged<StatsPeriod> onPeriod;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final r = stats.vsComputer;
    final winRate = r.games == 0 ? null : r.wins / r.games;

    final numbers = [
      _Num(Icons.sports_esports_rounded, scheme.onSurfaceVariant, r.games, 'Games'),
      _Num(Icons.emoji_events_rounded, const Color(0xFFF5B83D), r.wins, 'Wins'),
      _Num(Icons.handshake_rounded, scheme.onSurfaceVariant, r.draws, 'Draws'),
      _Num(Icons.flag_rounded, KColors.danger, r.losses, 'Losses'),
    ];

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Stats Overview', style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
              PopupMenuButton<StatsPeriod>(
                initialValue: period,
                onSelected: onPeriod,
                tooltip: 'Time range',
                itemBuilder: (_) => [for (final p in StatsPeriod.values) PopupMenuItem(value: p, child: Text(p.label))],
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(period.label, style: t.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                      Icon(Icons.keyboard_arrow_down_rounded, color: scheme.onSurfaceVariant),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Text('vs computer', style: t.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, c) {
              final ring = _WinRing(rate: winRate, size: c.maxWidth >= 480 ? 120 : 104);
              if (c.maxWidth >= 480) {
                return Row(
                  children: [
                    ring,
                    const SizedBox(width: 16),
                    for (final n in numbers) Expanded(child: n),
                  ],
                );
              }
              return Row(
                children: [
                  ring,
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      children: [
                        Row(children: [Expanded(child: numbers[0]), Expanded(child: numbers[1])]),
                        const SizedBox(height: 14),
                        Row(children: [Expanded(child: numbers[2]), Expanded(child: numbers[3])]),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Num extends StatelessWidget {
  const _Num(this.icon, this.color, this.value, this.label);
  final IconData icon;
  final Color color;
  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Semantics(
      label: '$value $label',
      excludeSemantics: true,
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 4),
          Text('$value', style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, style: t.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ),
        ],
      ),
    );
  }
}

class _WinRing extends StatelessWidget {
  const _WinRing({required this.rate, required this.size});

  /// 0..1, or null with no games.
  final double? rate;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: rate == null ? 'No games yet' : 'Win rate ${(rate! * 100).round()} percent',
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: rate ?? 0),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _RingPainter(value: v, track: scheme.outline, color: const Color(0xFF34C759)),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    rate == null ? '–' : '${(v * 100).round()}%',
                    style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text('Win rate', style: t.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.value, required this.track, required this.color});
  final double value;
  final Color track;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 9.0;
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(stroke / 2);
    canvas.drawArc(
      arcRect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = track,
    );
    if (value > 0) {
      canvas.drawArc(
        arcRect,
        -math.pi / 2,
        math.pi * 2 * value,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.track != track;
}

// ── Links ───────────────────────────────────────────────────────────────────

class _LinkGrid extends StatelessWidget {
  const _LinkGrid({required this.history, required this.puzzles, required this.achievements});
  final List<GameRecord> history;
  final PuzzleProgress puzzles;
  final List<AchievementStatus> achievements;

  @override
  Widget build(BuildContext context) {
    final earned = achievements.where((a) => a.earned).length;
    final tiles = [
      _LinkTile(
        icon: Icons.bar_chart_rounded,
        title: 'Game History',
        subtitle: '${history.length} ${history.length == 1 ? 'game' : 'games'} saved',
        onTap: () => context.push('/history'),
      ),
      _LinkTile(
        icon: Icons.extension_rounded,
        title: 'Puzzles',
        subtitle: '${puzzles.solved} solved',
        onTap: () => context.go('/learn'),
      ),
      _LinkTile(
        icon: Icons.star_rounded,
        title: 'Achievements',
        subtitle: '$earned of ${achievements.length} unlocked',
        onTap: () => context.push('/achievements'),
      ),
      _LinkTile(
        icon: Icons.tune_rounded,
        title: 'Settings',
        subtitle: 'Theme, board, sound',
        onTap: () => context.push('/settings'),
      ),
    ];
    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [Expanded(child: tiles[0]), const SizedBox(width: 12), Expanded(child: tiles[1])],
          ),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [Expanded(child: tiles[2]), const SizedBox(width: 12), Expanded(child: tiles[3])],
          ),
        ),
      ],
    );
  }
}

class _LinkTile extends StatelessWidget {
  const _LinkTile({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final accent = accentGold(context);
    return Tappable(
      onTap: onTap,
      color: scheme.surfaceContainer,
      border: scheme.outline,
      radius: 16,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: accent, size: 28),
                const Spacer(),
                Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
              ],
            ),
            const SizedBox(height: 10),
            OneLine(title, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: t.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Trophies ────────────────────────────────────────────────────────────────

class _Trophies extends StatelessWidget {
  const _Trophies({required this.achievements});
  final List<AchievementStatus> achievements;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final shown = achievements.take(5).toList(); // earned ones come first
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Trophies', style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
              TextButton(
                onPressed: () => context.push('/achievements'),
                style: TextButton.styleFrom(foregroundColor: scheme.onSurfaceVariant),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [Text('View All'), SizedBox(width: 4), Icon(Icons.arrow_forward, size: 18)],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, c) {
              final size = ((c.maxWidth - 4 * 8) / 5).clamp(36.0, 64.0);
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final s in shown)
                    GestureDetector(
                      onTap: () => context.push('/achievements'),
                      child: TrophyBadge(status: s, size: size),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
