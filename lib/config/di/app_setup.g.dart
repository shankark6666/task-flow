// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_setup.dart';

// **************************************************************************
// DiGenerator
// **************************************************************************

// ignore_for_file: prefer_const_constructors
Future<void> $setupDependencies({
  required AssetLoader Function() assetLoader,
  required ApiClient Function() apiClient,
}) async {
  final gi = GetIt.instance;

  final flutterSecureStorageServiceInstance = FlutterSecureStorageService();
  await flutterSecureStorageServiceInstance.initialize();
  gi.registerSingleton<SecureStorageService>(
    flutterSecureStorageServiceInstance,
  );
  final sharedPreferencesServiceInstance = SharedPreferencesService();
  await sharedPreferencesServiceInstance.initialize();
  gi.registerSingleton<PreferencesService>(sharedPreferencesServiceInstance);
  gi.registerSingleton<AuthEventBus>(AuthEventBus());
  gi.registerSingleton<DataChangeBus>(DataChangeBus());
  final mockConfigServiceInstance = MockConfigService(gi<PreferencesService>());
  await mockConfigServiceInstance.initialize();
  gi.registerSingleton<MockConfigService>(mockConfigServiceInstance);
  gi.registerSingleton<AssetLoader>(assetLoader());
  final mockDataStoreInstance = MockDataStore(
    gi<AssetLoader>(),
    gi<PreferencesService>(),
  );
  await mockDataStoreInstance.initialize();
  gi.registerSingleton<MockDataStore>(mockDataStoreInstance);
  gi.registerSingleton<MockBackend>(MockBackend(gi<MockDataStore>()));
  final simulatedConnectivityServiceInstance = SimulatedConnectivityService(
    gi<PreferencesService>(),
  );
  await simulatedConnectivityServiceInstance.initialize();
  gi.registerSingleton<ConnectivityService>(
    simulatedConnectivityServiceInstance,
  );
  final pendingOperationsQueueInstance = PendingOperationsQueue(
    gi<PreferencesService>(),
  );
  await pendingOperationsQueueInstance.initialize();
  gi.registerSingleton<PendingOperationsQueue>(pendingOperationsQueueInstance);
  gi.registerSingleton<LocalCacheService>(
    LocalCacheService(gi<PreferencesService>()),
  );
  gi.registerSingleton<ApiClient>(apiClient());
  gi.registerSingleton<SyncService>(
    SyncService(
      gi<PendingOperationsQueue>(),
      gi<ApiClient>(),
      gi<ConnectivityService>(),
    ),
  );
  gi.registerSingleton<AuthRemoteDataSource>(AuthApi(gi<ApiClient>()));
  gi.registerSingleton<OrganizationRemoteDataSource>(
    OrganizationApi(gi<ApiClient>()),
  );
  gi.registerSingleton<ProjectsRemoteDataSource>(ProjectsApi(gi<ApiClient>()));
  gi.registerSingleton<TasksRemoteDataSource>(TasksApi(gi<ApiClient>()));
  gi.registerSingleton<NotificationsRemoteDataSource>(
    NotificationsApi(gi<ApiClient>()),
  );
  gi.registerSingleton<AuthRepository>(
    AuthRepositoryImpl(gi<AuthRemoteDataSource>(), gi<SecureStorageService>()),
  );
  gi.registerSingleton<OrganizationRepository>(
    OrganizationRepositoryImpl(
      gi<OrganizationRemoteDataSource>(),
      gi<LocalCacheService>(),
    ),
  );
  gi.registerSingleton<ProjectsRepository>(
    ProjectsRepositoryImpl(
      gi<ProjectsRemoteDataSource>(),
      gi<LocalCacheService>(),
    ),
  );
  gi.registerSingleton<TasksRepository>(
    TasksRepositoryImpl(
      gi<TasksRemoteDataSource>(),
      gi<LocalCacheService>(),
      gi<PendingOperationsQueue>(),
    ),
  );
  gi.registerSingleton<NotificationsRepository>(
    NotificationsRepositoryImpl(
      gi<NotificationsRemoteDataSource>(),
      gi<LocalCacheService>(),
    ),
  );
  gi.registerSingleton<LoginUseCase>(LoginUseCase(gi<AuthRepository>()));
  gi.registerSingleton<RegisterUseCase>(RegisterUseCase(gi<AuthRepository>()));
  gi.registerSingleton<RestoreSessionUseCase>(
    RestoreSessionUseCase(gi<AuthRepository>()),
  );
  gi.registerSingleton<LogoutUseCase>(LogoutUseCase(gi<AuthRepository>()));
  gi.registerSingleton<ExpireAccessTokenUseCase>(
    ExpireAccessTokenUseCase(gi<AuthRepository>()),
  );
  gi.registerSingleton<GetOrgMembersUseCase>(
    GetOrgMembersUseCase(gi<OrganizationRepository>()),
  );
  gi.registerSingleton<GetProjectsUseCase>(
    GetProjectsUseCase(gi<ProjectsRepository>()),
  );
  gi.registerSingleton<GetProjectUseCase>(
    GetProjectUseCase(gi<ProjectsRepository>()),
  );
  gi.registerSingleton<CreateProjectUseCase>(
    CreateProjectUseCase(gi<ProjectsRepository>()),
  );
  gi.registerSingleton<UpdateProjectUseCase>(
    UpdateProjectUseCase(gi<ProjectsRepository>()),
  );
  gi.registerSingleton<DeleteProjectUseCase>(
    DeleteProjectUseCase(gi<ProjectsRepository>()),
  );
  gi.registerSingleton<GetTasksUseCase>(GetTasksUseCase(gi<TasksRepository>()));
  gi.registerSingleton<GetTaskUseCase>(GetTaskUseCase(gi<TasksRepository>()));
  gi.registerSingleton<CreateTaskUseCase>(
    CreateTaskUseCase(gi<TasksRepository>()),
  );
  gi.registerSingleton<UpdateTaskUseCase>(
    UpdateTaskUseCase(gi<TasksRepository>()),
  );
  gi.registerSingleton<DeleteTaskUseCase>(
    DeleteTaskUseCase(gi<TasksRepository>()),
  );
  gi.registerSingleton<AssignTaskUseCase>(
    AssignTaskUseCase(gi<TasksRepository>(), gi<OrganizationRepository>()),
  );
  gi.registerSingleton<FilterTasksUseCase>(FilterTasksUseCase());
  gi.registerSingleton<GetTaskCommentsUseCase>(
    GetTaskCommentsUseCase(gi<TasksRepository>()),
  );
  gi.registerSingleton<GetNotificationsUseCase>(
    GetNotificationsUseCase(gi<NotificationsRepository>()),
  );
  gi.registerSingleton<MarkNotificationReadUseCase>(
    MarkNotificationReadUseCase(gi<NotificationsRepository>()),
  );
  gi.registerSingleton<AppState>(
    AppState(gi<AuthRepository>(), gi<AuthEventBus>()),
  );
  gi.registerSingleton<SessionBloc>(
    SessionBloc(
      gi<RestoreSessionUseCase>(),
      gi<LogoutUseCase>(),
      gi<AuthEventBus>(),
      gi<PreferencesService>(),
    ),
  );
  gi.registerSingleton<AppStatusCubit>(
    AppStatusCubit(
      gi<ConnectivityService>(),
      gi<PendingOperationsQueue>(),
      gi<SyncService>(),
    ),
  );
  gi.registerSingleton<AppSettingsCubit>(
    AppSettingsCubit(
      gi<PreferencesService>(),
      gi<ConnectivityService>(),
      gi<MockConfigService>(),
      gi<MockDataStore>(),
      gi<ExpireAccessTokenUseCase>(),
    ),
  );
  gi.registerFactory<AuthBloc>(
    () => AuthBloc(gi<LoginUseCase>(), gi<RegisterUseCase>()),
  );
  gi.registerFactory<DashboardBloc>(
    () => DashboardBloc(
      gi<GetProjectsUseCase>(),
      gi<GetTasksUseCase>(),
      gi<DataChangeBus>(),
    ),
  );
  gi.registerFactory<ProjectsBloc>(
    () => ProjectsBloc(
      gi<GetProjectsUseCase>(),
      gi<DeleteProjectUseCase>(),
      gi<DataChangeBus>(),
    ),
  );
  gi.registerFactory<ProjectDetailBloc>(
    () => ProjectDetailBloc(
      gi<GetProjectUseCase>(),
      gi<GetTasksUseCase>(),
      gi<DataChangeBus>(),
    ),
  );
  gi.registerFactory<ProjectFormCubit>(
    () => ProjectFormCubit(
      gi<GetProjectUseCase>(),
      gi<CreateProjectUseCase>(),
      gi<UpdateProjectUseCase>(),
      gi<DataChangeBus>(),
    ),
  );
  gi.registerFactory<TasksBloc>(
    () => TasksBloc(
      gi<GetTasksUseCase>(),
      gi<UpdateTaskUseCase>(),
      gi<DeleteTaskUseCase>(),
      gi<FilterTasksUseCase>(),
      gi<DataChangeBus>(),
    ),
  );
  gi.registerFactory<TaskDetailBloc>(
    () => TaskDetailBloc(
      gi<GetTaskUseCase>(),
      gi<GetOrgMembersUseCase>(),
      gi<GetTaskCommentsUseCase>(),
      gi<UpdateTaskUseCase>(),
      gi<AssignTaskUseCase>(),
      gi<DeleteTaskUseCase>(),
      gi<DataChangeBus>(),
    ),
  );
  gi.registerFactory<TaskFormCubit>(
    () => TaskFormCubit(
      gi<GetTaskUseCase>(),
      gi<GetProjectsUseCase>(),
      gi<GetOrgMembersUseCase>(),
      gi<CreateTaskUseCase>(),
      gi<UpdateTaskUseCase>(),
      gi<AssignTaskUseCase>(),
      gi<DataChangeBus>(),
    ),
  );
  gi.registerFactory<MembersCubit>(
    () => MembersCubit(gi<GetOrgMembersUseCase>()),
  );
  gi.registerFactory<NotificationsBloc>(
    () => NotificationsBloc(
      gi<GetNotificationsUseCase>(),
      gi<MarkNotificationReadUseCase>(),
    ),
  );
}
