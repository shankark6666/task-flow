import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:task_flow/core/services/secure_storage_service.dart';

/// Keychain (iOS) / EncryptedSharedPreferences (Android) implementation.
///
/// A plain in-memory mirror is kept alongside so synchronous callers — the
/// router guard, the request interceptor — can ask "is there a token?" without
/// an await. The mirror is only ever populated from secure storage itself.
class FlutterSecureStorageService extends SecureStorageService {
  final FlutterSecureStorage _storage;
  final _cache = <String, String>{};

  FlutterSecureStorageService([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions.defaultOptions,
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock,
              ),
            );

  @override
  Future<void> initialize() async {
    final all = await _storage.readAll();
    _cache
      ..clear()
      ..addAll(all);
  }

  @override
  String? readSync(String key) => _cache[key];

  @override
  Future<String?> read(String key) async => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) async {
    await _storage.write(key: key, value: value);
    _cache[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    await _storage.delete(key: key);
    _cache.remove(key);
  }

  @override
  Future<void> clear() async {
    await _storage.deleteAll();
    _cache.clear();
  }
}
