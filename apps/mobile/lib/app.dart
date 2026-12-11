import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';

class KingsideApp extends ConsumerWidget {
  const KingsideApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Interim seed theme; the full design system replaces this in Section 01.
    const seed = Color(0xFF10B981); // emerald
    return MaterialApp.router(
      title: 'Kingside',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      theme: ThemeData(colorSchemeSeed: seed, brightness: Brightness.light, useMaterial3: true),
      darkTheme: ThemeData(colorSchemeSeed: seed, brightness: Brightness.dark, useMaterial3: true),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
