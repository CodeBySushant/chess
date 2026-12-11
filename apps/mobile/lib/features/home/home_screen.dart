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
          colorFilter: const ColorFilter.mode(KColors.goldLight, BlendMode.srcIn),
          semanticsLabel: 'Kingside',
        ),
        const SizedBox(width: KSpace.sm),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: 'King', style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
              TextSpan(
                text: 'side',
                style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w700, color: KColors.goldLight),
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
      color: KColors.goldLight.withValues(alpha: 0.08),
      border: KColors.goldLight.withValues(alpha: 0.45),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            const Icon(Icons.history_toggle_off, color: KColors.goldLight),
            const SizedBox(width: KSpace.md),
            Expanded(
              child: Text(
                'Continue your game · $who · move ${(saved.moves.length + 1) ~/ 2}',
                style: t.titleSmall,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(Icons.chevron_right, color: KColors.goldLight),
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
    const dark = Color(0xFF1B1206);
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
              shadow: KColors.gold.withValues(alpha: 0.35),
              child: _PlayCardContent(
                icon: Icons.play_arrow_rounded,
                iconColor: dark,
                title: 'Play Computer',
                subtitle: 'Practice vs AI',
                titleStyle: t.titleMedium?.copyWith(color: dark, fontWeight: FontWeight.w700),
                subtitleStyle: t.bodyMedium?.copyWith(color: dark.withValues(alpha: 0.75)),
                chevronColor: dark,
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
                iconColor: scheme.onSurface,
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

class _PlayCardContent extends StatelessWidget {
  const _PlayCardContent({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.titleStyle,
    required this.subtitleStyle,
    required this.chevronColor,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final TextStyle? titleStyle;
  final TextStyle? subtitleStyle;
  final Color chevronColor;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 18, 8, 18),
        child: Row(
          children: [
            Icon(icon, size: 34, color: iconColor),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(title, style: titleStyle, maxLines: 1),
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: subtitleStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: chevronColor),
          ],
        ),
      );
}

class _DailyPuzzleStreakCard extends ConsumerWidget {
  const _DailyPuzzleStreakCard();

  static const _labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(puzzleProgressProvider);
    final now = DateTime.now();
    final streak = p.currentDailyStreak(now);
    final doneToday = p.dailyDoneOn(now);
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    final monday = DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
    final solved = p.dailyDays.toSet();

    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const Icon(Icons.extension_rounded, color: KColors.goldLight, size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Daily Puzzle', style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                    Text(
                      doneToday ? 'Solved today. Nice!' : "Solve today's challenge",
                      style: t.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: KSpace.lg),
        OutlinedButton(
          onPressed: () => context.push('/puzzles/daily'),
          style: OutlinedButton.styleFrom(
            foregroundColor: KColors.goldLight,
            side: const BorderSide(color: KColors.goldLight, width: 1.5),
            minimumSize: const Size(0, 46),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            textStyle: t.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(doneToday ? 'Play Again' : 'Solve Puzzle'),
                const SizedBox(width: 6),
                const Icon(Icons.arrow_forward, size: 18),
              ],
            ),
          ),
        ),
      ],
    );

    final right = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.local_fire_department_rounded, color: Color(0xFFFF7A1A), size: 26),
            const SizedBox(width: 4),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '$streak-day', style: const TextStyle(color: KColors.goldLight)),
                  const TextSpan(text: ' streak'),
                ],
              ),
              style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
          ),
        ),
        const SizedBox(height: KSpace.md),
        LayoutBuilder(
          builder: (context, c) {
            // Boxes shrink to fit: 7 boxes and 6 gaps of 4.
            final box = ((c.maxWidth - 6 * 4) / 7).clamp(8.0, 34.0);
            return Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: _DayBox(
                      size: box,
                      label: _labels[i],
                      done: solved.contains(dayKey(monday.add(Duration(days: i)))),
                      future: monday.add(Duration(days: i)).isAfter(now),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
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
          // Side by side when there's room (as in the design), stacked on narrow phones.
          if (c.maxWidth >= 290) {
            // No IntrinsicHeight here: the day row uses a LayoutBuilder, which can't report intrinsics.
            return Row(
              children: [
                Expanded(flex: 11, child: left),
                SizedBox(
                  width: 24,
                  child: Center(child: Container(width: 1, height: 104, color: scheme.outline)),
                ),
                Expanded(flex: 12, child: right),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [left, Divider(height: 32, color: scheme.outline), right],
          );
        },
      ),
    );
  }
}

class _DayBox extends StatelessWidget {
  const _DayBox({required this.size, required this.label, required this.done, required this.future});
  final double size;
  final String label;
  final bool done;
  final bool future;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: '$label ${done ? 'solved' : 'not solved'}',
      child: Column(
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: done ? const Color(0xFF34C759) : Colors.transparent,
              borderRadius: BorderRadius.circular(size * 0.24),
              border: done ? null : Border.all(color: scheme.outline.withValues(alpha: future ? 0.6 : 1), width: 1.5),
            ),
            child: done ? Icon(Icons.check_rounded, color: Colors.white, size: size * 0.66) : null,
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: size + 4,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, maxLines: 1, style: Theme.of(context).textTheme.bodySmall),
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
      Outcome.win => ('Won', const Color(0xFF34C759), Icons.emoji_events_rounded),
      Outcome.loss => ('Lost', KColors.danger, Icons.flag_rounded),
      Outcome.draw => ('Draw', scheme.onSurface, Icons.handshake_rounded),
      null => (
          game.result.winner == null ? 'Draw' : '${game.result.winner!.name == 'white' ? 'White' : 'Black'} won',
          scheme.onSurface,
          Icons.people_alt_rounded,
        ),
    };
    final tc = c.timeControl == null ? 'No clock' : '${c.timeControl!.minutes} min';

    return _Tappable(
      onTap: () => context.push('/history/${game.id}'),
      color: scheme.surfaceContainer,
      border: scheme.outline.withValues(alpha: 0.6),
      radius: 14,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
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
            const SizedBox(width: 14),
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    vsComputer ? level.name : 'Pass & Play',
                    style: t.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    vsComputer ? '(${level.approxRating})' : '(local)',
                    style: t.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            Icon(icon, color: color == scheme.onSurface ? scheme.onSurfaceVariant : color, size: 26),
            const SizedBox(width: 10),
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: t.titleMedium?.copyWith(color: color, fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '$tc · ${timeAgo(game.endedAt)}',
                    style: t.bodySmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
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
