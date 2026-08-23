import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:task_flow/core/auth/auth_event_bus.dart';
import 'package:task_flow/core/services/preferences_service.dart';
import 'package:task_flow/modules/auth/domain/entities/auth_session.dart';
import 'package:task_flow/modules/auth/presentation/bloc/session_bloc.dart';
import 'package:task_flow/modules/organization/domain/entities/organization_entity.dart';
import 'package:task_flow/modules/organization/domain/entities/org_role.dart';

import '../../../../helpers/fixtures.dart';
import '../../../../helpers/mocks.dart';
import '../../../../helpers/test_doubles.dart';

void main() {
  late MockRestoreSessionUseCase restoreSession;
  late MockLogoutUseCase logout;
  late AuthEventBus eventBus;
  late InMemoryPreferencesService preferences;

  final session = AuthSession(
    user: buildUser(id: 'user_001', name: 'Ava Thompson'),
    organization: OrganizationEntity(
      id: 'org_a1b2c3',
      name: 'Nimbus Digital',
      createdAt: DateTime(2025, 11, 2),
    ),
    role: OrgRole.orgAdmin,
  );

  setUp(() {
    restoreSession = MockRestoreSessionUseCase();
    logout = MockLogoutUseCase();
    eventBus = AuthEventBus();
    preferences = InMemoryPreferencesService();
    when(() => logout()).thenAnswer((_) async {});
  });

  tearDown(() => eventBus.dispose());

  SessionBloc build() =>
      SessionBloc(restoreSession, logout, eventBus, preferences);

  group('startup', () {
    blocTest<SessionBloc, SessionState>(
      'restores a stored session',
      setUp: () => when(() => restoreSession()).thenAnswer((_) async => session),
      build: build,
      act: (bloc) => bloc.add(const SessionStarted()),
      expect: () => [const SessionChecking(), SessionAuthenticated(session)],
    );

    blocTest<SessionBloc, SessionState>(
      'lands unauthenticated when there is nothing to restore',
      setUp: () => when(() => restoreSession()).thenAnswer((_) async => null),
      build: build,
      act: (bloc) => bloc.add(const SessionStarted()),
      expect: () => [
        const SessionChecking(),
        const SessionUnauthenticated(),
      ],
    );

    blocTest<SessionBloc, SessionState>(
      'drops a session that sat idle past the timeout, and says why',
      setUp: () {
        when(() => restoreSession()).thenAnswer((_) async => session);
        preferences.values[PreferencesService.lastActivityAt] = DateTime.now()
            .subtract(SessionBloc.inactivityTimeout * 2)
            .millisecondsSinceEpoch;
      },
      build: build,
      act: (bloc) => bloc.add(const SessionStarted()),
      expect: () => [
        const SessionChecking(),
        const SessionUnauthenticated(wasExpired: true),
      ],
      verify: (_) {
        verify(() => logout()).called(1);
        verifyNever(() => restoreSession());
      },
    );

    blocTest<SessionBloc, SessionState>(
      'keeps a session that was used recently',
      setUp: () {
        when(() => restoreSession()).thenAnswer((_) async => session);
        preferences.values[PreferencesService.lastActivityAt] =
            DateTime.now().millisecondsSinceEpoch;
      },
      build: build,
      act: (bloc) => bloc.add(const SessionStarted()),
      expect: () => [const SessionChecking(), SessionAuthenticated(session)],
    );
  });

  group('sign in and out', () {
    blocTest<SessionBloc, SessionState>(
      'signing in records activity so the idle clock starts now',
      build: build,
      act: (bloc) => bloc.add(SessionSignedIn(session)),
      expect: () => [SessionAuthenticated(session)],
      verify: (_) => expect(
        preferences.values[PreferencesService.lastActivityAt],
        isNotNull,
      ),
    );

    blocTest<SessionBloc, SessionState>(
      'signing out clears the session and the idle clock',
      build: build,
      seed: () => SessionAuthenticated(session),
      act: (bloc) => bloc.add(const SessionSignOutRequested()),
      expect: () => [const SessionUnauthenticated()],
      verify: (_) {
        verify(() => logout()).called(1);
        expect(
          preferences.values.containsKey(PreferencesService.lastActivityAt),
          isFalse,
        );
      },
    );
  });

  group('expiry from the data layer', () {
    blocTest<SessionBloc, SessionState>(
      'a failed refresh ends the session and flags it as expired',
      build: build,
      seed: () => SessionAuthenticated(session),
      act: (bloc) async {
        eventBus.notifySessionExpired();
        await Future<void>.delayed(Duration.zero);
      },
      expect: () => [const SessionUnauthenticated(wasExpired: true)],
    );

    blocTest<SessionBloc, SessionState>(
      'is ignored when nobody was signed in',
      build: build,
      act: (bloc) async {
        eventBus.notifySessionExpired();
        await Future<void>.delayed(Duration.zero);
      },
      expect: () => <SessionState>[],
    );
  });

  group('resuming', () {
    blocTest<SessionBloc, SessionState>(
      'signs out if the app was in the background too long',
      setUp: () => preferences.values[PreferencesService.lastActivityAt] =
          DateTime.now()
              .subtract(SessionBloc.inactivityTimeout * 2)
              .millisecondsSinceEpoch,
      build: build,
      seed: () => SessionAuthenticated(session),
      act: (bloc) => bloc.add(const SessionResumed()),
      expect: () => [const SessionUnauthenticated(wasExpired: true)],
    );

    blocTest<SessionBloc, SessionState>(
      'stays signed in after a short absence',
      setUp: () => preferences.values[PreferencesService.lastActivityAt] =
          DateTime.now().millisecondsSinceEpoch,
      build: build,
      seed: () => SessionAuthenticated(session),
      act: (bloc) => bloc.add(const SessionResumed()),
      expect: () => <SessionState>[],
    );
  });
}
