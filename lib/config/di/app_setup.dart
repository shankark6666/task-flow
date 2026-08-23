// ignore_for_file: unused_import
import 'package:get_it/get_it.dart';
import 'package:task_flow/config/di/annotations.dart';
import 'package:task_flow/config/router/app_state.dart';
import 'package:task_flow/core/auth/auth_event_bus.dart';
import 'package:task_flow/core/cache/local_cache_service.dart';
import 'package:task_flow/core/connectivity/connectivity_service.dart';
import 'package:task_flow/core/events/data_change_bus.dart';
import 'package:task_flow/core/mock/asset_loader.dart';
import 'package:task_flow/core/mock/mock_backend.dart';
import 'package:task_flow/core/mock/mock_config_service.dart';
import 'package:task_flow/core/mock/mock_data_store.dart';
import 'package:task_flow/core/network/api_client.dart';
import 'package:task_flow/core/offline/pending_operations_queue.dart';
import 'package:task_flow/core/offline/sync_service.dart';
import 'package:task_flow/core/presentation/app_status_cubit.dart';
import 'package:task_flow/core/services/impl/flutter_secure_storage_service.dart';
import 'package:task_flow/core/services/impl/shared_preferences_service.dart';
import 'package:task_flow/core/services/preferences_service.dart';
import 'package:task_flow/core/services/secure_storage_service.dart';
import 'package:task_flow/modules/auth/data/repositories/auth_repository_impl.dart';
import 'package:task_flow/modules/auth/data/sources/remote/auth_api.dart';
import 'package:task_flow/modules/auth/domain/repositories/auth_repository.dart';
import 'package:task_flow/modules/auth/domain/usecases/auth_usecases.dart';
import 'package:task_flow/modules/auth/presentation/bloc/auth_bloc.dart';
import 'package:task_flow/modules/auth/presentation/bloc/session_bloc.dart';
import 'package:task_flow/modules/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:task_flow/modules/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:task_flow/modules/notifications/data/sources/remote/notifications_api.dart';
import 'package:task_flow/modules/notifications/domain/repositories/notifications_repository.dart';
import 'package:task_flow/modules/notifications/domain/usecases/notifications_usecases.dart';
import 'package:task_flow/modules/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:task_flow/modules/organization/data/repositories/organization_repository_impl.dart';
import 'package:task_flow/modules/organization/data/sources/remote/organization_api.dart';
import 'package:task_flow/modules/organization/domain/repositories/organization_repository.dart';
import 'package:task_flow/modules/organization/domain/usecases/organization_usecases.dart';
import 'package:task_flow/modules/organization/presentation/bloc/members_cubit.dart';
import 'package:task_flow/modules/projects/data/repositories/projects_repository_impl.dart';
import 'package:task_flow/modules/projects/data/sources/remote/projects_api.dart';
import 'package:task_flow/modules/projects/domain/repositories/projects_repository.dart';
import 'package:task_flow/modules/projects/domain/usecases/projects_usecases.dart';
import 'package:task_flow/modules/projects/presentation/bloc/project_detail_bloc.dart';
import 'package:task_flow/modules/projects/presentation/bloc/project_form_cubit.dart';
import 'package:task_flow/modules/projects/presentation/bloc/projects_bloc.dart';
import 'package:task_flow/modules/settings/presentation/bloc/app_settings_cubit.dart';
import 'package:task_flow/modules/tasks/data/repositories/tasks_repository_impl.dart';
import 'package:task_flow/modules/tasks/data/sources/remote/tasks_api.dart';
import 'package:task_flow/modules/tasks/domain/repositories/tasks_repository.dart';
import 'package:task_flow/modules/tasks/domain/usecases/tasks_usecases.dart';
import 'package:task_flow/modules/tasks/presentation/bloc/task_detail_bloc.dart';
import 'package:task_flow/modules/tasks/presentation/bloc/task_form_cubit.dart';
import 'package:task_flow/modules/tasks/presentation/bloc/tasks_bloc.dart';

part 'app_setup.g.dart';

// ─────────────────────────────────────────────────────────────────────────────
// The entire object graph, in dependency order.
//
// Constructor arguments are resolved from the container by type, so a class
// that grows a dependency needs no change here — only a rebuild. Declaration
// order matters twice: async singletons must finish initialising before anyone
// reads them, and eager singletons are constructed as they are declared.
// ─────────────────────────────────────────────────────────────────────────────

