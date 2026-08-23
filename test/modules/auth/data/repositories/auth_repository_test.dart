import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/core/error/api_exception.dart';
import 'package:task_flow/core/mock/mock_token.dart';
import 'package:task_flow/core/network/api_request.dart';
import 'package:task_flow/core/network/api_routes.dart';
import 'package:task_flow/core/services/secure_storage_service.dart';

import '../../../../helpers/test_stack.dart';

/// The simulated JWT lifecycle: a short-lived access token, a long-lived
/// refresh token, and an interceptor that trades one for the other without the
/// screens above ever knowing.
void main() {
  late TestStack stack;

  setUp(() async => stack = await TestStack.create());

  test('login stores both tokens and their expiry, never the password', () async {
    await stack.signInAsAdmin();

    final stored = stack.secureStorage.values;
    expect(stored[SecureStorageService.accessToken], isNotNull);
    expect(stored[SecureStorageService.refreshToken], isNotNull);
    expect(stored[SecureStorageService.accessTokenExpiresAt], isNotNull);
    expect(stored.values.join(), isNot(contains(TestStack.password)));
  });

  test('the access token expires 15 minutes out, matching the fixture', () async {
    await stack.signInAsAdmin();

    final token = MockToken.tryParse(
      stack.secureStorage.values[SecureStorageService.accessToken],
    )!;
    final lifetime = token.expiresAt.difference(DateTime.now());

    expect(lifetime.inMinutes, closeTo(15, 1));
  });

  test('an expired access token is refreshed and the request replayed', () async {
    await stack.signInAsAdmin();
    final originalAccess =
        stack.secureStorage.values[SecureStorageService.accessToken];

    // Ask the backend for an already-expired token — the same thing the debug
    // panel does, so a 15-minute wait is not part of the test suite.
    await stack.authRepository.expireAccessToken();
    expect(
      MockToken.tryParse(
        stack.secureStorage.values[SecureStorageService.accessToken],
      )!.isExpired,
      isTrue,
    );

    // The call succeeds anyway: the interceptor refreshes mid-flight.
    final response = await stack.client.send(
      const ApiRequest(method: HttpMethod.get, path: ApiRoutes.projects),
    );

    expect(response.asList, isNotEmpty);
    final refreshed =
        stack.secureStorage.values[SecureStorageService.accessToken];
    expect(refreshed, isNot(originalAccess));
    expect(MockToken.tryParse(refreshed)!.isExpired, isFalse);
  });

  test('a dead refresh token ends the session and announces it', () async {
    await stack.signInAsAdmin();
    await stack.authRepository.expireAccessToken();

    // Replace the refresh token with one that is also past its lifetime.
    await stack.secureStorage.write(
      SecureStorageService.refreshToken,
      MockToken.issue(
        subject: 'user_001',
        orgId: TestStack.nimbusOrgId,
        role: 'org_admin',
        ttl: const Duration(seconds: -1),
        isRefresh: true,
      ),
    );

    final expired = expectLater(stack.authEventBus.onSessionExpired, emits(null));

    await expectLater(
      stack.client.send(
        const ApiRequest(method: HttpMethod.get, path: ApiRoutes.projects),
      ),
      throwsA(isA<UnauthorizedException>()),
    );
    await expired;

    expect(
      stack.secureStorage.values[SecureStorageService.accessToken],
      isNull,
    );
  });

  test('restoreSession returns the cached identity while tokens are valid',
      () async {
    await stack.signInAsAdmin();

    final session = await stack.authRepository.restoreSession();

    expect(session, isNotNull);
    expect(session!.user.email, 'ava.admin@nimbusdigital.test');
    expect(session.orgId, TestStack.nimbusOrgId);
    expect(session.isAdmin, isTrue);
  });

  test('logout clears everything and blocks further requests', () async {
    await stack.signInAsAdmin();
    await stack.authRepository.logout();

    expect(stack.authRepository.hasStoredSession, isFalse);
    expect(await stack.authRepository.restoreSession(), isNull);
    expect(
      () => stack.client.send(
        const ApiRequest(method: HttpMethod.get, path: ApiRoutes.projects),
      ),
      throwsA(isA<UnauthorizedException>()),
    );
  });

  test('a member signs in as a member, an admin as an admin', () async {
    await stack.signInAsMember();
    final member = await stack.authRepository.restoreSession();
    expect(member!.role.isAdmin, isFalse);
    expect(member.role.canDeleteProject, isFalse);

    await stack.signInAsOtherOrgAdmin();
    final admin = await stack.authRepository.restoreSession();
    expect(admin!.orgId, TestStack.harborlightOrgId);
    expect(admin.role.canDeleteProject, isTrue);
  });
}
