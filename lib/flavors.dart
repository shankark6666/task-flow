import 'package:task_flow/config/env/env_config.dart';

/// Build flavor. The mock data layer replaces the network entirely, so the
/// only thing a flavor changes today is presentation and whether the debug
/// tooling (offline switch, forced failures, prefilled credentials) is
/// reachable. When a real API arrives, [baseUrl] is where it goes.
class Flavor {
  final String _value;

  const Flavor._(this._value);

  static const dev = Flavor._('dev');
  static const staging = Flavor._('staging');
  static const prod = Flavor._('prod');

  static Flavor get current => switch (EnvConfig.flavor.toLowerCase()) {
        'staging' => staging,
        'prod' => prod,
        _ => dev,
      };

  String get name => _value;

  String get title => switch (_value) {
        'staging' => 'TaskFlow Staging',
        'prod' => 'TaskFlow',
        _ => 'TaskFlow Dev',
      };

  /// Where the repository layer would point once the mock data source is
  /// swapped for real HTTP. Unused today, deliberately kept.
  String get baseUrl => switch (_value) {
        'staging' => 'https://staging-api.taskflow.test',
        'prod' => 'https://api.taskflow.test',
        _ => 'https://dev-api.taskflow.test',
      };

  bool get isDev => _value == 'dev';
  bool get isStaging => _value == 'staging';
  bool get isProd => _value == 'prod';

  /// Debug affordances — the connectivity switch, the forced-failure toggles
  /// and the "expire my access token" action — are hidden in release builds.
  bool get showDebugTools => _value != 'prod';
}
