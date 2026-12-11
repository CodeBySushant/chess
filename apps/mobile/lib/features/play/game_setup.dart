import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../chess/chess_position.dart';
import '../../chess/engine/engine_level.dart';
import '../../core/theme/tokens.dart';
import '../game/game_controller.dart';

/// Arguments for the /game route.
class GameRouteArgs {
  const GameRouteArgs(this.config, {this.resume});
  final GameConfig config;
  final SavedGame? resume;
}

/// Opens the new-game sheet for [mode].
void showGameSetup(BuildContext context, GameMode mode, {bool replacesSaved = false}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _SetupSheet(mode: mode, replacesSaved: replacesSaved),
  );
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
