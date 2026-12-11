import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/compete/compete_screen.dart';
import '../../features/diagnostics/diagnostics_screen.dart';
import '../../features/game/game_screen.dart';
import '../../features/history/history_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/learn/endgames_screen.dart';
import '../../features/learn/learn_content.dart';
import '../../features/learn/learn_screen.dart';
import '../../features/learn/lesson_screen.dart';
import '../../features/learn/openings_screen.dart';
import '../../features/learn/topic_screens.dart';
import '../../features/play/game_setup.dart';
import '../../features/play/play_screen.dart';
import '../../features/profile/achievements_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/puzzles/puzzle_screen.dart';
import '../../features/puzzles/rush_screen.dart';
import '../../features/review/review_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/shell/app_shell.dart';

/// Tabs live in a StatefulShellRoute; full-screen pages (game, review, settings) sit above it.
final routerProvider = Provider<GoRouter>((ref) {
  final rootNavigatorKey = GlobalKey<NavigatorState>();
  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/home',
    routes: [
      GoRoute(path: '/', redirect: (context, state) => '/home'),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/home', builder: (c, s) => const HomeScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/play', builder: (c, s) => const PlayScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/learn', builder: (c, s) => const LearnScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/compete', builder: (c, s) => const CompeteScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/profile', builder: (c, s) => const ProfileScreen())]),
        ],
      ),
      GoRoute(
        path: '/game',
        parentNavigatorKey: rootNavigatorKey,
        // A game needs its args; without them (e.g. process restart) go home.
        redirect: (context, state) => state.extra is GameRouteArgs ? null : '/home',
        builder: (context, state) {
          final args = state.extra! as GameRouteArgs;
          return GameScreen(config: args.config, resume: args.resume);
        },
      ),
      GoRoute(
        path: '/history',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const HistoryScreen(),
        routes: [
          GoRoute(
            path: ':id',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => ReviewScreen(gameId: state.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: '/puzzles/daily',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const PuzzleScreen(mode: PuzzleMode.daily),
      ),
      GoRoute(
        path: '/puzzles/rated',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const PuzzleScreen(mode: PuzzleMode.rated),
      ),
      GoRoute(
        path: '/puzzles/theme/:theme',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final theme = state.pathParameters['theme']!;
          return PuzzleScreen(mode: PuzzleMode.themed, theme: theme, title: themeLabel(theme));
        },
      ),
      GoRoute(
        path: '/lessons',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const LessonsScreen(),
        routes: [
          GoRoute(
            path: ':id',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => LessonScreen(id: state.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: '/openings',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const OpeningsScreen(),
        routes: [
          GoRoute(
            path: ':id',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => OpeningTrainerScreen(id: state.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: '/endgames',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const EndgamesScreen(),
        routes: [
          GoRoute(
            path: ':id',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => EndgameDrillScreen(id: state.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: '/topics/:topic',
        parentNavigatorKey: rootNavigatorKey,
        redirect: (context, state) => LearnTopic.byName(state.pathParameters['topic']!) == null ? '/learn' : null,
        builder: (context, state) => TopicScreen(topic: LearnTopic.byName(state.pathParameters['topic']!)!),
      ),
      GoRoute(
        path: '/saved',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SavedScreen(),
      ),
      GoRoute(
        path: '/puzzles/rush',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const RushScreen(),
      ),
      GoRoute(
        path: '/achievements',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AchievementsScreen(),
      ),
      GoRoute(
        path: '/settings',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/dev/diagnostics',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const DiagnosticsScreen(),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
