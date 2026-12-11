import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../chess/engine/engine_level.dart';
import '../../core/theme/tokens.dart';
import '../../core/util/format.dart';
import '../game/saved_game.dart';
import '../history/game_record.dart';
import '../history/player_stats.dart';
import '../play/game_setup.dart';
import '../puzzles/puzzle_progress.dart';
import '../settings/settings_controller.dart';

const _cardRadius = 18.0;

/// Gold that stays readable: bright on dark backgrounds, deeper on light ones.
Color _accent(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark ? KColors.goldLight : const Color(0xFF9A6B1F);

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedGameProvider);
    final history = ref.watch(historyProvider);
    final name = ref.watch(settingsProvider.select((s) => s.playerName.trim()));
    final recent = history.take(3).toList();
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: Stack(
        children: [
          const _HeroBackdrop(),
          SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  children: [
                    const _Header(),
                    const SizedBox(height: 36),
                    Text(
                      name.isEmpty ? '${greeting()} 👋' : '${greeting()},\n$name 👋',
                      style: t.headlineLarge?.copyWith(fontWeight: FontWeight.w700, height: 1.15, letterSpacing: -0.5),
                    ),
                    const SizedBox(height: KSpace.sm),
                    Text(
                      'Ready for your next move?',
                      style: t.titleMedium?.copyWith(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w400),
                    ),
                    const SizedBox(height: 40),
                    if (saved != null) ...[
                      _ContinueBanner(saved: saved),
                      const SizedBox(height: KSpace.md),
                    ],
                    _PlayCards(hasSaved: saved != null),
                    const SizedBox(height: KSpace.lg),
                    const _DailyPuzzleStreakCard(),
                    const SizedBox(height: 28),
                    Row(
                      children: [
                        Expanded(child: Text('Recent Games', style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
                        if (history.isNotEmpty)
                          TextButton(
                            onPressed: () => context.push('/history'),
                            style: TextButton.styleFrom(foregroundColor: scheme.onSurfaceVariant),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [Text('View All'), SizedBox(width: 4), Icon(Icons.arrow_forward, size: 18)],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: KSpace.sm),
                    if (recent.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: KSpace.md),
                        child: Text('Your finished games will show up here.', style: t.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                      )
                    else
                      for (final g in recent) ...[
                        _RecentGameTile(game: g),
                        const SizedBox(height: 10),
                      ],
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

/// The photo sits top-right and fades into the background on the left and bottom.
class _HeroBackdrop extends StatelessWidget {
  const _HeroBackdrop();

  @override
  Widget build(BuildContext context) {
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final width = MediaQuery.sizeOf(context).width;
    final height = (width * 0.95).clamp(300.0, 460.0);
    return Positioned(
      top: 0,
      right: 0,
      left: 0,
      height: height,
      child: IgnorePointer(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/home_hero.jpg',
              fit: BoxFit.cover,
              alignment: const Alignment(0.75, 0),
              excludeFromSemantics: true,
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [bg, bg.withValues(alpha: 0.85), bg.withValues(alpha: 0.1)],
                  stops: const [0.0, 0.42, 0.85],
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [bg.withValues(alpha: 0), bg.withValues(alpha: 0), bg],
                  stops: const [0.0, 0.6, 1.0],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Row(
      children: [
        SvgPicture.asset(
          'assets/pieces/cburnett/wN.svg',
          width: 40,
          height: 40,
          colorFilter: ColorFilter.mode(_accent(context), BlendMode.srcIn),
          semanticsLabel: 'Kingside',
        ),
        const SizedBox(width: KSpace.sm),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: 'King', style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
              TextSpan(
                text: 'side',
                style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w700, color: _accent(context)),
              ),
            ],
          ),
        ),
        const Spacer(),
        IconButton(
          tooltip: 'Notifications',
          iconSize: 28,
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            builder: (ctx) => const SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(KSpace.xl, 0, KSpace.xl, KSpace.xxl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.notifications_none, size: 40),
                    SizedBox(height: KSpace.md),
                    Text('No notifications yet'),
                    SizedBox(height: KSpace.xs),
                    Text(
                      'Challenges and tournament updates will appear here once online play arrives.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
          icon: const Icon(Icons.notifications_none_rounded),
        ),
      ],
    );
  }
}

class _ContinueBanner extends StatelessWidget {
  const _ContinueBanner({required this.saved});
  final SavedGame saved;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = saved.config;
    final who = c.mode == GameMode.passAndPlay ? 'Pass & Play' : 'vs ${EngineLevel.byId(c.level).name}';
    return _Tappable(
      onTap: () => context.push('/game', extra: GameRouteArgs(c, resume: saved)),
      color: _accent(context).withValues(alpha: 0.08),
      border: _accent(context).withValues(alpha: 0.45),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(Icons.history_toggle_off, color: _accent(context)),
            const SizedBox(width: KSpace.md),
            Expanded(
              child: Text(
                'Continue your game · $who · move ${(saved.moves.length + 1) ~/ 2}',
                style: t.titleSmall,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Icon(Icons.chevron_right, color: _accent(context)),
          ],
        ),
      ),
    );
  }
}

class _PlayCards extends StatelessWidget {
  const _PlayCards({required this.hasSaved});
  final bool hasSaved;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    const ink = Color(0xFF1B1206);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _Tappable(
              onTap: () => showGameSetup(context, GameMode.vsComputer, replacesSaved: hasSaved),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [KColors.goldLight, Color(0xFFE2B35C), KColors.goldDeep],
              ),
              shadow: KColors.gold.withValues(alpha: 0.30),
              child: _PlayCardContent(
                icon: Icons.play_arrow_rounded,
                iconColor: ink,
                iconBg: ink.withValues(alpha: 0.10),
                title: 'Play Computer',
                subtitle: 'Practice vs AI',
                titleStyle: t.titleMedium?.copyWith(color: ink, fontWeight: FontWeight.w700),
                subtitleStyle: t.bodyMedium?.copyWith(color: ink.withValues(alpha: 0.72)),
                chevronColor: ink,
              ),
            ),
          ),
          const SizedBox(width: KSpace.md),
          Expanded(
            child: _Tappable(
              onTap: () => showGameSetup(context, GameMode.passAndPlay, replacesSaved: hasSaved),
              color: scheme.surfaceContainer,
              border: scheme.outline,
              child: _PlayCardContent(
                icon: Icons.people_alt_rounded,
                iconColor: _accent(context),
                iconBg: _accent(context).withValues(alpha: 0.12),
                title: 'Pass & Play',
                subtitle: 'Play with a friend',
                titleStyle: t.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                subtitleStyle: t.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                chevronColor: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Icon badge and chevron on top, title and subtitle below, so the text
/// gets the full card width on phones.
class _PlayCardContent extends StatelessWidget {
  const _PlayCardContent({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.titleStyle,
    required this.subtitleStyle,
    required this.chevronColor,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final TextStyle? titleStyle;
  final TextStyle? subtitleStyle;
  final Color chevronColor;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
                  child: Icon(icon, size: 28, color: iconColor),
                ),
                const Spacer(),
                Icon(Icons.chevron_right_rounded, color: chevronColor),
              ],
            ),
            const SizedBox(height: 14),
            _OneLine(title, style: titleStyle),
            const SizedBox(height: 2),
            _OneLine(subtitle, style: subtitleStyle),
          ],
        ),
      );
}

/// A single line that shrinks slightly instead of cutting off with "...".
class _OneLine extends StatelessWidget {
  const _OneLine(this.text, {this.style});
  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(text, style: style, maxLines: 1),
      );
}

class _DailyPuzzleStreakCard extends ConsumerWidget {
  const _DailyPuzzleStreakCard();

  static const _labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(puzzleProgressProvider);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final streak = p.currentDailyStreak(now);
    final doneToday = p.dailyDoneOn(now);
    final solved = p.solvedDailyDays();
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final accent = _accent(context);

    final title = Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(color: accent.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
          child: Icon(Icons.extension_rounded, color: accent, size: 28),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _OneLine('Daily Puzzle', style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
              _OneLine(
                doneToday ? 'Solved today. Nice!' : "Solve today's challenge",
                style: t.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );

    final button = OutlinedButton(
      onPressed: () => context.push('/puzzles/daily'),
      style: OutlinedButton.styleFrom(
        foregroundColor: accent,
        side: BorderSide(color: accent, width: 1.5),
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: t.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(doneToday ? 'Play Again' : 'Solve Puzzle'),
          const SizedBox(width: 6),
          const Icon(Icons.arrow_forward_rounded, size: 18),
        ],
      ),
    );

    final streakLabel = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.local_fire_department_rounded, color: Color(0xFFFF7A1A), size: 22),
        const SizedBox(width: 4),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: '$streak-day', style: TextStyle(color: accent)),
              const TextSpan(text: ' streak'),
            ],
          ),
          style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );

    final week = LayoutBuilder(
      builder: (context, c) {
        final slot = c.maxWidth / 7;
        final box = (slot - 8).clamp(8.0, 36.0);
        final short = slot < 34; // single letters when space is tight
        return Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: _DayBox(
                  size: box,
                  label: short ? _labels[i][0] : _labels[i],
                  done: solved.contains(dayKey(monday.add(Duration(days: i)))),
                  isToday: i == today.weekday - 1,
                  future: i > today.weekday - 1,
                ),
              ),
          ],
        );
      },
    );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(_cardRadius),
        border: Border.all(color: scheme.outline),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          if (c.maxWidth >= 440) {
            // Tablets and wide screens: the two-column layout from the design.
            return Row(
              children: [
                Expanded(
                  flex: 10,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [title, const SizedBox(height: 16), button]),
                ),
                SizedBox(
                  width: 32,
                  child: Center(child: Container(width: 1, height: 110, color: scheme.outline)),
                ),
                Expanded(
                  flex: 13,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [streakLabel, const SizedBox(height: 14), week]),
                ),
              ],
            );
          }
          // Phones: stacked, so the week row gets the full width.
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              title,
              const SizedBox(height: 16),
              Row(
                children: [
                  streakLabel,
                  const Spacer(),
                  Text('This week', style: t.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                ],
              ),
              const SizedBox(height: 10),
              week,
              const SizedBox(height: 16),
              button,
            ],
          );
        },
      ),
    );
  }
}

