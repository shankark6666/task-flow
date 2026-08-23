import 'dart:async';

/// Which slice of data just changed.
enum DataDomain {
  projects,
  tasks,
  notifications,
}

/// Announces that something was written, so screens showing that data reload.
///
/// Create and edit live on their own routes; when one of them pops, the list
/// underneath is still holding the response it fetched before the change. It
/// could re-fetch on every appearance, but that reloads far more often than
/// anything actually changes. This says precisely what changed, once, and the
/// list BLoCs listening for it refresh themselves.
///
/// Same shape as [AuthEventBus]: the data layer and the form BLoCs can announce
/// without holding a reference to any screen.
class DataChangeBus {
  final _controller = StreamController<DataDomain>.broadcast();

  Stream<DataDomain> get onChanged => _controller.stream;

  /// Listen for one domain. Creating or editing a task also moves a project's
  /// task count, so [DataDomain.tasks] implies a project refresh too.
  Stream<DataDomain> onChangedIn(DataDomain domain) => _controller.stream.where(
        (changed) =>
            changed == domain ||
            (domain == DataDomain.projects && changed == DataDomain.tasks),
      );

  void notify(DataDomain domain) => _controller.add(domain);

  void dispose() => _controller.close();
}
