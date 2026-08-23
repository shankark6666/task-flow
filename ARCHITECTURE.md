# TaskFlow — Architecture

This document explains how the app is put together and why. For setup, commands
and the reviewer's checklist of things to try, see [README.md](README.md).

---

## 1. The shape of it

Clean architecture, one module per feature, dependencies pointing inward.

```
┌───────────────────────────────────────────────────────────────┐
│  presentation      pages, widgets, BLoCs/Cubits               │
│      │  events ▲ states                                       │
│      ▼         │                                              │
│  domain            entities, use cases, repository INTERFACES │
│      ▲                                                        │
│      │  implements                                            │
│  data              models, data sources, repository IMPLs     │
└───────────────────────────────────────────────────────────────┘
              core/  transport, storage, errors, mock backend
            config/  DI graph, router (both generated)
```

The rules that keep it honest:

- **Domain imports nothing from data or presentation.** No JSON, no HTTP, no
  Flutter. `TaskEntity`, `TaskFilter`, `AssignTaskUseCase`, `TasksRepository`
  (the interface) live here.
- **Data depends on domain**, never the reverse. `TaskModel.toEntity()` maps in
  one direction only.
- **Presentation depends on domain**, and reaches data only through use cases
  resolved from the container.
- **A widget never touches a repository; a BLoC never touches JSON.**

## 2. A request, end to end

Assigning a task to someone, from the tap to the pixel:

```
TaskDetailPage
  └─ AssigneePickerSheet  ──► TaskDetailBloc.add(TaskDetailAssigneeChanged)
                                      │
                                      ▼
                              AssignTaskUseCase
                              ├─ loads org members
                              ├─ REFUSES a user outside the org (ValidationException)
                              └─ TasksRepository.assignTask(...)
                                      │
                                      ▼
                              TasksRepositoryImpl
                              ├─ TasksApi.assignTask(AssignTaskRequest)   ← data source
                              │        │
                              │        ▼
                              │   ApiClient.send(PATCH /tasks/{id}/assignee)
                              │        ├─ AuthInterceptor: attach bearer token
                              │        ├─ offline? → NetworkException
                              │        ├─ artificial 300–800ms delay
                              │        ├─ forced failure? → throw it
                              │        └─ MockBackend.handle(request)
                              │                ├─ validate token, read org + role
                              │                ├─ scope check: task in caller's org?
                              │                ├─ REFUSES a user outside the org (422)
                              │                ├─ write to MockDataStore, persist
                              │                └─ create an assignment notification
                              ├─ writes the response to LocalCacheService
                              └─ returns TaskEntity
                                      │
                                      ▼
                    TaskDetailSuccess(task, feedback: "Assignment updated")
                                      │
                                      ▼
                    the sheet closes, the avatar changes, a snack bar confirms
```

Two things to notice. The membership rule is enforced **twice** — once in the
use case, once in the backend — because the picker showing only org members is a
convenience, not a control. And the only part of that pipeline that knows the
data is fake is `MockBackend`.

## 3. The data layer

### The seam

`ApiClient` is one method:

```dart
abstract class ApiClient {
  Future<ApiResponse> send(ApiRequest request);
}
```

`MockApiClient` implements it over an in-memory backend. A `DioApiClient` would
implement it over HTTP. Data sources, repositories, use cases, BLoCs and widgets
depend on the interface and would not change.

### The pieces

| Piece | Responsibility |
|---|---|
| `MockDataStore` | The database. Seeds from the JSON asset, holds it in memory, mirrors every write to `SharedPreferences` so local changes survive a restart. |
| `MockBackend` | The server. Routing, token validation, org scoping, role checks, field validation, side effects (assignment notifications). |
| `MockApiClient` | The transport. Interceptor chain, offline refusal, artificial latency, forced failures, dispatch. |
| `AuthInterceptor` | Attaches the bearer token; on `401 token_expired`, refreshes and replays. |
| `*Api` (data sources) | Paths, verbs, payload types — the shape a Retrofit interface would take. |
| `*RepositoryImpl` | Model→entity mapping, caching, the offline queue. |
| `LocalCacheService` | Last successful payload per request key, with a timestamp. |
| `PendingOperationsQueue` | Offline mutations, persisted, replayed by `SyncService`. |

### Reads return provenance, not just data

```dart
class DataSnapshot<T> {
  final T data;
  final bool isFromCache;
  final DateTime? cachedAt;
}
```

