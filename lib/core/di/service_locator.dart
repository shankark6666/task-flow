import 'package:get_it/get_it.dart';
import 'package:task_flow/config/di/app_setup.dart';
import 'package:task_flow/core/auth/auth_event_bus.dart';
import 'package:task_flow/core/connectivity/connectivity_service.dart';
import 'package:task_flow/core/mock/asset_loader.dart';
import 'package:task_flow/core/mock/mock_backend.dart';
import 'package:task_flow/core/mock/mock_config_service.dart';
import 'package:task_flow/core/network/auth_interceptor.dart';
import 'package:task_flow/core/network/mock_api_client.dart';
import 'package:task_flow/core/offline/sync_service.dart';
import 'package:task_flow/core/services/secure_storage_service.dart';

/// The one global. Pages read short-lived BLoCs from it; everything else is
/// constructor-injected, which is what keeps the layers testable.
final sl = GetIt.instance;

/// Builds the whole graph. Called once, before `runApp`.
/// [assetLoader] is injectable so tests can seed the mock data store from a
/// fixture on disk rather than the asset bundle.
Future<void> setupServiceLocator({
  AssetLoader assetLoader = const RootBundleAssetLoader(),
}) async {
  await $setupDependencies(
    assetLoader: () => assetLoader,
    // The client is the one thing a plain constructor call cannot express: it
    // needs its interceptor chain, and the interceptor needs services that are
    // themselves in the container. Swapping in a Dio-backed client is a change
    // to this lambda and nothing else.
    apiClient: () => MockApiClient(
      sl<MockBackend>(),
      sl<MockConfigService>(),
      sl<ConnectivityService>(),
      interceptors: [
        AuthInterceptor(sl<SecureStorageService>(), sl<AuthEventBus>()),
      ],
    ),
  );

  // Start draining the offline queue as soon as connectivity returns.
  sl<SyncService>().start();
}

/// Test helper: tears the container down so each test can build its own.
Future<void> resetServiceLocator() => sl.reset();
