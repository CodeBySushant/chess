import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/env.dart';
import '../../core/network/api_client.dart';

/// Developer-only screen proving app → API → Postgres/Redis wiring.
/// Replaced as the initial route by Splash in Section 02.
class DiagnosticsScreen extends ConsumerWidget {
  const DiagnosticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final health = ref.watch(backendHealthProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Kingside · Diagnostics')),
      body: SafeArea(
        top: false,
        child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('API: ${Env.apiBaseUrl}', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 16),
            health.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => _Row(label: 'Backend', ok: false, detail: e.toString()),
              data: (h) => Column(
                children: [
                  _Row(label: 'Backend', ok: h.ok),
                  _Row(label: 'Database', ok: h.database),
                  _Row(label: 'Redis', ok: h.redis),
                ],
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => ref.invalidate(backendHealthProvider),
              child: const Text('Recheck'),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.ok, this.detail});

  final String label;
  final bool ok;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        ok ? Icons.check_circle : Icons.error,
        color: ok ? scheme.primary : scheme.error,
        semanticLabel: ok ? 'up' : 'down',
      ),
      title: Text(label),
      subtitle: detail == null ? null : Text(detail!, maxLines: 2, overflow: TextOverflow.ellipsis),
    );
  }
}
