import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:task_flow/core/di/service_locator.dart';
import 'package:task_flow/core/mock/mock_backend.dart';
import 'package:task_flow/core/mock/mock_config_service.dart';
import 'package:task_flow/core/mock/mock_token.dart';
import 'package:task_flow/core/presentation/app_status_cubit.dart';
import 'package:task_flow/core/services/secure_storage_service.dart';
import 'package:task_flow/modules/auth/domain/entities/auth_session.dart';
import 'package:task_flow/modules/auth/presentation/bloc/session_bloc.dart';
import 'package:task_flow/modules/organization/domain/entities/organization_entity.dart';
import 'package:task_flow/modules/organization/domain/entities/org_role.dart';
import 'package:task_flow/modules/organization/domain/entities/user_entity.dart';
import 'package:task_flow/modules/settings/presentation/bloc/app_settings_cubit.dart';
import 'package:task_flow/theme/app_theme.dart';

import 'test_doubles.dart';
import 'test_stack.dart';

const adminEmail = 'ava.admin@nimbusdigital.test';
const memberEmail = 'marcus.member@nimbusdigital.test';
const testPassword = 'Password123!';

/// Read once, synchronously, at load time.
///
/// `testWidgets` runs its body in a fake-async zone, and real file I/O started
/// there never completes — `tester.pump()` advances a fake clock, not the OS.
/// Reading the fixture up front keeps the boot entirely inside fake async.
final String _fixtureJson = File(TestStack.fixturePath).readAsStringSync();

final Map<String, dynamic> _fixture =
    jsonDecode(_fixtureJson) as Map<String, dynamic>;

/// Boots the real application graph for widget and flow tests.
///
/// Everything is genuine — the same DI container, blocs, repositories and mock
/// backend the app runs. Three things are swapped at the edges: the two
/// platform storages use their packages' test doubles, the fixture is read from
/// disk instead of the asset bundle, and the artificial latency is off.
///
/// Call this from inside the test body, never from `setUp`. `testWidgets` runs
/// its body in a fake-async zone, and singletons constructed outside that zone
/// keep their futures on the real event loop — where `tester.pump()` cannot
/// drive them, and an app-wide BLoC would sit in its loading state forever.
///
/// Pass [signedInAs] to start authenticated. The tokens are seeded into secure
/// storage before the container is built, rather than signing in over the mock
/// API: a login awaited in the test body without pumping depends on a platform
/// channel reply that fake async does not reliably deliver.
Future<void> bootTestApp({String? signedInAs}) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await resetServiceLocator();
  SharedPreferences.setMockInitialValues({});
  FlutterSecureStorage.setMockInitialValues(
    signedInAs == null ? {} : _storedSessionFor(signedInAs),
  );
  await setupServiceLocator(assetLoader: StringAssetLoader(_fixtureJson));
  await sl<MockConfigService>().setArtificialLatency(false);

  if (signedInAs != null) {
    sl<SessionBloc>().add(SessionSignedIn(sessionFor(signedInAs)));
  }
}

/// The session a fixture account would have after signing in.
AuthSession sessionFor(String email) {
  final user = _userRow(email);
  final membership = (_fixture['org_members'] as List)
      .cast<Map<String, dynamic>>()
      .firstWhere((m) => m['user_id'] == user['id']);
  final org = (_fixture['organizations'] as List)
      .cast<Map<String, dynamic>>()
      .firstWhere((o) => o['id'] == membership['org_id']);

  return AuthSession(
    user: UserEntity(
      id: user['id'] as String,
      name: user['name'] as String,
      email: user['email'] as String,
      avatarUrl: user['avatar_url'] as String?,
    ),
    organization: OrganizationEntity(
      id: org['id'] as String,
      name: org['name'] as String,
      createdAt: DateTime.parse(org['created_at'] as String),
    ),
    role: OrgRole.fromWire(membership['role'] as String?),
  );
}

Map<String, String> _storedSessionFor(String email) {
  final session = sessionFor(email);
  final expiry = DateTime.now().add(MockBackend.accessTokenTtl);

  return {
    SecureStorageService.accessToken: MockToken.issue(
      subject: session.userId,
      orgId: session.orgId,
      role: session.role.wireValue,
      ttl: MockBackend.accessTokenTtl,
    ),
    SecureStorageService.refreshToken: MockToken.issue(
      subject: session.userId,
      orgId: session.orgId,
      role: session.role.wireValue,
      ttl: MockBackend.refreshTokenTtl,
      isRefresh: true,
    ),
    SecureStorageService.accessTokenExpiresAt:
        expiry.millisecondsSinceEpoch.toString(),
    SecureStorageService.sessionUser: jsonEncode({
      'user': {
        'id': session.user.id,
        'name': session.user.name,
        'email': session.user.email,
        'avatar_url': session.user.avatarUrl,
      },
      'organization': {
        'id': session.organization.id,
        'name': session.organization.name,
        'created_at': session.organization.createdAt.toIso8601String(),
      },
      'role': session.role.wireValue,
    }),
  };
}

Map<String, dynamic> _userRow(String email) => (_fixture['users'] as List)
    .cast<Map<String, dynamic>>()
    .firstWhere((u) => u['email'] == email);

/// Wraps a page in the providers `main_common.dart` installs above the router,
/// so a page under test sees exactly the tree it sees in the app.
Widget wrapPage(Widget page) => MultiBlocProvider(
      providers: [
        BlocProvider.value(value: sl<SessionBloc>()),
        BlocProvider.value(value: sl<AppStatusCubit>()),
        BlocProvider.value(value: sl<AppSettingsCubit>()),
      ],
      child: MaterialApp(theme: AppTheme.light, home: page),
    );

Future<void> pumpPage(WidgetTester tester, Widget page) async {
  await tester.pumpWidget(wrapPage(page));
  await tester.pumpAndSettle();
}
