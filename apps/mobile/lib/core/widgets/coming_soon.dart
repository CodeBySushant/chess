import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Honest empty state for a section that isn't built yet. No fake buttons.
class ComingSoon extends StatelessWidget {
  const ComingSoon({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.planned = const [],
  });

  final IconData icon;
  final String title;
  final String message;
  final List<String> planned;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(KSpace.xl),
          children: [
            Center(
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(color: scheme.primaryContainer, shape: BoxShape.circle),
                child: Icon(icon, size: 36, color: scheme.onPrimaryContainer),
              ),
            ),
            const SizedBox(height: KSpace.lg),
            Text(title, style: t.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: KSpace.sm),
            Text(
              message,
              style: t.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            if (planned.isNotEmpty) ...[
              const SizedBox(height: KSpace.xl),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(KSpace.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Planned', style: t.titleSmall),
                      const SizedBox(height: KSpace.sm),
                      for (final p in planned)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: KSpace.xs),
                          child: Row(
                            children: [
                              Icon(Icons.radio_button_unchecked, size: 16, color: scheme.onSurfaceVariant),
                              const SizedBox(width: KSpace.sm),
                              Expanded(child: Text(p, style: t.bodyMedium)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