Repositories return this instead of a bare list. A cached read is labelled all
the way to the screen ("Showing saved data — last updated 2h ago"), so nobody
acts on an hour-old list believing it is live.

### Errors are one closed family

```dart
sealed class ApiException
├── NetworkException          offline — repositories fall back to cache
├── RequestTimeoutException   408
├── UnauthorizedException     401 (code: invalid_credentials | token_expired | …)
├── ForbiddenException        403 — the role checks
├── NotFoundException         404
├── ValidationException       422 + fieldErrors, so a form can place each message
└── ServerException           500
```

Every data source throws one of these. BLoCs map them to states;
`ErrorPresenter` maps them to the sentence a user reads — once, in one place, so
the same cause reads the same way on every screen. (Login is the reason
`UnauthorizedException` carries a code: "your session expired" is the wrong
thing to tell someone who mistyped a password.)

## 4. Simulated authentication

Tokens are JWT-shaped: `mock.access.token.short_lived.<base64 payload>`, where
the payload carries `sub`, `org`, `role`, `exp`. No signature — a signature
verified by the process that minted it proves nothing. What matters is that the
token is **self-describing and expiring**, so the backend validates by reading
and the app survives a restart with no server-side session table.

```
Login ──► access token (15 min, from the fixture) + refresh token (7 days)
            │
            └─► flutter_secure_storage (Keychain / EncryptedSharedPreferences)
                  · the password is never stored
                  · tokens are never logged

Every request ──► AuthInterceptor attaches "Authorization: Bearer …"

After 15 minutes:
   request ──► 401 token_expired
            └─► interceptor POSTs /auth/refresh with the refresh token
                  ├─ success → store the new pair, replay the original request
                  │            (the screen above never learns this happened)
                  └─ failure → clear the session, AuthEventBus fires,
                               the router returns to Login
```

Three layers guard an authenticated screen, and each would be enough on its own
only for a different attacker:

1. **Router** — `AppState.goTo` sends a deep link to Login when there is no
   valid refresh token.
2. **Business logic** — `DeleteProjectUseCase` refuses a non-admin before the
   repository is called; `AssignTaskUseCase` refuses a cross-org assignee.
3. **Backend** — every request is re-checked against the token's org and role.

## 5. State management

`flutter_bloc`. BLoC where a screen has distinct intents worth naming
(`TaskStatusUpdated`, `ProjectDeleteRequested`); Cubit where the surface is a
few setters (forms, settings, members).

Every data screen uses the same five-state shape:

```dart
sealed class TasksState
├── TasksInitial
├── TasksLoading
├── TasksSuccess { allTasks, visibleTasks, filter, isFromCache, cachedAt,
│                  busyTaskId, feedback }
├── TasksEmpty   { filter, isFilteredOut, isFromCache, cachedAt }
└── TasksFailure { message, isOffline }
```

Design decisions inside that shape:

- **Empty carries why.** `isFilteredOut` lets the screen say "no matches, clear
  filters" instead of "create your first task".
- **Actions don't destroy data.** A mutation puts `ActionFeedback` on the
  success state; a refused delete shows a message and leaves the list alone.
  `ActionFeedback` carries an id so two identical messages are distinct events.
- **The unfiltered list lives in the BLoC, not only in the state.** Once a
  filter empties the list, `TasksEmpty` has nothing to widen back out from.
- **Filtering never re-queries.** `TaskFilter` is a domain value object applied
  in memory, so toggling a chip is instant and works offline.

Three app-wide singletons sit above the router: `SessionBloc` (identity, expiry,
inactivity), `AppStatusCubit` (online, pending sync count), `AppSettingsCubit`
(theme, debug panel). Everything else is a factory — a fresh instance per page,
disposed with it.

**Mutations refresh the screens that show them.** Create and edit live on their
own routes; when one pops, the list underneath is holding a stale response.
Rather than re-fetching on every appearance, `DataChangeBus` announces what
changed (`DataDomain.tasks`) and the list BLoCs listening for it reload once.

## 6. Dependency injection

`get_it`, fed by a code generator. The whole graph is declared once:

```dart
@TaskFlowApp(dependencies: [
  AsyncSingleton(classType: FlutterSecureStorageService, asType: SecureStorageService),
  FactoryProvided(classType: ApiClient),
  Singleton(classType: TasksRepositoryImpl, asType: TasksRepository),
  Factory(classType: TasksBloc),
  …
])
class AppSetup {}
```

