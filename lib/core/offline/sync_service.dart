import 'dart:async';

import 'package:task_flow/core/connectivity/connectivity_service.dart';
import 'package:task_flow/core/error/api_exception.dart';
import 'package:task_flow/core/network/api_client.dart';
import 'package:task_flow/core/offline/pending_operations_queue.dart';

/// Drains the offline outbox when connectivity comes back.
///
/// A replay that fails for a network reason is kept and retried later; one the
/// server rejects on its merits — a task deleted meanwhile, a validation error
/// — is dropped, because retrying it forever would only wedge the queue.
/// Dropped operations are reported so the UI can tell the user.
class SyncService {
  final PendingOperationsQueue _queue;
  final ApiClient _client;
  final ConnectivityService _connectivity;

  final _results = StreamController<SyncResult>.broadcast();
  StreamSubscription<bool>? _connectivitySubscription;
  bool _isSyncing = false;

  SyncService(this._queue, this._client, this._connectivity);

  Stream<SyncResult> get onSync => _results.stream;

  void start() {
    _connectivitySubscription ??= _connectivity.onStatusChanged.listen((online) {
      if (online) unawaited(sync());
    });
  }

  Future<SyncResult> sync() async {
    if (_isSyncing || _queue.isEmpty || !_connectivity.isOnline) {
      return const SyncResult(synced: 0, dropped: 0);
    }
    _isSyncing = true;
    var synced = 0;
    var dropped = 0;

    try {
      for (final operation in _queue.operations) {
        try {
          await _client.send(operation.toRequest());
          await _queue.remove(operation.id);
          synced++;
        } on NetworkException {
          break; // Offline again — keep the rest for the next attempt.
        } on RequestTimeoutException {
          break;
        } on ApiException {
          await _queue.remove(operation.id);
          dropped++;
        }
      }
    } finally {
      _isSyncing = false;
    }

    final result = SyncResult(synced: synced, dropped: dropped);
    if (result.didSomething) _results.add(result);
    return result;
  }

  void dispose() {
    _connectivitySubscription?.cancel();
    _results.close();
  }
}

class SyncResult {
  final int synced;
  final int dropped;

  const SyncResult({required this.synced, required this.dropped});

  bool get didSomething => synced > 0 || dropped > 0;
}
