import 'package:flutter/services.dart';

/// Reads bundled assets. Abstracted so tests can feed the data store a fixture
/// string without needing a Flutter binding or the asset bundle.
abstract class AssetLoader {
  Future<String> loadString(String path);
}

class RootBundleAssetLoader implements AssetLoader {
  const RootBundleAssetLoader();

  @override
  Future<String> loadString(String path) => rootBundle.loadString(path);
}
