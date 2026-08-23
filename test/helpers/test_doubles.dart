import 'dart:io';

import 'package:task_flow/core/mock/asset_loader.dart';
import 'package:task_flow/core/services/preferences_service.dart';
import 'package:task_flow/core/services/secure_storage_service.dart';

/// Reads the real fixture straight off disk.
///
/// Unit tests get the same JSON the app ships with — a fixture that drifts from
/// the shipped one would let tests pass on data the app never sees.
class FileAssetLoader implements AssetLoader {
  const FileAssetLoader();

  @override
  Future<String> loadString(String path) => File(path).readAsString();
}

/// Returns whatever it is given, regardless of path. For tests that want to
/// control the data rather than use the fixture.
class StringAssetLoader implements AssetLoader {
  final String contents;

  const StringAssetLoader(this.contents);

  @override
  Future<String> loadString(String path) async => contents;
}

class InMemoryPreferencesService extends PreferencesService {
  final Map<String, Object?> values = {};

  @override
  Future<void> initialize() async {}

  @override
  T? get<T>(String key) => values[key] as T?;

  @override
  Future<void> set<T>(String key, T value) async => values[key] = value;

  @override
  bool containsKey(String key) => values.containsKey(key);

  @override
  Future<void> remove(String key) async => values.remove(key);

  @override
  Future<void> clear() async => values.clear();
}

class InMemorySecureStorageService extends SecureStorageService {
  final Map<String, String> values = {};

  @override
  Future<void> initialize() async {}

  @override
  String? readSync(String key) => values[key];

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);

  @override
  Future<void> clear() async => values.clear();
}