@TaskFlowApp(
  dependencies: [
    // ── Storage (async: each reads from disk before it is usable) ───────────
    AsyncSingleton(
      classType: FlutterSecureStorageService,
      asType: SecureStorageService,
    ),
    AsyncSingleton(
      classType: SharedPreferencesService,
      asType: PreferencesService,
    ),

    // ── Session plumbing (before the client — its interceptor needs the bus) ─
    Singleton(classType: AuthEventBus),
    Singleton(classType: DataChangeBus),

    // ── The mock backend and its knobs ──────────────────────────────────────
    AsyncSingleton(classType: MockConfigService),
    // Provided by the caller so a test can hand the store a fixture string
    // instead of reaching for the asset bundle.
    FactoryProvided(classType: AssetLoader),
    AsyncSingleton(classType: MockDataStore),
    Singleton(classType: MockBackend),
    AsyncSingleton(
      classType: SimulatedConnectivityService,
      asType: ConnectivityService,
    ),
    AsyncSingleton(classType: PendingOperationsQueue),
    Singleton(classType: LocalCacheService),

    // ── The client (built by a factory: it wires its own interceptors) ──────
    FactoryProvided(classType: ApiClient),
    Singleton(classType: SyncService),

    // ── Data sources ────────────────────────────────────────────────────────
    Singleton(classType: AuthApi, asType: AuthRemoteDataSource),
    Singleton(classType: OrganizationApi, asType: OrganizationRemoteDataSource),
    Singleton(classType: ProjectsApi, asType: ProjectsRemoteDataSource),
    Singleton(classType: TasksApi, asType: TasksRemoteDataSource),
    Singleton(
      classType: NotificationsApi,
      asType: NotificationsRemoteDataSource,
    ),

    // ── Repositories ────────────────────────────────────────────────────────
    Singleton(classType: AuthRepositoryImpl, asType: AuthRepository),
    Singleton(
      classType: OrganizationRepositoryImpl,
      asType: OrganizationRepository,
    ),
    Singleton(classType: ProjectsRepositoryImpl, asType: ProjectsRepository),
    Singleton(classType: TasksRepositoryImpl, asType: TasksRepository),
    Singleton(
      classType: NotificationsRepositoryImpl,
      asType: NotificationsRepository,
    ),

    // ── Use cases ───────────────────────────────────────────────────────────
    Singleton(classType: LoginUseCase),
    Singleton(classType: RegisterUseCase),
    Singleton(classType: RestoreSessionUseCase),
    Singleton(classType: LogoutUseCase),
    Singleton(classType: ExpireAccessTokenUseCase),
    Singleton(classType: GetOrgMembersUseCase),
    Singleton(classType: GetProjectsUseCase),
    Singleton(classType: GetProjectUseCase),
    Singleton(classType: CreateProjectUseCase),
    Singleton(classType: UpdateProjectUseCase),
    Singleton(classType: DeleteProjectUseCase),
    Singleton(classType: GetTasksUseCase),
    Singleton(classType: GetTaskUseCase),
    Singleton(classType: CreateTaskUseCase),
    Singleton(classType: UpdateTaskUseCase),
    Singleton(classType: DeleteTaskUseCase),
    Singleton(classType: AssignTaskUseCase),
    Singleton(classType: FilterTasksUseCase),
    Singleton(classType: GetTaskCommentsUseCase),
    Singleton(classType: GetNotificationsUseCase),
    Singleton(classType: MarkNotificationReadUseCase),

    // ── Router ──────────────────────────────────────────────────────────────
    Singleton(classType: AppState),

    // ── App-wide state (one instance, listened to everywhere) ───────────────
    Singleton(classType: SessionBloc),
    Singleton(classType: AppStatusCubit),
    Singleton(classType: AppSettingsCubit),

    // ── Screen state (a fresh instance per page) ────────────────────────────
    Factory(classType: AuthBloc),
    Factory(classType: DashboardBloc),
    Factory(classType: ProjectsBloc),
    Factory(classType: ProjectDetailBloc),
    Factory(classType: ProjectFormCubit),
    Factory(classType: TasksBloc),
    Factory(classType: TaskDetailBloc),
    Factory(classType: TaskFormCubit),
    Factory(classType: MembersCubit),
    Factory(classType: NotificationsBloc),
  ],
)
class AppSetup {}
