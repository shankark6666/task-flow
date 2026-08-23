/// Compile-time configuration. Pass with `--dart-define=FLAVOR=prod`.
///
/// There is nothing secret here — and nothing secret should ever land here.
/// The mock data layer needs no keys, and a real deployment would inject its
/// base URL the same way rather than committing it.
class EnvConfig {
  const EnvConfig._();

  static const String flavor =
      String.fromEnvironment('FLAVOR', defaultValue: 'dev');
}
