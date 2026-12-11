import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/diagnostics/diagnostics_screen.dart';

/// Route table. Auth redirect + five-tab StatefulShellRoute land in Sections 02–03.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/diagnostics',
    routes: [
      GoRoute(
        path: '/diagnostics',
        builder: (context, state) => const DiagnosticsScreen(),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
