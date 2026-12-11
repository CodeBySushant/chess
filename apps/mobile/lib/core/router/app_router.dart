import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/diagnostics/diagnostics_screen.dart';
import '../../features/game/game_screen.dart';
import '../../features/play/play_hub_screen.dart';
import '../../features/settings/settings_screen.dart';

/// Route table. Auth redirect + five-tab StatefulShellRoute land in Sections 02–03.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => const PlayHubScreen()),
      GoRoute(
        path: '/game',
        // A game needs its args; without them (e.g. process restart) go back to the hub.
        redirect: (context, state) => state.extra is GameRouteArgs ? null : '/',
        builder: (context, state) {
          final args = state.extra! as GameRouteArgs;
          return GameScreen(config: args.config, resume: args.resume);
        },
      ),
      GoRoute(path: '/settings', builder: (context, state) => const SettingsScreen()),
      GoRoute(path: '/dev/diagnostics', builder: (context, state) => const DiagnosticsScreen()),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
