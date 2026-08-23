import 'package:task_flow/core/auth/auth_event_bus.dart';
import 'package:task_flow/core/cache/local_cache_service.dart';
import 'package:task_flow/core/connectivity/connectivity_service.dart';
import 'package:task_flow/core/mock/mock_backend.dart';
import 'package:task_flow/core/mock/mock_config_service.dart';
import 'package:task_flow/core/mock/mock_data_store.dart';
import 'package:task_flow/core/network/api_client.dart';
import 'package:task_flow/core/network/auth_interceptor.dart';
import 'package:task_flow/core/network/mock_api_client.dart';
import 'package:task_flow/core/offline/pending_operations_queue.dart';
import 'package:task_flow/core/offline/sync_service.dart';
import 'package:task_flow/modules/auth/data/repositories/auth_repository_impl.dart';
import 'package:task_flow/modules/auth/data/sources/remote/auth_api.dart';
import 'package:task_flow/modules/organization/data/repositories/organization_repository_impl.dart';
import 'package:task_flow/modules/organization/data/sources/remote/organization_api.dart';
import 'package:task_flow/modules/projects/data/repositories/projects_repository_impl.dart';
import 'package:task_flow/modules/projects/data/sources/remote/projects_api.dart';
import 'package:task_flow/modules/tasks/data/repositories/tasks_repository_impl.dart';
import 'package:task_flow/modules/tasks/data/sources/remote/tasks_api.dart';

import 'test_doubles.dart';

/// The real data layer, assembled by hand for tests.
///
/// Everything below the BLoCs is genuine — the same backend, client,
/// interceptor, repositories and cache the app runs. Only the three edges are
/// swapped: storage is in memory, the fixture is read from disk, and the
/// artificial latency is off so a test suite does not spend minutes sleeping.
class TestStack {
  final InMemoryPreferencesService preferences;
  final InMemorySecureStorageService secureStorage;
  final MockDataStore dataStore;
  final MockBackend backend;
  final MockConfigService config;
  final SimulatedConnectivityService connectivity;
  final PendingOperationsQueue pendingQueue;
  final LocalCacheService cache;
  final AuthEventBus authEventBus;
  final ApiClient client;

  TestStack._({
    required this.preferences,
    required this.secureStorage,
    required this.dataStore,
    required this.backend,
    required this.config,
    required this.connectivity,
    required this.pendingQueue,
    required this.cache,
    required this.authEventBus,
    required this.client,
  });

  static const fixturePath = 'assets/mock_data/taskflow_mock_data.json';

  static Future<TestStack> create() async {
    final preferences = InMemoryPreferencesService();
    final secureStorage = InMemorySecureStorageService();

    final config = MockConfigService(preferences);
    await config.initialize();
    await config.setArtificialLatency(false);

    final dataStore = MockDataStore(const FileAssetLoader(), preferences);
    await dataStore.initialize();

    final connectivity = SimulatedConnectivityService(preferences);
    await connectivity.initialize();

    final pendingQueue = PendingOperationsQueue(preferences);
    await pendingQueue.initialize();

    final authEventBus = AuthEventBus();
    final backend = MockBackend(dataStore);
    final client = MockApiClient(
      backend,
      config,
      connectivity,
      interceptors: [AuthInterceptor(secureStorage, authEventBus)],
    );

    return TestStack._(
      preferences: preferences,
      secureStorage: secureStorage,
      dataStore: dataStore,
      backend: backend,
      config: config,
      connectivity: connectivity,
      pendingQueue: pendingQueue,
      cache: LocalCacheService(preferences),
      authEventBus: authEventBus,
      client: client,
    );
  }

  // ── Data sources ───────────────────────────────────────────────────────────
  late final AuthRemoteDataSource authApi = AuthApi(client);
  late final OrganizationRemoteDataSource organizationApi =
      OrganizationApi(client);
  late final ProjectsRemoteDataSource projectsApi = ProjectsApi(client);
  late final TasksRemoteDataSource tasksApi = TasksApi(client);

  // ── Repositories ───────────────────────────────────────────────────────────
  late final authRepository = AuthRepositoryImpl(authApi, secureStorage);
  late final organizationRepository =
      OrganizationRepositoryImpl(organizationApi, cache);
  late final projectsRepository = ProjectsRepositoryImpl(projectsApi, cache);
  late final tasksRepository =
      TasksRepositoryImpl(tasksApi, cache, pendingQueue);
  late final syncService = SyncService(pendingQueue, client, connectivity);

  /// Signs in as one of the fixture's test accounts and returns the session.
  Future<void> signInAsAdmin() => _signIn('ava.admin@nimbusdigital.test');

  Future<void> signInAsMember() => _signIn('marcus.member@nimbusdigital.test');

  Future<void> signInAsOtherOrgAdmin() =>
      _signIn('daniel.admin@harborlightstudios.test');

  Future<void> _signIn(String email) async {
    await authRepository.login(email: email, password: password);
  }

  /// The single password every fixture account shares.
  static const password = 'Password123!';

  static const nimbusOrgId = 'org_a1b2c3';
  static const harborlightOrgId = 'org_d4e5f6';
  static const websiteProjectId = 'proj_1001';
  static const navTaskId = 'task_2002';
}
