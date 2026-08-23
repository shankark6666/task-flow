import 'dart:async';

import 'package:task_flow/core/services/preferences_service.dart';
import 'package:task_flow/core/services/storage_service.dart';

/// Whether the app believes it can reach its backend.
///
/// The app has no real network to lose, so connectivity is a switch a reviewer
/// can flip from Settings. Everything downstream — the client that refuses to
/// send, the repositories that fall back to cache, the banner — is written the
/// way it would be against a real connectivity plugin, so replacing this
/// implementation with `connectivity_plus` touches only this file.
abstract class ConnectivityService extends StorageService {
  bool get isOnline;
  Stream<bool> get onStatusChanged;
  Future<void> setOnline(bool value);
}

class SimulatedConnectivityService extends ConnectivityService {
  final PreferencesService _prefs;
  final _controller = StreamController<bool>.broadcast();

  bool _isOnline = true;

  SimulatedConnectivityService(this._prefs);

  @override
  Future<void> initialize() async {
    _isOnline = !(_prefs.get<bool>(PreferencesService.simulatedOffline) ?? false);
  }

  @override
  bool get isOnline => _isOnline;

  @override
  Stream<bool> get onStatusChanged => _controller.stream;

  @override
  Future<void> setOnline(bool value) async {
    if (_isOnline == value) return;
    _isOnline = value;
    await _prefs.set<bool>(PreferencesService.simulatedOffline, !value);
    _controller.add(value);
  }

  @override
  Future<void> clear() async {
    await setOnline(true);
  }

  void dispose() => _controller.close();
}
