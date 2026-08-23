/// Declarative dependency-injection descriptors.
///
/// The whole object graph is written once in `app_setup.dart` as a list of
/// these, and `di_generator.dart` turns it into the `$setupDependencies()`
/// GetIt registration function. Constructor arguments are resolved from the
/// container by type, so adding a dependency to a class never means editing
/// the registration by hand — only re-running the generator.
abstract class DependencyConfig {
  final Type classType;

  /// Register this class under a different type — typically the abstract
  /// interface it implements, so consumers never see the impl.
  final Type? asType;

  const DependencyConfig({required this.classType, this.asType});
}

// ── Standard registrations ────────────────────────────────────────────────────

/// Eager singleton — created immediately when `$setupDependencies()` runs.
///
/// Generates: `gi.registerSingleton<T>(Impl(...))`
class Singleton extends DependencyConfig {
  const Singleton({required super.classType, super.asType});
}

/// Lazy singleton — created on the first `sl<T>()` call.
///
/// Generates: `gi.registerLazySingleton<T>(() => Impl(...))`
class LazySingleton extends DependencyConfig {
  const LazySingleton({required super.classType, super.asType});
}

/// Factory — a new instance on every `sl<T>()` call.
/// Use for BLoCs and other short-lived, disposable objects.
///
/// Generates: `gi.registerFactory<T>(() => Impl(...))`
class Factory extends DependencyConfig {
  const Factory({required super.classType, super.asType});
}

// ── Special bootstrapping registrations ───────────────────────────────────────

/// Async singleton — construct the class, await its [initializerName] method,
/// then register the instance eagerly.
///
/// Use for services that must touch disk before they are usable (reading the
/// cached session token at startup, opening SharedPreferences, seeding the
/// mock data store from its asset).
///
/// Declaration order matters: place [AsyncSingleton] entries before anything
/// that depends on them.
class AsyncSingleton extends DependencyConfig {
  final String initializerName;

  const AsyncSingleton({
    required super.classType,
    super.asType,
    this.initializerName = 'initialize',
  });
}

/// External singleton — the value is built outside the DI graph and handed in
/// as a named parameter on `$setupDependencies()`.
class ExternalSingleton extends DependencyConfig {
  const ExternalSingleton({required super.classType, super.asType});
}

/// Factory-provided singleton — the instance comes from a factory lambda passed
/// to `$setupDependencies()`. Use when construction is more than a plain
/// constructor call (the API client, which wires its own interceptors).
class FactoryProvided extends DependencyConfig {
  const FactoryProvided({required super.classType, super.asType});
}

// ── App annotation ────────────────────────────────────────────────────────────

/// Placed on a single class to declare the whole application object graph.
///
/// ```dart
/// @TaskFlowApp(
///   dependencies: [
///     AsyncSingleton(classType: FlutterSecureStorageService, asType: SecureStorageService),
///     FactoryProvided(classType: ApiClient),
///     Singleton(classType: ProjectsRepositoryImpl, asType: ProjectsRepository),
///     Factory(classType: ProjectsBloc),
///   ],
/// )
/// class AppSetup {}
/// ```
class TaskFlowApp {
  final List<DependencyConfig> dependencies;
  const TaskFlowApp({required this.dependencies});
}
