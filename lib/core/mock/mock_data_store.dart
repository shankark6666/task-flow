import 'dart:convert';

import 'package:task_flow/core/mock/asset_loader.dart';
import 'package:task_flow/core/services/preferences_service.dart';
import 'package:task_flow/core/services/storage_service.dart';

/// The mock backend's database.
///
/// Seeded once from the bundled JSON asset, then held in memory and mirrored to
/// local storage after every mutation — so a project created in the app is
/// still there after a restart, the way it would be if a server had stored it.
/// Rows stay as plain JSON maps on purpose: this class is the "disk", and
/// typed models belong to the layer that reads it.
class MockDataStore extends StorageService {
  static const assetPath = 'assets/mock_data/taskflow_mock_data.json';

  static const organizations = 'organizations';
  static const users = 'users';
  static const orgMembers = 'org_members';
  static const projects = 'projects';
  static const tasks = 'tasks';
  static const comments = 'comments';
  static const notifications = 'notifications';
  static const authMock = 'auth_mock';

  final AssetLoader _assetLoader;
  final PreferencesService _prefs;

  Map<String, dynamic> _db = const {};

  MockDataStore(this._assetLoader, this._prefs);

  @override
  Future<void> initialize() async {
    final persisted = _prefs.get<String>(PreferencesService.mockDatabase);
    if (persisted != null) {
      try {
        _db = jsonDecode(persisted) as Map<String, dynamic>;
        return;
      } catch (_) {
        // Corrupted local copy: fall through and re-seed from the asset.
      }
    }
    await reseedFromAsset();
  }

  /// Throws away local mutations and reloads the shipped fixture. Exposed in
  /// the debug panel so a reviewer can get back to a known state.
  Future<void> reseedFromAsset() async {
    final raw = await _assetLoader.loadString(assetPath);
    _db = jsonDecode(raw) as Map<String, dynamic>;
    await persist();
  }

  /// A live, mutable view of one collection.
  List<Map<String, dynamic>> collection(String name) =>
      ((_db[name] ??= <dynamic>[]) as List)
          .cast<Map<String, dynamic>>();

  Map<String, dynamic> object(String name) =>
      (_db[name] as Map).cast<String, dynamic>();

  Map<String, dynamic>? findById(String collectionName, String id) {
    for (final row in collection(collectionName)) {
      if (row['id'] == id) return row;
    }
    return null;
  }

  Future<void> persist() =>
      _prefs.set<String>(PreferencesService.mockDatabase, jsonEncode(_db));

  @override
  Future<void> clear() async {
    await _prefs.remove(PreferencesService.mockDatabase);
    await reseedFromAsset();
  }

  /// Ids follow the fixture's own convention so generated rows are
  /// indistinguishable from seeded ones.
  String nextId(String prefix, String collectionName) {
    var maximum = 0;
    for (final row in collection(collectionName)) {
      final id = row['id'] as String? ?? '';
      final numeric = int.tryParse(id.split('_').last);
      if (numeric != null && numeric > maximum) maximum = numeric;
    }
    return '${prefix}_${maximum + 1}';
  }
}
