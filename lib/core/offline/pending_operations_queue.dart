import 'dart:async';
import 'dart:convert';

import 'package:task_flow/core/offline/pending_operation.dart';
import 'package:task_flow/core/services/preferences_service.dart';
import 'package:task_flow/core/services/storage_service.dart';

/// The offline outbox.
///
/// Persisted, so closing the app with unsynced work does not lose it. Ordered,
/// so two edits to the same task replay in the order they were made.
class PendingOperationsQueue extends StorageService {
  final PreferencesService _prefs;
  final _changes = StreamController<List<PendingOperation>>.broadcast();

  List<PendingOperation> _operations = const [];

  PendingOperationsQueue(this._prefs);

  @override
  Future<void> initialize() async {
    final raw = _prefs.get<String>(PreferencesService.pendingOperations);
    if (raw == null) return;
    try {
      _operations = (jsonDecode(raw) as List)
          .map((row) => PendingOperation.fromJson(
                (row as Map).cast<String, dynamic>(),
              ))
          .toList();
    } catch (_) {
      _operations = const [];
    }
  }

  List<PendingOperation> get operations => List.unmodifiable(_operations);

  bool get isEmpty => _operations.isEmpty;

  int get length => _operations.length;

  Stream<List<PendingOperation>> get onChanged => _changes.stream;

  /// Every queued change for one task, oldest first.
  Iterable<PendingOperation> forTask(String taskId) =>
      _operations.where((op) => op.taskId == taskId);

  Future<void> enqueue(PendingOperation operation) async {
    _operations = [..._operations, operation];
    await _persist();
  }

  Future<void> remove(String operationId) async {
    _operations = _operations.where((op) => op.id != operationId).toList();
    await _persist();
  }

  @override
  Future<void> clear() async {
    _operations = const [];
    await _persist();
  }

  Future<void> _persist() async {
    await _prefs.set<String>(
      PreferencesService.pendingOperations,
      jsonEncode(_operations.map((op) => op.toJson()).toList()),
    );
    _changes.add(operations);
  }

  void dispose() => _changes.close();
}
