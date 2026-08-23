import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/core/error/api_exception.dart';
import 'package:task_flow/core/mock/mock_backend.dart';
import 'package:task_flow/core/network/api_request.dart';
import 'package:task_flow/core/network/api_routes.dart';

import '../../helpers/test_stack.dart';

/// The mock backend is where the rules a real server would own actually live —
/// org scoping, role checks, validation — so it gets tested like a server.
void main() {
  late TestStack stack;

  setUp(() async => stack = await TestStack.create());

  Future<String> tokenFor(String email) async {
    final response = await stack.client.send(
      ApiRequest(
        method: HttpMethod.post,
        path: ApiRoutes.login,
        body: {'email': email, 'password': TestStack.password},
      ),
    );
    return response.asMap['access_token'] as String;
  }

  Future<ApiResponse> authed(
    String token,
    ApiRequest request,
  ) =>
      stack.client.send(
        request.copyWith(headers: {'Authorization': 'Bearer $token'}),
      );

  group('login', () {
    test('returns tokens and an identity for a fixture credential', () async {
      final response = await stack.client.send(
        ApiRequest(
          method: HttpMethod.post,
          path: ApiRoutes.login,
          body: {
            'email': 'ava.admin@nimbusdigital.test',
            'password': TestStack.password,
          },
        ),
      );

      final body = response.asMap;
      expect(body['access_token'], isNotEmpty);
      expect(body['refresh_token'], isNotEmpty);
      expect(body['access_token_expires_in_seconds'], 900);
      expect(body['role'], 'org_admin');
      expect(body['user']['email'], 'ava.admin@nimbusdigital.test');
      expect(body['organization']['id'], TestStack.nimbusOrgId);
    });

    test('rejects a wrong password with 401, not 404', () async {
      expect(
        () => stack.client.send(
          ApiRequest(
            method: HttpMethod.post,
            path: ApiRoutes.login,
            body: {
              'email': 'ava.admin@nimbusdigital.test',
              'password': 'wrong',
            },
          ),
        ),
        throwsA(isA<UnauthorizedException>()
            .having((e) => e.code, 'code', 'invalid_credentials')),
      );
    });

    test('rejects an empty form with field-level errors', () async {
      expect(
        () => stack.client.send(
          const ApiRequest(
            method: HttpMethod.post,
            path: ApiRoutes.login,
            body: {'email': '', 'password': ''},
          ),
        ),
        throwsA(isA<ValidationException>().having(
          (e) => e.fieldErrors.keys,
          'fields',
          containsAll(<String>['email', 'password']),
        )),
      );
    });
  });

  group('authentication', () {
    test('refuses an unauthenticated request', () async {
      expect(
        () => stack.client.send(
          const ApiRequest(method: HttpMethod.get, path: ApiRoutes.projects),
        ),
        throwsA(isA<UnauthorizedException>()),
      );
    });

    test('reports an expired access token with a recoverable code', () async {
      final token = await tokenFor('ava.admin@nimbusdigital.test');
      final expired = (await authed(
        token,
        const ApiRequest(method: HttpMethod.post, path: '/auth/debug/expire'),
      ))
          .asMap['access_token'] as String;

      expect(
        () => stack.backend.handle(
          ApiRequest(
            method: HttpMethod.get,
            path: ApiRoutes.projects,
            headers: {'Authorization': 'Bearer $expired'},
          ),
        ),
        throwsA(isA<UnauthorizedException>()
            .having((e) => e.code, 'code', 'token_expired')),
      );
    });
  });

  group('organization scoping', () {
    test('lists only the projects of the caller org', () async {
      final token = await tokenFor('ava.admin@nimbusdigital.test');
      final response = await authed(
        token,
        const ApiRequest(method: HttpMethod.get, path: ApiRoutes.projects),
      );

      expect(response.asList, hasLength(2));
      expect(
        response.asList.map((p) => p['org_id']),
        everyElement(TestStack.nimbusOrgId),
      );
    });

    test('refuses a project belonging to another organization', () async {
      final token = await tokenFor('daniel.admin@harborlightstudios.test');

      expect(
        () => authed(
          token,
          ApiRequest(
            method: HttpMethod.get,
            path: ApiRoutes.project(TestStack.websiteProjectId),
          ),
        ),
        throwsA(isA<ForbiddenException>()),
      );
    });

    test('refuses another org members list', () async {
      final token = await tokenFor('daniel.admin@harborlightstudios.test');

      expect(
        () => authed(
          token,
          ApiRequest(
            method: HttpMethod.get,
            path: ApiRoutes.orgMembers(TestStack.nimbusOrgId),
          ),
        ),
        throwsA(isA<ForbiddenException>()),
      );
    });
  });

  group('role enforcement', () {
    test('a member cannot delete a project even by direct request', () async {
      final token = await tokenFor('marcus.member@nimbusdigital.test');

      expect(
        () => authed(
          token,
          ApiRequest(
            method: HttpMethod.delete,
            path: ApiRoutes.project(TestStack.websiteProjectId),
          ),
        ),
        throwsA(isA<ForbiddenException>()),
      );
    });

    test('an admin can, and its tasks go with it', () async {
      final token = await tokenFor('ava.admin@nimbusdigital.test');
      await authed(
        token,
        ApiRequest(
          method: HttpMethod.delete,
          path: ApiRoutes.project(TestStack.websiteProjectId),
        ),
      );

      final remaining = await authed(
        token,
        const ApiRequest(method: HttpMethod.get, path: ApiRoutes.tasks),
      );
      expect(
        remaining.asList.map((t) => t['project_id']),
        isNot(contains(TestStack.websiteProjectId)),
      );
    });
  });

  group('task rules', () {
    test('refuses an assignee from another organization', () async {
      final token = await tokenFor('ava.admin@nimbusdigital.test');

      expect(
        () => authed(
          token,
          ApiRequest(
            method: HttpMethod.patch,
            path: ApiRoutes.taskAssignee(TestStack.navTaskId),
            // Elena belongs to Harborlight, not Nimbus.
            body: const {'assignee_id': 'user_005'},
          ),
        ),
        throwsA(isA<ValidationException>().having(
          (e) => e.fieldErrors.keys,
          'fields',
          contains('assignee_id'),
        )),
      );
    });

    test('creating a task notifies the person it was assigned to', () async {
      final token = await tokenFor('ava.admin@nimbusdigital.test');
      await authed(
        token,
        ApiRequest(
          method: HttpMethod.post,
          path: ApiRoutes.tasks,
          body: const {
            'project_id': TestStack.websiteProjectId,
            'title': 'Ship the release notes',
            'description': 'Summarise what changed',
            'assignee_id': 'user_001',
          },
        ),
      );

      final inbox = await authed(
        token,
        const ApiRequest(
          method: HttpMethod.get,
          path: ApiRoutes.notifications,
        ),
      );
      expect(
        inbox.asList.map((n) => n['message']),
        contains(contains('Ship the release notes')),
      );
    });

    test('a patch leaves untouched fields alone', () async {
      final token = await tokenFor('ava.admin@nimbusdigital.test');
      final before = await authed(
        token,
        ApiRequest(
          method: HttpMethod.get,
          path: ApiRoutes.task(TestStack.navTaskId),
        ),
      );

      final after = await authed(
        token,
        ApiRequest(
          method: HttpMethod.patch,
          path: ApiRoutes.task(TestStack.navTaskId),
          body: const {'status': 'done'},
        ),
      );

      expect(after.asMap['status'], 'done');
      expect(after.asMap['description'], before.asMap['description']);
      expect(after.asMap['priority'], before.asMap['priority']);
    });
  });

  group('simulated failures', () {
    test('an id containing the 404 trigger is never found', () async {
      final token = await tokenFor('ava.admin@nimbusdigital.test');

      expect(
        () => authed(
          token,
          ApiRequest(
            method: HttpMethod.get,
            path: ApiRoutes.task('task_${MockBackend.notFoundTrigger}'),
          ),
        ),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('a title starting with the validation trigger is rejected', () async {
      final token = await tokenFor('ava.admin@nimbusdigital.test');

      expect(
        () => authed(
          token,
          ApiRequest(
            method: HttpMethod.post,
            path: ApiRoutes.tasks,
            body: {
              'project_id': TestStack.websiteProjectId,
              'title': '${MockBackend.validationTrigger}rejected title',
              'description': 'x',
            },
          ),
        ),
        throwsA(isA<ValidationException>()),
      );
    });
  });
}
