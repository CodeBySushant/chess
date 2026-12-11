import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/tokens.dart';
import '../game/saved_game.dart';
import 'game_record.dart';
import 'game_record_tile.dart';
import 'player_stats.dart';

enum _Filter { all, computer, passAndPlay, wins, losses }

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  _Filter _filter = _Filter.all;

  bool _matches(GameRecord g) => switch (_filter) {
        _Filter.all => true,
        _Filter.computer => g.config.mode == GameMode.vsComputer,
        _Filter.passAndPlay => g.config.mode == GameMode.passAndPlay,
        _Filter.wins => outcomeFor(g) == Outcome.win,
        _Filter.losses => outcomeFor(g) == Outcome.loss,
      };

  void _delete(GameRecord g) {
    final store = ref.read(historyProvider.notifier);
    store.delete(g.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Game deleted'),
          action: SnackBarAction(label: 'Undo', onPressed: () => store.restore(g)),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(historyProvider);
    final games = all.where(_matches).toList();
    const labels = {
      _Filter.all: 'All',
      _Filter.computer: 'vs Computer',
      _Filter.passAndPlay: 'Pass & Play',
      _Filter.wins: 'Wins',
      _Filter.losses: 'Losses',
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Game history')),
      body: SafeArea(
        top: false,
        child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            children: [
              SizedBox(
                height: 52,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: KSpace.lg, vertical: KSpace.sm),
                  children: [
                    for (final f in _Filter.values)
                      Padding(
                        padding: const EdgeInsets.only(right: KSpace.sm),
                        child: ChoiceChip(
                          label: Text(labels[f]!),
                          selected: _filter == f,
                          onSelected: (_) => setState(() => _filter = f),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: games.isEmpty
                    ? _Empty(hasAny: all.isNotEmpty)
                    : ListView.separated(
                        itemCount: games.length,
                        separatorBuilder: (context, index) => const Divider(indent: 72),
                        itemBuilder: (context, i) {
                          final g = games[i];
                          return Dismissible(
                            key: ValueKey(g.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              color: Theme.of(context).colorScheme.error,
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: KSpace.xl),
                              child: const Icon(Icons.delete_outline, color: Colors.white),
                            ),
                            onDismissed: (_) => _delete(g),
                            child: GameRecordTile(game: g),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.hasAny});
  final bool hasAny;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(KSpace.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.history, size: 48, color: Theme.of(context).colorScheme.onSurfaceVariant),
            const SizedBox(height: KSpace.md),
            Text(hasAny ? 'No games match this filter' : 'No finished games yet', style: t.titleMedium),
            const SizedBox(height: KSpace.xs),
            Text(
              hasAny ? 'Try another filter.' : 'Games you finish are saved here so you can replay and review them.',
              style: t.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
