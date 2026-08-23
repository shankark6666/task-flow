import 'dart:convert';

import 'package:task_flow/core/services/preferences_service.dart';

/// One cached read, with the moment it was fetched.
class CacheEntry {
  final Object? payload;
  final DateTime cachedAt;

  const CacheEntry({required this.payload, required this.cachedAt});
}

/// Stores the last successful payload for a given request so the app has
/// something to show when it goes offline.
///
/// Deliberately dumb: it stores JSON exactly as the data source produced it,
/// which means the repository decodes cached bytes with the same model code it
/// uses for live ones. No second parsing path to keep in sync.
class LocalCacheService {
  static const _prefix = 'cache::';

  final PreferencesService _prefs;

  LocalCacheService(this._prefs);

  // ── Cache keys ─────────────────────────────────────────────────────────────
  static String projects(String orgId) => 'projects::$orgId';
  static String project(String projectId) => 'project::$projectId';
  static String tasks(String orgId, String projectId) =>
      'tasks::$orgId::$projectId';
  static String task(String taskId) => 'task::$taskId';
  static String members(String orgId) => 'members::$orgId';
  static String notifications(String userId) => 'notifications::$userId';
  static String comments(String taskId) => 'comments::$taskId';

  Future<void> write(String key, Object? payload) => _prefs.set<String>(
        '$_prefix$key',
        jsonEncode({
          'cached_at': DateTime.now().toIso8601String(),
          'payload': payload,
        }),
      );

  CacheEntry? read(String key) {
    final raw = _prefs.get<String>('$_prefix$key');
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return CacheEntry(
        payload: decoded['payload'],
        cachedAt: DateTime.parse(decoded['cached_at'] as String),
      );
    } catch (_) {
      // A cache that cannot be read is a cache miss, never a crash.
      return null;
    }
  }

  Future<void> remove(String key) => _prefs.remove('$_prefix$key');
}
