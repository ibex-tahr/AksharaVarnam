import 'package:flutter/foundation.dart';

import 'app_update_service.dart';

/// Native mobile/desktop update backend stub (App Store / Play Store updates).
class PlatformUpdateBackend {
  void registerResumeListener(VoidCallback onResume) {}

  Future<RemoteVersionInfo?> fetchRemoteVersion() async => null;

  Future<void> clearAssetCachesAndReload({required String targetBuild}) async {}
}
