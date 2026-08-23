# TaskFlow

A Flutter project-management app — organizations, projects, tasks, assignment
and notifications — built against a bundled mock JSON data layer instead of a
live backend.

The mock layer is not a shortcut around the data layer; it *is* a data layer.
Requests, responses, tokens, status codes, org scoping, role checks and field
validation all exist, and the seam where HTTP would go is a single class.
Swapping in Dio changes that class and nothing above it.

---

## Contents

- [Running it](#running-it)
- [Installing the APK](#installing-the-apk)
- [Test credentials](#test-credentials)
- [Architecture](#architecture)
- [Folder structure](#folder-structure)
- [State management](#state-management)
- [The mock data layer](#the-mock-data-layer)
- [Simulated authentication](#simulated-authentication)
- [Offline behaviour](#offline-behaviour)
- [Triggering the simulated failures](#triggering-the-simulated-failures)
- [Testing](#testing)
- [Known limitations and trade-offs](#known-limitations-and-trade-offs)

---

## Running it

Built and verified with:

| | |
|---|---|
| Flutter | 3.47.1 (stable) |
| Dart | 3.13.1 |
| Android | minSdk per Flutter default, compiled and run on Android |
| iOS | should build; not part of the acceptance criteria |

```bash
flutter pub get

# Code generation — DI graph, router, JSON serialization.
# Required after a clean clone and after editing app_setup.dart or app_router.dart.
dart run build_runner build

flutter run

flutter test                       # unit, widget and flow tests
flutter test integration_test      # on-device journeys (needs a device)

flutter build apk --release
```

`dart run build_runner build` is the one non-obvious step: the dependency graph
(`lib/config/di/app_setup.dart`), the router (`lib/config/router/app_router.dart`)
and every `*_model.dart` are generated. The generated `.g.dart` files are
committed, so a fresh clone runs without it — but re-run it after changing any
of those files.

## Installing the APK

Tagged builds are published as GitHub Releases with the APK attached, built by
CI from the tagged commit:

**https://github.com/shankark6666/task-flow/releases/latest**

Download `app-release.apk` and open it on an Android device (allow installs
from unknown sources), or `adb install app-release.apk`. It is signed with the
debug keystore, as an assignment build; a store submission would use a release
key.

To cut a new one: `git tag v1.0.1 && git push origin v1.0.1`. The workflow runs
code generation, `flutter analyze` and the full test suite before it publishes,
so a release only exists if those passed.

## Test credentials

Every account uses the password `Password123!`.

| Organization | Role | Email |
|---|---|---|
| Nimbus Digital | Admin | `ava.admin@nimbusdigital.test` |
| Nimbus Digital | Member | `marcus.member@nimbusdigital.test` |
| Harborlight Studios | Admin | `daniel.admin@harborlightstudios.test` |
| Harborlight Studios | Member | `elena.member@harborlightstudios.test` |

Sign in as a member to see role enforcement: the delete action disappears from
the project menu, and the business layer plus the mock backend both refuse a
delete that reaches them another way.

Sign in as the Harborlight admin to see org scoping: a completely different set
of projects, tasks and people.

Registration works too. It creates the user, adds them to the first
organization as a member, and signs them in. No password is stored anywhere.

## Architecture

Three layers per feature module, with dependencies pointing inward:

```
presentation  →  domain  ←  data
   (BLoC)      (entities,   (models,
                use cases,   data sources,
                repository   repository impls)
                interfaces)
```

- **Domain** knows nothing about JSON, HTTP or Flutter. Entities, use cases and
  repository *interfaces* live here.
- **Data** implements those interfaces. Models mirror the wire format and map to
  entities; data sources speak paths and verbs; repository implementations add
  caching and the offline queue.
- **Presentation** has BLoCs and widgets. A widget never touches a repository,
  and a BLoC never touches JSON.

`lib/core/` holds what every module needs — the API client and its interceptors,
storage, the cache, connectivity, the error vocabulary, the mock backend, and
shared widgets. `lib/config/` holds the two generated cross-cutting concerns:
the DI graph and the router.

A fuller walkthrough, with a diagram of a request travelling through the layers,
is in [ARCHITECTURE.md](ARCHITECTURE.md).

## Folder structure

```
lib/
├── config/
│   ├── di/              annotations + the declared object graph (generated setup)
│   ├── env/             compile-time configuration
│   └── router/          route declarations (generated AppLink), page stack, guard
├── core/
│   ├── auth/            session-expiry event bus
│   ├── cache/           last-good-response storage
│   ├── connectivity/    online/offline, simulated
│   ├── error/           the ApiException family and user-facing copy
│   ├── events/          data-change bus (mutations → list refreshes)
│   ├── mock/            the fake server: data store, backend, tokens, debug knobs
│   ├── models/          DataSnapshot (data + where it came from)
│   ├── network/         ApiClient, request/response, interceptors, routes
│   ├── offline/         pending-operation queue and sync
│   ├── presentation/    app-wide cubits and shared presentation types
│   ├── services/        secure storage, preferences (interfaces + impls)
│   ├── utils/           validators, date formatting
│   └── widgets/         shell, state views, dialogs, banners, pills, avatars
├── modules/
│   ├── auth/            login, register, splash, session
│   ├── organization/    users, members, roles
│   ├── projects/        list, detail, create/edit, delete
│   ├── tasks/           list + filters, detail, create/edit, assignment, comments
│   ├── notifications/   assignment inbox
│   ├── dashboard/       home screen (composes projects + tasks)
│   └── settings/        profile, theme, debug panel
│       └── each module: data/{models,repositories,sources/remote}
│                        domain/{entities,repositories,usecases}
│                        presentation/{bloc,pages,widgets}
├── src/generators/      the DI and router code generators
├── theme/               tokens, colours, type scale, spacing, the ThemeData
└── main.dart            entry point → main_common.dart

test/                    mirrors lib/ exactly (core/…, modules/<feature>/<layer>/…)
├── flows/               end-to-end journeys through the real app
└── helpers/             test doubles, entity builders, mocks, app harness
integration_test/        the same journeys, on a device
assets/mock_data/        the fixture
```

## State management

**BLoC / Cubit** (`flutter_bloc`), chosen over Riverpod or Provider for one
reason: the assignment asks for explicit, observable state transitions, and
sealed state classes with an event log give exactly that. BLoC where a screen
has distinct user intents worth naming as events; Cubit where the surface is a
handful of setters (forms, settings, members).

Every list screen moves through the same five states:

```dart
sealed class TasksState
├── TasksInitial     nothing asked for yet
├── TasksLoading     first load in flight
├── TasksSuccess     data, plus isFromCache / cachedAt / busyTaskId / feedback
├── TasksEmpty       nothing to show — and whether a filter caused it
└── TasksFailure     message, plus whether the cause was being offline
```

Three details that matter more than the shape:

- **Empty is not "success with zero rows."** `TasksEmpty` also knows whether a
  filter emptied it, so the screen can offer "clear filters" instead of
  "create your first task".
- **A failed action does not destroy good data.** Mutations carry an
  `ActionFeedback` on the success state, so a refused delete shows a message
  while the list stays exactly where it was.
- **Cache provenance travels with the data.** `DataSnapshot` carries
  `isFromCache` and `cachedAt` from the repository into the state and onto the
  screen, so stale data is labelled rather than passed off as live.

App-wide state is three singletons provided above the router: `SessionBloc`
(who is signed in), `AppStatusCubit` (online, pending sync count) and
`AppSettingsCubit` (theme + the debug panel). Everything else is a factory —
a fresh instance per page.

## The mock data layer

```
Repository → *Api (data source) → ApiClient ──► MockBackend ──► MockDataStore
                                     │                              │
                             AuthInterceptor              asset JSON, then
                          (token, refresh, 401)          SharedPreferences
```

- **`MockDataStore`** is the database. Seeded from
  `assets/mock_data/taskflow_mock_data.json` on first run, then held in memory
  and mirrored to local storage after every write, so a project you create is
  still there after a restart.
- **`MockBackend`** is the server. It routes `GET /projects`,
  `PATCH /tasks/{id}/assignee` and the rest, and it owns the rules: token
  validation and expiry, organization scoping, `org_admin` checks, field
  validation, and the assignment notification side effect.
- **`MockApiClient`** is the transport — the stand-in for Dio. It runs the
  interceptor chain, refuses to send when offline, waits 300–800ms like a real
  network, honours any forced failure, and hands the request to the backend.
- **`*Api` data sources** know paths, verbs and payload types, in the shape a
  Retrofit interface would take.
- **Repositories** map models to entities and decide about caching and queueing.

Request and response models are real (`LoginRequest`, `CreateTaskRequest`,
`AuthResponseModel`, …) with `json_serializable` doing the encoding, so nothing
about the models changes the day the transport does.

**Swapping in a real API** means: implement `ApiClient` over Dio, and point the
`apiClient` factory in `service_locator.dart` at it. Data sources, repositories,
use cases, BLoCs and widgets are untouched — that is what the seam is for.

## Simulated authentication

Tokens are JWT-shaped and self-describing: a base64 payload carrying subject,
org, role and expiry, prefixed with the fixture's token strings. There is no
signature, because there is no secret worth pretending about in a mock — but the
important property holds. The backend validates a token by reading it, exactly
as a real service validating a JWT would, and the app survives a restart with no
server-side session table.

1. **Login** posts to `/auth/login`. The backend matches the credential against
   `auth_mock.test_credentials` and mints an access token (15 minutes, from the
   fixture's `access_token_expires_in_seconds`) and a refresh token (7 days).
2. **Storage.** Both tokens and their expiry go into `flutter_secure_storage`
   (Keychain / EncryptedSharedPreferences). The password is used to build one
   request and then discarded. Tokens are never logged.
3. **Every request** carries `Authorization: Bearer …`, attached by
   `AuthInterceptor`.
4. **Expiry.** After 15 minutes the backend answers 401 with
   `code: token_expired`. The interceptor spends the refresh token on
   `/auth/refresh`, stores the new pair, and replays the original request. The
   screen above never learns that any of this happened.
5. **Dead refresh token.** The session is cleared and `AuthEventBus` tells the
   app, which returns to Login with an explanation.
6. **Logout** clears the tokens and the cached identity. Authenticated routes
   are then refused by the router guard, by the use cases, and by the backend.
7. **Inactivity.** Thirty minutes without interaction ends the session on the
   next launch or resume.

To watch the refresh without waiting 15 minutes: **Profile → Expire access
token**. The next request 401s, refreshes and succeeds — the only visible
evidence is that nothing went wrong.

## Offline behaviour

There is no network to lose, so connectivity is a switch: **Profile → Offline
mode**. Everything downstream is written the way it would be against
`connectivity_plus`; replacing `SimulatedConnectivityService` is a one-file
change.

While offline:

- Reads serve the last successful response from local storage, and the screen
  says so — a banner with *when* the data was fetched, not a silent stale list.
- A read with nothing cached shows the offline error state, with retry.
- Status and priority changes are queued (**bonus: pending-operations queue**),
  applied optimistically on top of whatever is displayed, and replayed when
  connectivity returns. The header shows how many changes are waiting.
- Editing a whole task, creating and deleting are *not* queued: they need a
  server-assigned id or a confirmation the user should not have to take on
  faith. They fail honestly and can be retried.
- A queued operation the server later rejects — the task was deleted meanwhile —
  is dropped rather than retried forever.

## Triggering the simulated failures

All of this is in **Profile** (debug builds only; hidden when
`--dart-define=FLAVOR=prod`).

| What to do | What happens |
|---|---|
| **Offline mode** on, then open any list | Offline banner, cached data with a "showing saved data" notice |
| **Offline mode** on, then change a task's status from the list | Change applies locally, "N changes waiting to sync" appears; turn connectivity back on to watch it drain |
| **Force a failure → Network timeout (408)** | Every request times out; lists show the error state with retry |
| **Force a failure → Server error (500)** | Lists show "Something went wrong on our side", with retry |
| **Force a failure → Not found (404)** | Detail screens show the not-found error |
| **Force a failure → Validation error (422)** | Forms show a server-side field error under the input |
| **Expire access token**, then navigate | Silent 401 → refresh → replay; the app carries on |
| **Reset mock data** | Local changes discarded, fixture reloaded |
| **Artificial delay** off | Requests resolve instantly (useful when demoing) |
| Create a project or task whose name starts with `!` | Server-side validation rejects it — a 422 rendered on the form |
| Open a task or project whose id contains `sim404` | Genuine 404 from the backend (used by the tests) |

Sign in as `marcus.member@nimbusdigital.test` to see the authorization path: the
delete action is not offered, and if the delete is reached anyway it is refused
by `DeleteProjectUseCase` and again by the backend.

## Testing

```bash
flutter test                                  # everything below
flutter test test/core                        # the mock backend, tokens, validators
flutter test test/modules                     # per-module: domain, data, blocs, pages
flutter test test/flows                       # end-to-end journeys
flutter test integration_test -d <device>     # the same journeys on a device
flutter test --coverage                       # lcov.info
```

The test tree mirrors `lib/` — `test/modules/tasks/domain/entities/…`,
`test/modules/projects/presentation/bloc/…` — so a file's tests are where the
file is.

| Layer | Approach |
|---|---|
| Domain (filters, roles, validators, tokens) | Pure unit tests, no doubles needed |
| Use cases | `mocktail` mocks of the *repository interfaces* — the point of having them |
| BLoCs | `bloc_test` + mocked use cases; every state path asserted |
| Repositories, backend, offline | The real stack over the real fixture, with in-memory storage |
| Widgets | Real DI container, real mock backend; loading / empty / error / success and the status-update interaction |
| Flows | The whole app, driven only through the UI |

Two constraints worth knowing before adding tests:

- **Boot the container inside the test body, not in `setUp`.** `testWidgets`
  runs its body in a fake-async zone; singletons built outside it keep their
  futures on the real event loop, where `tester.pump()` cannot drive them.
- **Don't `pumpAndSettle()` while a spinner or skeleton is on screen.** They
  animate forever by design, so settle never arrives. `bootTestApp` and the flow
  helpers already pump past the splash by hand.

Nothing in the suite depends on execution order or on a network.

## Known limitations and trade-offs

- **Registration joins the first organization.** The fixture has no invite or
  org-creation concept, and inventing one would not exercise anything the
  assignment asks about.
- **Members are read-only.** The fixture has no membership-mutation endpoints;
  `OrgRole.canManageMembers` exists and is enforced, but no screen calls it.
- **Comments are read-only.** They are shown on a task because the data is there;
  posting one was out of scope.
- **The offline queue covers status, priority and assignment only.** Creates need
  a server-assigned id; full edits and deletes deserve a real confirmation.
- **Tokens are unsigned.** Deliberate: a signature verified by the same process
  that mints it proves nothing. Everything else about the lifecycle is real.
- **No biometric unlock.** It needs `FlutterFragmentActivity` and platform setup
  that would not survive the reviewer's `flutter run` on an arbitrary device.
  Inactivity timeout is implemented instead.
- **Task filtering happens in memory.** The whole organization's tasks come back
  in one call, which is right for this data size and wrong for ten thousand
  tasks; a real API would take the filter as query parameters. `TaskFilter` is
  already a value object, so that change is confined to the data source.
- **No request cancellation.** The bonus asks for it; with an in-memory backend
  there is nothing to cancel, and adding a `CancellationToken` to `ApiClient`
  would be API surface serving nothing. The place it would go is `ApiRequest`.
- **No localization.** Copy is English, written inline rather than through ARB
  files. Extracting it later is mechanical; nothing computes a sentence.
- **The router is hand-rolled** (Navigator 2.0 + a code generator) rather than
  `go_router`, to mirror the reference architecture this app was asked to match.
  It gives typed navigation and deep-link parsing from one declaration; it does
  not give nested navigators or per-tab stacks.
