import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/env.dart';

/// Single Dio instance for the app. Auth interceptors are added in Section 02.
final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: Env.apiBaseUrl,
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 15),
      headers: const {'Accept': 'application/json'},
    ),
  );
  ref.onDispose(dio.close);
  return dio;
});

/// Result of GET /health/ready.
class BackendHealth {
  const BackendHealth({required this.ok, required this.database, required this.redis});

  final bool ok;
  final bool database;
  final bool redis;

  factory BackendHealth.fromJson(Map<String, dynamic> json) {
    final details = (json['details'] as Map<String, dynamic>?) ?? const {};
    bool up(String key) => (details[key] as Map<String, dynamic>?)?['status'] == 'up';
    return BackendHealth(
      ok: json['status'] == 'ok',
      database: up('database'),
      redis: up('redis'),
    );
  }
}

final backendHealthProvider = FutureProvider.autoDispose<BackendHealth>((ref) async {
  final dio = ref.watch(dioProvider);
  // Terminus returns 503 with the same body shape when a dependency is down.
  final res = await dio.get<Map<String, dynamic>>(
    '/health/ready',
    options: Options(validateStatus: (s) => s == 200 || s == 503),
  );
  return BackendHealth.fromJson(res.data ?? const {});
});
