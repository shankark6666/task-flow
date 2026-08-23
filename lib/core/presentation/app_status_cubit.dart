import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_flow/core/connectivity/connectivity_service.dart';
import 'package:task_flow/core/offline/pending_operation.dart';
import 'package:task_flow/core/offline/pending_operations_queue.dart';
import 'package:task_flow/core/offline/sync_service.dart';

/// The two ambient facts every screen wants to show in its chrome: whether the
/// app is online, and how much work is waiting to sync.
///
/// A cubit rather than a StreamBuilder in each page, so the shell subscribes
/// once and nothing in the widget tree touches a service directly.
class AppStatus extends Equatable {
  final bool isOnline;
  final int pendingOperations;

  const AppStatus({required this.isOnline, required this.pendingOperations});

  @override
  List<Object?> get props => [isOnline, pendingOperations];
}

class AppStatusCubit extends Cubit<AppStatus> {
  final ConnectivityService _connectivity;
  final PendingOperationsQueue _queue;
  final SyncService _sync;

  late final StreamSubscription<bool> _connectivitySubscription;
  late final StreamSubscription<List<PendingOperation>> _queueSubscription;

  AppStatusCubit(this._connectivity, this._queue, this._sync)
      : super(AppStatus(
          isOnline: _connectivity.isOnline,
          pendingOperations: _queue.length,
        )) {
    _connectivitySubscription = _connectivity.onStatusChanged.listen(
      (online) => emit(AppStatus(
        isOnline: online,
        pendingOperations: state.pendingOperations,
      )),
    );
    _queueSubscription = _queue.onChanged.listen(
      (operations) => emit(AppStatus(
        isOnline: state.isOnline,
        pendingOperations: operations.length,
      )),
    );
  }

  /// The "Retry" affordance on the offline banner: come back online and push
  /// whatever was queued.
  Future<void> retryConnection() async {
    await _connectivity.setOnline(true);
    await _sync.sync();
  }

  @override
  Future<void> close() {
    _connectivitySubscription.cancel();
    _queueSubscription.cancel();
    return super.close();
  }
}
