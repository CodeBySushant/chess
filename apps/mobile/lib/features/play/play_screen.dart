import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/tokens.dart';
import '../game/game_controller.dart';
import '../game/saved_game.dart' show savedGameProvider;
import 'continue_card.dart';
import 'game_setup.dart';
import 'mode_tile.dart';

/// Play tab: every way to start a game.
class PlayScreen extends ConsumerWidget {
  const PlayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedGameProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Play')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(KSpace.lg),
            children: [
              if (saved != null) ...[
                ContinueCard(saved: saved),
                const SizedBox(height: KSpace.xl),
              ],
              ModeTile(
                icon: Icons.memory,
                title: 'Play Computer',
                subtitle: 'Five levels, from beginner to expert',
                onTap: () => showGameSetup(context, GameMode.vsComputer, replacesSaved: saved != null),
              ),
              const SizedBox(height: KSpace.md),
              ModeTile(
                icon: Icons.people_outline,
                title: 'Pass & Play',
                subtitle: 'Two players on one device',
                onTap: () => showGameSetup(context, GameMode.passAndPlay, replacesSaved: saved != null),
              ),
              const SizedBox(height: KSpace.md),
              Opacity(
                opacity: 0.55,
                child: ModeTile(
                  icon: Icons.public,
                  title: 'Play Online',
                  subtitle: 'Coming with accounts and the game server',
                  onTap: () => ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(const SnackBar(content: Text('Online play is not available yet.'))),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
