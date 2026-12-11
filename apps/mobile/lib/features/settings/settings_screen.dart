import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../chess/chess_position.dart';
import '../../core/theme/board_theme.dart';
import '../../core/theme/tokens.dart';
import '../board/chess_board.dart';
import 'settings_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final ctrl = ref.read(settingsProvider.notifier);
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: KSpace.md),
            children: [
              const _Header('You'),
              ListTile(
                leading: const Icon(Icons.badge_outlined),
                title: const Text('Your name'),
                subtitle: Text(s.playerName.isEmpty ? 'Used in the Home greeting' : s.playerName),
                trailing: const Icon(Icons.edit_outlined),
                onTap: () => _editName(context, ctrl, s.playerName),
              ),
              const Divider(),
              const _Header('Appearance'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: KSpace.lg),
                child: SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(value: ThemeMode.system, label: Text('System')),
                    ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                    ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                  ],
                  selected: {s.themeMode},
                  onSelectionChanged: (v) => ctrl.update((x) => x.copyWith(themeMode: v.first)),
                ),
              ),
              const SizedBox(height: KSpace.lg),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: KSpace.lg),
                child: Text('Board', style: t.titleSmall),
              ),
              const SizedBox(height: KSpace.sm),
              SizedBox(
                height: 112,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: KSpace.lg),
                  itemCount: BoardTheme.all.length,
                  separatorBuilder: (context, index) => const SizedBox(width: KSpace.md),
                  itemBuilder: (_, i) {
                    final theme = BoardTheme.all[i];
                    return _BoardSwatch(
                      theme: theme,
                      selected: theme.id == s.boardThemeId,
                      onTap: () => ctrl.update((x) => x.copyWith(boardThemeId: theme.id)),
                    );
                  },
                ),
              ),
              const SizedBox(height: KSpace.md),
              SwitchListTile(
                title: const Text('Show coordinates'),
                value: s.coordinates,
                onChanged: (v) => ctrl.update((x) => x.copyWith(coordinates: v)),
              ),
              SwitchListTile(
                title: const Text('Show legal moves'),
                subtitle: const Text('Dots on squares the selected piece can move to'),
                value: s.legalHints,
                onChanged: (v) => ctrl.update((x) => x.copyWith(legalHints: v)),
              ),
              const Divider(),
              const _Header('Sound & feel'),
              SwitchListTile(
                title: const Text('Sounds'),
                value: s.sound,
                onChanged: (v) => ctrl.update((x) => x.copyWith(sound: v)),
              ),
              SwitchListTile(
                title: const Text('Vibration'),
                value: s.haptics,
                onChanged: (v) => ctrl.update((x) => x.copyWith(haptics: v)),
              ),
              const Divider(),
              const _Header('About'),
              ListTile(
                title: const Text('Licences'),
                subtitle: const Text('Open-source software and piece artwork'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showLicensePage(context: context, applicationName: 'Kingside'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _editName(BuildContext context, SettingsController ctrl, String current) async {
  final controller = TextEditingController(text: current);
  final name = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Your name'),
      content: TextField(
        controller: controller,
        autofocus: true,
        maxLength: 24,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(hintText: 'e.g. Sushant'),
        onSubmitted: (v) => Navigator.pop(ctx, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('Save')),
      ],
    ),
  );
  controller.dispose();
  if (name != null) ctrl.update((x) => x.copyWith(playerName: name.trim()));
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(KSpace.lg, KSpace.md, KSpace.lg, KSpace.sm),
        child: Text(
          text.toUpperCase(),
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w700,
              ),
        ),
      );
}

/// A small non-interactive board preview showing the theme with a few pieces.
class _BoardSwatch extends StatelessWidget {
  const _BoardSwatch({required this.theme, required this.selected, required this.onTap});
  final BoardTheme theme;
  final bool selected;
  final VoidCallback onTap;

  static const _preview = {
    'e4': BoardPiece(PieceKind.pawn, Side.white),
    'f3': BoardPiece(PieceKind.knight, Side.white),
    'd5': BoardPiece(PieceKind.pawn, Side.black),
    'c6': BoardPiece(PieceKind.knight, Side.black),
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: '${theme.name} board',
      selected: selected,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            AnimatedContainer(
              duration: KMotion.fast,
              width: 84,
              height: 84,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(KRadius.sm + 2),
                border: Border.all(color: selected ? scheme.primary : Colors.transparent, width: 3),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(KRadius.sm),
                child: IgnorePointer(
                  child: ChessBoard(
                    pieces: _preview,
                    theme: theme,
                    showCoordinates: false,
                    canPickUp: (_) => false,
                    onTapSquare: (_) {},
                    onMove: (from, to) {},
                  ),
                ),
              ),
            ),
            const SizedBox(height: KSpace.xs),
            Text(theme.name, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
