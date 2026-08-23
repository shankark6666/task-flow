import 'dart:async';
import 'dart:math';

import 'package:task_flow/core/services/preferences_service.dart';
import 'package:task_flow/core/services/storage_service.dart';

/// A failure a reviewer can force from the debug panel so the error states can
/// actually be seen. Each maps to the exception a real client would surface.
enum SimulatedFailure {
  none('Off'),
  timeout('Network timeout (408)'),
  serverError('Server error (500)'),
  notFound('Not found (404)'),
  validation('Validation error (422)');

  final String label;
  const SimulatedFailure(this.label);

  static SimulatedFailure fromName(String? name) =>
      SimulatedFailure.values.firstWhere(
        (f) => f.name == name,
        orElse: () => SimulatedFailure.none,
      );
}

/// Runtime knobs for the mock backend: how slow it is and how it fails.
///
/// This exists because a mock data layer that always succeeds instantly makes
/// loading and error states unreviewable. Everything here is debug-only and is
/// hidden in release builds.
class MockConfigService extends StorageService {
  static const _minLatencyMs = 300;
  static const _maxLatencyMs = 800;

  final PreferencesService _prefs;
  final Random _random;
  final _changes = StreamController<void>.broadcast();

  bool _artificialLatency = true;
  SimulatedFailure _forcedFailure = SimulatedFailure.none;

  MockConfigService(this._prefs, {Random? random})
      : _random = random ?? Random();

  @override
  Future<void> initialize() async {
    _artificialLatency =
        _prefs.get<bool>(PreferencesService.artificialLatency) ?? true;
    _forcedFailure = SimulatedFailure.fromName(
      _prefs.get<String>(PreferencesService.simulatedFailure),
    );
  }

  Stream<void> get onChanged => _changes.stream;

  bool get artificialLatency => _artificialLatency;

  SimulatedFailure get forcedFailure => _forcedFailure;

  /// 300–800ms, the band a real request on a decent connection lands in.
  Duration get nextDelay => _artificialLatency
      ? Duration(
          milliseconds:
              _minLatencyMs + _random.nextInt(_maxLatencyMs - _minLatencyMs),
        )
      : Duration.zero;

  Future<void> setArtificialLatency(bool value) async {
    _artificialLatency = value;
    await _prefs.set<bool>(PreferencesService.artificialLatency, value);
    _changes.add(null);
  }

  Future<void> setForcedFailure(SimulatedFailure failure) async {
    _forcedFailure = failure;
    await _prefs.set<String>(PreferencesService.simulatedFailure, failure.name);
    _changes.add(null);
  }

  @override
  Future<void> clear() async {
    await setArtificialLatency(true);
    await setForcedFailure(SimulatedFailure.none);
  }

  void dispose() => _changes.close();
}
