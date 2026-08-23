import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_flow/core/connectivity/connectivity_service.dart';
import 'package:task_flow/core/mock/mock_config_service.dart';
import 'package:task_flow/core/mock/mock_data_store.dart';
import 'package:task_flow/core/services/preferences_service.dart';
import 'package:task_flow/modules/auth/domain/usecases/auth_usecases.dart';

class AppSettingsState extends Equatable {
  final ThemeMode themeMode;
  final bool isOnline;
  final bool artificialLatency;
  final SimulatedFailure forcedFailure;
  final bool isBusy;

  /// One-shot confirmation of a debug action, cleared once shown.
  final String? message;

  const AppSettingsState({
    this.themeMode = ThemeMode.system,
    this.isOnline = true,
    this.artificialLatency = true,
    this.forcedFailure = SimulatedFailure.none,
    this.isBusy = false,
    this.message,
  });

  AppSettingsState copyWith({
    ThemeMode? themeMode,
    bool? isOnline,
    bool? artificialLatency,
    SimulatedFailure? forcedFailure,
    bool? isBusy,
    String? message,
  }) =>
      AppSettingsState(
        themeMode: themeMode ?? this.themeMode,
        isOnline: isOnline ?? this.isOnline,
        artificialLatency: artificialLatency ?? this.artificialLatency,
        forcedFailure: forcedFailure ?? this.forcedFailure,
        isBusy: isBusy ?? this.isBusy,
        message: message,
      );

  @override
  List<Object?> get props =>
      [themeMode, isOnline, artificialLatency, forcedFailure, isBusy, message];
}

/// App preferences plus the debug controls that make the mock layer reviewable:
/// the connectivity switch, the artificial latency, the forced failure, a data
/// reset, and the "expire my access token" action that demonstrates refresh.
///
/// The debug half is only rendered outside production builds — see
/// `Flavor.showDebugTools` — but it lives here rather than in the page so the
/// page stays a view.
class AppSettingsCubit extends Cubit<AppSettingsState> {
  final PreferencesService _preferences;
  final ConnectivityService _connectivity;
  final MockConfigService _mockConfig;
  final MockDataStore _dataStore;
  final ExpireAccessTokenUseCase _expireAccessToken;

  AppSettingsCubit(
    this._preferences,
    this._connectivity,
    this._mockConfig,
    this._dataStore,
    this._expireAccessToken,
  ) : super(const AppSettingsState()) {
    _hydrate();
  }

  void _hydrate() {
    final storedTheme = _preferences.get<String>(PreferencesService.themeMode);
    emit(AppSettingsState(
      themeMode: ThemeMode.values.firstWhere(
        (mode) => mode.name == storedTheme,
        orElse: () => ThemeMode.system,
      ),
      isOnline: _connectivity.isOnline,
      artificialLatency: _mockConfig.artificialLatency,
      forcedFailure: _mockConfig.forcedFailure,
    ));
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _preferences.set<String>(PreferencesService.themeMode, mode.name);
    emit(state.copyWith(themeMode: mode));
  }

  Future<void> setOnline(bool value) async {
    await _connectivity.setOnline(value);
    emit(state.copyWith(
      isOnline: value,
      message: value ? 'Back online' : 'Offline mode on',
    ));
  }

  Future<void> setArtificialLatency(bool value) async {
    await _mockConfig.setArtificialLatency(value);
    emit(state.copyWith(artificialLatency: value));
  }

  Future<void> setForcedFailure(SimulatedFailure failure) async {
    await _mockConfig.setForcedFailure(failure);
    emit(state.copyWith(
      forcedFailure: failure,
      message: failure == SimulatedFailure.none
          ? 'Requests will succeed again'
          : 'Next requests will fail: ${failure.label}',
    ));
  }

  /// Throws away local mutations and reloads the shipped fixture.
  Future<void> resetMockData() async {
    emit(state.copyWith(isBusy: true));
    await _dataStore.reseedFromAsset();
    emit(state.copyWith(isBusy: false, message: 'Mock data reset'));
  }

  /// Replaces the stored access token with an expired one. The next request
  /// gets a 401, the interceptor refreshes, and the user sees nothing — which
  /// is the point.
  Future<void> expireAccessToken() async {
    emit(state.copyWith(isBusy: true));
    try {
      await _expireAccessToken();
      emit(state.copyWith(
        isBusy: false,
        message: 'Access token expired — the next request will refresh it',
      ));
    } catch (_) {
      emit(state.copyWith(
        isBusy: false,
        message: 'Could not expire the token while offline',
      ));
    }
  }
}
