import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../chess/chess_position.dart';
import '../../chess/engine/engine_level.dart';
import '../../core/theme/tokens.dart';
import '../game/game_controller.dart';
import '../game/saved_game.dart' show savedGameProvider;

/// Arguments for the /game route.
class GameRouteArgs {
  const GameRouteArgs(this.config, {this.resume});
  final GameConfig config;
  final SavedGame? resume;
}

/// Entry point for offline play. Becomes the Play tab in Section 03.
class PlayHubScreen extends ConsumerWidget {
  const PlayHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final saved = ref.watch(savedGameProvider);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.all(KSpace.xl),
              children: [
                Row(
                  children: [
                    Expanded(child: Text('Kingside', style: t.headlineMedium)),
                    IconButton(
                      tooltip: 'Settings',
                      icon: const Icon(Icons.settings_outlined),
                      onPressed: () => context.push('/settings'),
                    ),
                  ],
                ),
                const SizedBox(height: KSpace.xs),
                Text(
                  'Play offline, no account needed.',
                  style: t.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: KSpace.xxl),
                if (saved != null) ...[
                  _ContinueCard(saved: saved),
                  const SizedBox(height: KSpace.xl),
                ],
                _ModeTile(
                  icon: Icons.memory,
                  title: 'Play Computer',
                  subtitle: 'Five levels, from beginner to expert',
                  onTap: () => _openSetup(context, GameMode.vsComputer, saved != null),
                ),
                const SizedBox(height: KSpace.md),
                _ModeTile(
                  icon: Icons.people_outline,
                  title: 'Pass & Play',
                  subtitle: 'Two players on one device',
                  onTap: () => _openSetup(context, GameMode.passAndPlay, saved != null),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openSetup(BuildContext context, GameMode mode, bool hasSaved) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _SetupSheet(mode: mode, replacesSaved: hasSaved),
    );
  }
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.saved});
  final SavedGame saved;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final c = saved.config;
    final who = c.mode == GameMode.passAndPlay
        ? 'Pass & Play'
        : 'vs ${EngineLevel.byId(c.level).name} · you play ${c.playerSide.name}';
    final tc = c.timeControl == null ? '' : ' · ${c.timeControl!.label}';
    final moveNo = (saved.moves.length + 1) ~/ 2;
    return Card(
      color: scheme.primaryContainer,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/game', extra: GameRouteArgs(c, resume: saved)),
        child: Padding(
          padding: const EdgeInsets.all(KSpace.lg),
          child: Row(
            children: [
              Icon(Icons.play_circle_fill, size: 40, color: scheme.primary),
              const SizedBox(width: KSpace.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Continue game', style: t.titleMedium?.copyWith(color: scheme.onPrimaryContainer)),
                    const SizedBox(height: KSpace.xxs),
                    Text(
                      '$who$tc · move $moveNo',
                      style: t.bodySmall?.copyWith(color: scheme.onPrimaryContainer.withValues(alpha: 0.8)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(KSpace.lg),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(KRadius.md),
                ),
                child: Icon(icon, color: scheme.onPrimaryContainer),
              ),
              const SizedBox(width: KSpace.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: KSpace.xxs),
                    Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

enum _SideChoice { white, random, black }

class _SetupSheet extends StatefulWidget {
  const _SetupSheet({required this.mode, required this.replacesSaved});
  final GameMode mode;
  final bool replacesSaved;

  @override
  State<_SetupSheet> createState() => _SetupSheetState();
}

class _SetupSheetState extends State<_SetupSheet> {
  int _level = 3;
  _SideChoice _side = _SideChoice.white;
  TimeControl? _time; // null = no clock

  bool get _vsComputer => widget.mode == GameMode.vsComputer;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final level = EngineLevel.byId(_level);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(KSpace.xl, 0, KSpace.xl, KSpace.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_vsComputer ? 'Play Computer' : 'Pass & Play', style: t.titleLarge),
            const SizedBox(height: KSpace.xl),
            if (_vsComputer) ...[
              Text('Difficulty', style: t.titleSmall),
              const SizedBox(height: KSpace.sm),
              Row(
                children: [
                  Expanded(child: Text(level.name, style: t.titleMedium)),
                  Text('≈ ${level.approxRating}', style: t.bodySmall),
                ],
              ),
              Slider(
                value: _level.toDouble(),
                min: 1,
                max: EngineLevel.all.length.toDouble(),
                divisions: EngineLevel.all.length - 1,
                label: level.name,
                onChanged: (v) => setState(() => _level = v.round()),
              ),
              const SizedBox(height: KSpace.md),
              Text('Play as', style: t.titleSmall),
              const SizedBox(height: KSpace.sm),
              SegmentedButton<_SideChoice>(
                segments: const [
                  ButtonSegment(value: _SideChoice.white, label: Text('White')),
                  ButtonSegment(value: _SideChoice.random, label: Text('Random')),
                  ButtonSegment(value: _SideChoice.black, label: Text('Black')),
                ],
                selected: {_side},
                onSelectionChanged: (v) => setState(() => _side = v.first),
              ),
              const SizedBox(height: KSpace.xl),
            ],
            Text('Time control', style: t.titleSmall),
            const SizedBox(height: KSpace.sm),
            Wrap(
              spacing: KSpace.sm,
              runSpacing: KSpace.sm,
              children: [
                ChoiceChip(
                  label: const Text('No clock'),
                  selected: _time == null,
                  onSelected: (_) => setState(() => _time = null),
                ),
                for (final tc in TimeControl.presets)
                  ChoiceChip(
                    label: Text(tc.label),
                    tooltip: tc.category,
                    selected: _time == tc,
                    onSelected: (_) => setState(() => _time = tc),
                  ),
              ],
            ),
            if (_time != null) ...[
              const SizedBox(height: KSpace.xs),
              Text('${_time!.category} · take-backs are off in timed games', style: t.bodySmall),
            ],
            if (widget.replacesSaved) ...[
              const SizedBox(height: KSpace.lg),
              Text('Starting a new game replaces your unfinished one.', style: t.bodySmall),
            ],
            const SizedBox(height: KSpace.xl),
            FilledButton(onPressed: _start, child: const Text('Start game')),
          ],
        ),
      ),
    );
  }

  void _start() {
    final side = switch (_side) {
      _SideChoice.white => Side.white,
      _SideChoice.black => Side.black,
      _SideChoice.random => DateTime.now().microsecond.isEven ? Side.white : Side.black,
    };
    final config = GameConfig(mode: widget.mode, playerSide: side, level: _level, timeControl: _time);
    final router = GoRouter.of(context); // grab before the sheet unmounts
    Navigator.pop(context);
    router.push('/game', extra: GameRouteArgs(config));
  }
}
