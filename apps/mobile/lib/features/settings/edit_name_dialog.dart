import 'package:flutter/material.dart';

import 'settings_controller.dart';

/// Asks for the player's display name and saves it.
Future<void> editPlayerName(BuildContext context, SettingsController ctrl, String current) async {
  final name = await showDialog<String>(
    context: context,
    builder: (ctx) => _NameDialog(initial: current),
  );
  if (name != null) ctrl.update((x) => x.copyWith(playerName: name.trim()));
}

/// Owns its text controller, so it is only disposed once the dialog has fully
/// closed (disposing it right after pop crashes during the close animation).
class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.initial});
  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Your name'),
        content: TextField(
          controller: _controller,
          autofocus: true,
          maxLength: 24,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'e.g. Sushant'),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, _controller.text), child: const Text('Save')),
        ],
      );
}
