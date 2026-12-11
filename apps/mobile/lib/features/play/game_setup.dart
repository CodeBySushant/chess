import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import '../../core/widgets/ui_kit.dart';
import '../game/game_controller.dart';
import 'bots.dart';
import 'play_prefs.dart';

/// Arguments for the /game route.
class GameRouteArgs {
  const GameRouteArgs(this.config, {this.resume});
  final GameConfig config;
  final SavedGame? resume;
}

/// Opens the new-game sheet for [mode], starting from the last choices
/// (or [level] when a specific bot was picked).
void showGameSetup(BuildContext context, GameMode mode, {bool replacesSaved = false, int? level}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _SetupSheet(mode: mode, replacesSaved: replacesSaved, level: level),
  );
}

class _SetupSheet extends ConsumerStatefulWidget {
  const _SetupSheet({required this.mode, required this.replacesSaved, this.level});
  final GameMode mode;
  final bool replacesSaved;
  final int? level;

  @override
  ConsumerState<_SetupSheet> createState() => _SetupSheetState();
}

class _SetupSheetState extends ConsumerState<_SetupSheet> {
  late final PlayPrefs _initial = ref.read(playPrefsProvider);
  late int _level = widget.level ?? _initial.level;
  late SideChoice _side = _initial.side;
  late TimeControl? _time = _initial.timeControl;

  bool get _vsComputer => widget.mode == GameMode.vsComputer;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final bot = Bot.byLevel(_level);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _vsComputer ? 'Play Computer' : 'Pass & Play',
              style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (!_vsComputer)
              Text('Two players, one device. The board stays facing White.', style: t.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
            if (_vsComputer) ...[
              const SizedBox(height: 16),
              const _Label('Opponent'),
              SizedBox(
                height: 92,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: Bot.all.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, i) {
                    final b = Bot.all[i];
                    final sel = b.level.id == _level;
                    return Semantics(
                      selected: sel,
                      button: true,
                      label: '${b.name}, rating ${b.rating}',
                      child: GestureDetector(
                        onTap: () => setState(() => _level = b.level.id),
                        child: Column(
                          children: [
                            BotAvatar(bot: b, size: 56, selected: sel),
                            const SizedBox(height: 6),
                            Text(
                              b.name,
                              style: t.labelMedium?.copyWith(
                                fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                                color: sel ? scheme.onSurface : scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              Panel(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(child: Text(bot.blurb, style: t.bodyMedium)),
                    const SizedBox(width: 12),
                    Text('≈ ${bot.rating}', style: t.titleMedium?.copyWith(color: accentGold(context), fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const _Label('Play as'),
              Row(
                children: [
                  for (final s in SideChoice.values) ...[
                    if (s != SideChoice.white) const SizedBox(width: 10),
                    Expanded(child: _SideTile(side: s, selected: _side == s, onTap: () => setState(() => _side = s))),
                  ],
                ],
              ),
            ],
            const SizedBox(height: 18),
            const _Label('Time control'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _TimeChip(label: 'No clock', sub: 'Relaxed', selected: _time == null, onTap: () => setState(() => _time = null)),
                for (final tc in TimeControl.presets)
                  _TimeChip(label: tc.label, sub: tc.category, selected: _time == tc, onTap: () => setState(() => _time = tc)),
              ],
            ),
            if (_time != null) ...[
              const SizedBox(height: 6),
              Text('Take-backs are off in timed games.', style: t.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
            ],
            if (widget.replacesSaved) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(Icons.info_outline_rounded, size: 18, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text('Starting a new game replaces your unfinished one.', style: t.bodySmall),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _start,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                backgroundColor: KColors.gold,
                foregroundColor: const Color(0xFF1B1206),
                textStyle: t.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Start game'),
            ),
          ],
        ),
      ),
    );
  }

  void _start() {
    final prefs = PlayPrefs(level: _level, side: _side, timeControl: _time);
    final config = GameConfig(
      mode: widget.mode,
      playerSide: prefs.resolveSide(),
      level: _level,
      timeControl: _time,
    );
    ref.read(playPrefsProvider.notifier).save(prefs);
    final router = GoRouter.of(context); // grab before the sheet unmounts
    Navigator.pop(context);
    router.push('/game', extra: GameRouteArgs(config));
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
      );
}

class _SideTile extends StatelessWidget {
  const _SideTile({required this.side, required this.selected, required this.onTap});
  final SideChoice side;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final accent = accentGold(context);
    final label = switch (side) {
      SideChoice.white => 'White',
      SideChoice.random => 'Random',
      SideChoice.black => 'Black',
    };
    return Semantics(
      selected: selected,
      button: true,
      label: 'Play as $label',
      excludeSemantics: true,
      child: Tappable(
        onTap: onTap,
        color: selected ? accent.withValues(alpha: 0.12) : scheme.surfaceContainer,
        border: selected ? accent : scheme.outline,
        radius: 14,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            children: [
              SizedBox(
                height: 36,
                child: side == SideChoice.random
                    ? Icon(Icons.shuffle_rounded, size: 30, color: selected ? accent : scheme.onSurfaceVariant)
                    : SvgPicture.asset('assets/pieces/cburnett/${side == SideChoice.white ? 'wK' : 'bK'}.svg'),
              ),
              const SizedBox(height: 6),
              Text(label, style: t.labelLarge?.copyWith(fontWeight: FontWeight.w700, color: selected ? accent : null)),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimeChip extends StatelessWidget {
  const _TimeChip({required this.label, required this.sub, required this.selected, required this.onTap});
  final String label;
  final String sub;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final accent = accentGold(context);
    return Semantics(
      selected: selected,
      button: true,
      label: '$label, $sub',
      excludeSemantics: true,
      child: SizedBox(
        width: 96,
        child: Tappable(
          onTap: onTap,
          color: selected ? accent.withValues(alpha: 0.12) : scheme.surfaceContainer,
          border: selected ? accent : scheme.outline,
          radius: 12,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              children: [
                Text(label, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: selected ? accent : null)),
                Text(sub, style: t.labelSmall?.copyWith(color: scheme.onSurfaceVariant)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
