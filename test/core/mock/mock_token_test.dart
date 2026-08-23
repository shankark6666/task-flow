import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/core/mock/mock_token.dart';

void main() {
  group('MockToken', () {
    test('round-trips its claims', () {
      final raw = MockToken.issue(
        subject: 'user_001',
        orgId: 'org_a1b2c3',
        role: 'org_admin',
        ttl: const Duration(minutes: 15),
      );

      final token = MockToken.tryParse(raw)!;
      expect(token.subject, 'user_001');
      expect(token.orgId, 'org_a1b2c3');
      expect(token.role, 'org_admin');
      expect(token.isRefresh, isFalse);
      expect(token.isExpired, isFalse);
    });

    test('marks a token past its lifetime as expired', () {
      final raw = MockToken.issue(
        subject: 'user_001',
        orgId: 'org_a1b2c3',
        role: 'member',
        ttl: const Duration(seconds: -1),
      );

      expect(MockToken.tryParse(raw)!.isExpired, isTrue);
    });

    test('distinguishes refresh tokens from access tokens', () {
      final refresh = MockToken.issue(
        subject: 'user_001',
        orgId: 'org_a1b2c3',
        role: 'member',
        ttl: const Duration(days: 7),
        isRefresh: true,
      );

      expect(refresh, startsWith(MockToken.refreshPrefix));
      expect(MockToken.tryParse(refresh)!.isRefresh, isTrue);
    });

    test('returns null for anything it did not mint', () {
      expect(MockToken.tryParse(null), isNull);
      expect(MockToken.tryParse(''), isNull);
      expect(MockToken.tryParse('not-a-token'), isNull);
      expect(MockToken.tryParse('mock.access.token.short_lived.zzzz'), isNull);
    });
  });
}
