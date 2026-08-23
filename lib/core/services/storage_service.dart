/// Common contract for storage services. Every implementation must have
/// [initialize] awaited once at startup, before any read or write.
abstract class StorageService {
  Future<void> initialize();
  Future<void> clear();
}
