import 'package:task_flow/core/services/storage_service.dart';

/// Non-sensitive key/value storage: cached list payloads, the simulated
/// connectivity switch, theme mode, the pending-operation queue.
abstract class PreferencesService extends StorageService {
  // ── Keys ──────────────────────────────────────────────────────────────────
  static const themeMode = 'themeMode';
  static const simulatedOffline = 'simulatedOffline';
  static const simulatedFailure = 'simulatedFailure';
  static const artificialLatency = 'artificialLatency';
  static const mockDatabase = 'mockDatabase';
  static const pendingOperations = 'pendingOperations';
  static const lastActivityAt = 'lastActivityAt';

  // ── API ───────────────────────────────────────────────────────────────────
  T? get<T>(String key);
  Future<void> set<T>(String key, T value);
  Future<void> remove(String key);
  bool containsKey(String key);
}
