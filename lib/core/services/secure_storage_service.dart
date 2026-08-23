import 'package:task_flow/core/services/storage_service.dart';

/// Keychain / Keystore-backed storage. Only the session tokens and their
/// expiry live here — never a password, and never anything logged.
abstract class SecureStorageService extends StorageService {
  // ── Keys ──────────────────────────────────────────────────────────────────
  static const accessToken = 'accessToken';
  static const refreshToken = 'refreshToken';

  /// Millisecond epoch at which the access token stops being accepted.
  static const accessTokenExpiresAt = 'accessTokenExpiresAt';
  static const refreshTokenExpiresAt = 'refreshTokenExpiresAt';

  /// The identity behind the session, cached so the splash screen can restore
  /// a session without a round trip.
  static const sessionUser = 'sessionUser';

  // ── API ───────────────────────────────────────────────────────────────────

  /// Synchronous read from the in-memory mirror populated by [initialize].
  /// Router guards and request interceptors need an answer without awaiting.
  String? readSync(String key);

  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}