`lib/src/generators/di_generator.dart` reads that and emits
`$setupDependencies()`, resolving each constructor's positional parameters from
the container **by type**. Adding a dependency to a class therefore never means
editing a registration — only re-running the generator.

Five registration kinds cover the real cases: `Singleton`, `LazySingleton`,
`Factory`, `AsyncSingleton` (awaits `initialize()` before registering — storage
and the data store need disk before they are usable), and `FactoryProvided` (the
caller supplies a lambda; used for `ApiClient`, which wires its own interceptors,
and `AssetLoader`, which tests replace with a fixture).

## 7. Navigation

Navigator 2.0, with `AppLink` generated from a route table:

```dart
@TaskFlowRouter(routes: [
  TaskFlowRoute(page: SplashPage, isAuthRoute: true),
  TaskFlowRoute(page: LoginPage,  isAuthRoute: true),
  TaskFlowRoute(page: ProjectDetailPage, action: RouteAction.push),
  …
])
class AppRouter {}
```

The generator infers the route name, path, title and parameters — the last from
the page's own constructor, so `ProjectDetailPage({required String projectId})`
yields `AppLink.toProjectDetail(projectId: …)` and the matching deep-link parse.
Adding a screen is: import it, add a line, regenerate.

`AppState` owns the page stack and is where the router-level auth guard lives.
Top-level destinations use `RouteAction.replace` (the stack resets, so back
never walks through tabs); details and forms `push`.

## 8. Offline

Connectivity is an interface with a simulated implementation — a switch in
Settings. Everything downstream is written as it would be against
`connectivity_plus`.

```
Read while offline:
  repository → ApiClient → NetworkException
            → LocalCacheService hit?  → DataSnapshot(isFromCache: true, cachedAt)
                                      → screen shows data + "saved data" notice
            → miss                    → offline error state with retry

Write while offline:
  status / priority / assignment → PendingOperationsQueue (persisted)
                                 → applied optimistically over cached reads
                                 → header shows "N changes waiting to sync"
  back online → SyncService replays in order
              → server rejects one on its merits → dropped, not retried forever

  create / delete / full edit → fail honestly; the user retries
```

## 9. Testing strategy

The test tree mirrors `lib/`, so tests live where the code lives.

| Level | What it uses | What it proves |
|---|---|---|
| Domain unit | Nothing | Filters, roles, validators, token lifetime |
| Use case | `mocktail` on repository **interfaces** | Authorization and membership rules hold with no UI |
| BLoC | `bloc_test` + mocked use cases | Every state path, including the ones that are awkward to reach by hand |
| Data / backend | The real stack over the real fixture | Scoping, roles, validation, caching, the offline queue |
| Widget | Real container, real mock backend | loading / empty / error / success, and the status-update interaction |
| Flow | The whole app through the UI | Login, listing, create, update, assign, offline, logout |

Two constraints the suite has to respect, both documented in the harness:

- **Build the container inside the test body.** `testWidgets` runs in a
  fake-async zone; singletons built outside it keep their futures on the real
  event loop, where `pump()` cannot drive them.
- **Never `pumpAndSettle()` on a spinner or skeleton.** They animate forever by
  design, so "settled" never arrives; pump a bounded number of frames instead.

## 10. Decisions worth defending

**A mock backend rather than mocked repositories.** Repositories returning
canned entities would have made the app trivially "work" and proven nothing
about org scoping, role enforcement or token expiry. Putting the rules in a fake
server means those behaviours are real, testable, and would survive being
re-pointed at a real API.

**Self-describing tokens.** A session table in the mock backend would have been
simpler until the first app restart, when every stored token would be
unrecognised. Encoding the claims in the token matches how a real JWT service
behaves and makes restart-restore honest.

**`DataSnapshot` instead of a boolean flag on the BLoC.** Provenance belongs to
the read, not to the reader. Carrying it from the repository means no screen has
to guess whether what it is showing is live.

**Filtering in the domain, applied in memory.** For this data size a single
fetch is right, and `TaskFilter` as a value object keeps the rule unit-testable.
For ten thousand tasks it becomes query parameters — a change confined to the
data source.

**Generated DI and routing.** They mirror the reference architecture this app
was asked to match, and both remove the class of bug where a hand-written
registration or route table drifts from the code it describes. The cost is a
`build_runner` step, which the README calls out.