class _DayBox extends StatelessWidget {
  const _DayBox({
    required this.size,
    required this.label,
    required this.done,
    required this.isToday,
    required this.future,
  });

  final double size;
  final String label;
  final bool done;
  final bool isToday;
  final bool future;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final accent = _accent(context);
    final border = isToday && !done
        ? Border.all(color: accent, width: 1.8)
        : done
            ? null
            : Border.all(color: scheme.outline.withValues(alpha: future ? 0.5 : 1), width: 1.5);
    return Semantics(
      label: '$label ${done ? 'solved' : 'not solved'}',
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: done ? const Color(0xFF34C759) : Colors.transparent,
              borderRadius: BorderRadius.circular(size * 0.26),
              border: border,
            ),
            child: done ? Icon(Icons.check_rounded, color: Colors.white, size: size * 0.66) : null,
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: t.bodySmall?.copyWith(
                fontSize: 12,
                fontWeight: isToday ? FontWeight.w700 : FontWeight.w400,
                color: isToday ? accent : scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentGameTile extends StatelessWidget {
  const _RecentGameTile({required this.game});
  final GameRecord game;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final c = game.config;
    final vsComputer = c.mode == GameMode.vsComputer;
    final level = EngineLevel.byId(c.level);
    final outcome = outcomeFor(game);

    final (String label, Color color, IconData icon) = switch (outcome) {
      Outcome.win => ('Won', const Color(0xFF2EB350), Icons.emoji_events_rounded),
      Outcome.loss => ('Lost', KColors.danger, Icons.flag_rounded),
      Outcome.draw => ('Draw', scheme.onSurfaceVariant, Icons.handshake_rounded),
      null => (
          game.result.winner == null ? 'Draw' : '${game.result.winner!.name == 'white' ? 'White' : 'Black'} won',
          scheme.onSurfaceVariant,
          game.result.winner == null ? Icons.handshake_rounded : Icons.emoji_events_rounded,
        ),
    };
    final tc = c.timeControl == null ? 'No clock' : '${c.timeControl!.minutes} min';

    return _Tappable(
      onTap: () => context.push('/history/${game.id}'),
      color: scheme.surfaceContainer,
      border: scheme.outline.withValues(alpha: 0.7),
      radius: 16,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: vsComputer
                      ? const [Color(0xFF2B3442), Color(0xFF151A22)]
                      : const [Color(0xFF3A2E1C), Color(0xFF1C160D)],
                ),
              ),
              child: Icon(vsComputer ? Icons.memory_rounded : Icons.people_alt_rounded, color: KColors.goldLight),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: vsComputer ? level.name : 'Pass & Play'),
                        if (vsComputer)
                          TextSpan(
                            text: '  ${level.approxRating}',
                            style: TextStyle(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w400),
                          ),
                      ],
                    ),
                    style: t.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$tc · ${timeAgo(game.endedAt)}',
                    style: t.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 16, color: color),
                  const SizedBox(width: 4),
                  Text(label, style: t.labelLarge?.copyWith(color: color, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

/// Rounded, inked surface used by the Home cards.
class _Tappable extends StatelessWidget {
  const _Tappable({
    required this.onTap,
    required this.child,
    this.color,
    this.gradient,
    this.border,
    this.shadow,
    this.radius = _cardRadius,
  });

  final VoidCallback onTap;
  final Widget child;
  final Color? color;
  final Gradient? gradient;
  final Color? border;
  final Color? shadow;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        color: gradient == null ? color : null,
        gradient: gradient,
        border: border == null ? null : Border.all(color: border!),
        boxShadow: shadow == null ? null : [BoxShadow(color: shadow!, blurRadius: 18, offset: const Offset(0, 6))],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(borderRadius: r, onTap: onTap, child: child),
      ),
    );
  }
}
