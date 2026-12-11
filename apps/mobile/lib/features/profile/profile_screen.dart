import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../chess/engine/engine_level.dart';
import '../../core/theme/tokens.dart';
import '../history/game_record.dart';
import '../history/player_stats.dart';
import '../settings/settings_controller.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final history = ref.watch(historyProvider);
    final s = PlayerStats.from(history);
    final name = ref.watch(settingsProvider.select((x) => x.playerName.trim()));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(KSpace.lg),
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: scheme.primaryContainer,
                    child: Icon(Icons.person, size: 30, color: scheme.onPrimaryContainer),
                  ),
                  const SizedBox(width: KSpace.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name.isEmpty ? 'Guest' : name, style: t.titleLarge),
                        Text('Playing offline · stats are kept on this phone', style: t.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: KSpace.xl),
              Row(
                children: [
                  Expanded(child: _Stat(label: 'Games', value: '${s.totalGames}')),
                  const SizedBox(width: KSpace.md),
                  Expanded(child: _Stat(label: 'Win streak', value: '${s.currentWinStreak}')),
                  const SizedBox(width: KSpace.md),
                  Expanded(child: _Stat(label: 'Best streak', value: '${s.bestWinStreak}', accent: KColors.gold)),
                ],
              ),
              const SizedBox(height: KSpace.lg),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(KSpace.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('vs Computer', style: t.titleMedium),
                      const SizedBox(height: KSpace.md),
                      _WinLossBar(record: s.vsComputer),
                      const SizedBox(height: KSpace.md),
                      _RecordRow(label: 'As White', record: s.asWhite),
                      _RecordRow(label: 'As Black', record: s.asBlack),
                      if (s.byLevel.isNotEmpty) ...[
                        const Divider(height: KSpace.xl),
                        Text('By level', style: t.titleSmall),
                        const SizedBox(height: KSpace.sm),
                        for (final level in EngineLevel.all)
                          if (s.byLevel[level.id] != null) _RecordRow(label: level.name, record: s.byLevel[level.id]!),
                      ],
                      if (s.passAndPlayGames > 0) ...[
                        const Divider(height: KSpace.xl),
                        Text('Pass & Play games: ${s.passAndPlayGames}', style: t.bodyMedium),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: KSpace.lg),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.history),
                      title: const Text('Game history'),
                      subtitle: Text('${history.length} saved ${history.length == 1 ? 'game' : 'games'}'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/history'),
                    ),
                    const Divider(indent: 56),
                    ListTile(
                      leading: const Icon(Icons.settings_outlined),
                      title: const Text('Settings'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/settings'),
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

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.accent});
  final String label;
  final String value;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: KSpace.lg, horizontal: KSpace.sm),
        child: Column(
          children: [
            Text(value, style: t.headlineMedium?.copyWith(color: accent)),
            const SizedBox(height: KSpace.xxs),
            Text(label, style: t.bodySmall, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _RecordRow extends StatelessWidget {
  const _RecordRow({required this.label, required this.record});
  final String label;
  final WinLoss record;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pct = record.scorePct;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: t.bodyMedium)),
          Text('${record.wins}W  ${record.losses}L  ${record.draws}D', style: t.bodyMedium),
          SizedBox(
            width: 56,
            child: Text(pct == null ? '' : '${pct.round()}%', style: t.bodySmall, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }
}

class _WinLossBar extends StatelessWidget {
  const _WinLossBar({required this.record});
  final WinLoss record;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    if (record.games == 0) return Text('No games against the computer yet.', style: t.bodySmall);
    return Semantics(
      label: '${record.wins} wins, ${record.losses} losses, ${record.draws} draws',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(KRadius.pill),
        child: SizedBox(
          height: 10,
          child: Row(
            children: [
              if (record.wins > 0) Expanded(flex: record.wins, child: Container(color: KColors.emerald)),
              if (record.draws > 0) Expanded(flex: record.draws, child: Container(color: scheme.outline)),
              if (record.losses > 0) Expanded(flex: record.losses, child: Container(color: KColors.danger)),
            ],
          ),
        ),
      ),
    );
  }
}
