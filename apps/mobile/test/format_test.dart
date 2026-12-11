import 'package:flutter_test/flutter_test.dart';
import 'package:kingside/core/util/format.dart';

void main() {
  test('timeAgo buckets', () {
    final now = DateTime(2026, 12, 12, 15);
    expect(timeAgo(now.subtract(const Duration(seconds: 20)), now: now), 'just now');
    expect(timeAgo(now.subtract(const Duration(minutes: 5)), now: now), '5m ago');
    expect(timeAgo(now.subtract(const Duration(hours: 2)), now: now), '2h ago');
    expect(timeAgo(now.subtract(const Duration(days: 3)), now: now), '3d ago');
    expect(timeAgo(DateTime(2026, 11, 1), now: now), '1 Nov');
  });
}
