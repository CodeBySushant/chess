import 'package:flutter_test/flutter_test.dart';
import 'package:kingside/core/network/api_client.dart';

void main() {
  test('parses a healthy /health/ready payload', () {
    final h = BackendHealth.fromJson({
      'status': 'ok',
      'details': {
        'database': {'status': 'up'},
        'redis': {'status': 'up'},
      },
    });
    expect(h.ok, isTrue);
    expect(h.database, isTrue);
    expect(h.redis, isTrue);
  });

  test('reports a down dependency', () {
    final h = BackendHealth.fromJson({
      'status': 'error',
      'details': {
        'database': {'status': 'up'},
        'redis': {'status': 'down', 'message': 'ECONNREFUSED'},
      },
    });
    expect(h.ok, isFalse);
    expect(h.redis, isFalse);
  });
}
