import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_update_service_io.dart'
    if (dart.library.js_interop) 'app_update_service_web.dart';

class AppBuildInfo {
  static const String version =
      String.fromEnvironment('APP_VERSION', defaultValue: '0.2.0');
  static const String buildId =
      String.fromEnvironment('APP_BUILD_ID', defaultValue: 'dev');
}

class RemoteVersionInfo {
  const RemoteVersionInfo({
    required this.version,
    required this.buildId,
    required this.builtAt,
  });

  final String version;
  final String buildId;
  final String builtAt;
}

class AppUpdateState {
  const AppUpdateState({
    this.checking = false,
    this.updateAvailable = false,
    this.applying = false,
    this.autoUpdateEnabled = true,
    this.remoteVersion,
    this.remoteBuildId,
    this.statusMessage = '',
  });

  final bool checking;
  final bool updateAvailable;
  final bool applying;
  final bool autoUpdateEnabled;
  final String? remoteVersion;
  final String? remoteBuildId;
  final String statusMessage;

  AppUpdateState copyWith({
    bool? checking,
    bool? updateAvailable,
    bool? applying,
    bool? autoUpdateEnabled,
    String? remoteVersion,
    String? remoteBuildId,
    String? statusMessage,
  }) =>
      AppUpdateState(
        checking: checking ?? this.checking,
        updateAvailable: updateAvailable ?? this.updateAvailable,
        applying: applying ?? this.applying,
        autoUpdateEnabled: autoUpdateEnabled ?? this.autoUpdateEnabled,
        remoteVersion: remoteVersion ?? this.remoteVersion,
        remoteBuildId: remoteBuildId ?? this.remoteBuildId,
        statusMessage: statusMessage ?? this.statusMessage,
      );
}

class AppUpdateNotifier extends StateNotifier<AppUpdateState> {
  AppUpdateNotifier() : super(const AppUpdateState()) {
    _init();
  }

  static const _kAutoUpdate = 'aksharavarnam_auto_update';
  final PlatformUpdateBackend _backend = PlatformUpdateBackend();

  Future<void> _init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final enabled = prefs.getBool(_kAutoUpdate) ?? true;
      state = state.copyWith(autoUpdateEnabled: enabled);
    } catch (_) {}

    _backend.registerResumeListener(() {
      checkForUpdates(autoApply: state.autoUpdateEnabled);
    });

    // Check automatically shortly after launch (auto-applies if newer build exists)
    await checkForUpdates(autoApply: state.autoUpdateEnabled);
  }

  Future<void> setAutoUpdate(bool enabled) async {
    state = state.copyWith(autoUpdateEnabled: enabled);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kAutoUpdate, enabled);
    } catch (_) {}
  }

  /// Checks `version.json` (cache-busted) & Service Worker for newer builds.
  Future<void> checkForUpdates({bool autoApply = false}) async {
    if (state.checking || state.applying) return;
    state = state.copyWith(checking: true, statusMessage: 'Checking for updates…');

    try {
      final remote = await _backend.fetchRemoteVersion();
      if (remote == null) {
        state = state.copyWith(
          checking: false,
          statusMessage:
              'Running v${AppBuildInfo.version} (${AppBuildInfo.buildId})',
        );
        return;
      }

      final hasNewer = AppBuildInfo.buildId != 'dev' &&
          remote.buildId.isNotEmpty &&
          remote.buildId != 'dev' &&
          remote.buildId != AppBuildInfo.buildId;

      if (hasNewer) {
        state = state.copyWith(
          checking: false,
          updateAvailable: true,
          remoteVersion: remote.version,
          remoteBuildId: remote.buildId,
          statusMessage:
              'Update ready: v${remote.version} (${remote.buildId})',
        );
        if (autoApply) {
          await applyUpdateNow();
        }
      } else {
        state = state.copyWith(
          checking: false,
          updateAvailable: false,
          remoteVersion: remote.version,
          remoteBuildId: remote.buildId,
          statusMessage:
              'Up to date · v${AppBuildInfo.version} (${AppBuildInfo.buildId})',
        );
      }
    } catch (_) {
      state = state.copyWith(
        checking: false,
        statusMessage: 'Offline mode · v${AppBuildInfo.version}',
      );
    }
  }

  /// Clears stale PWA asset caches & reloads into the latest release without
  /// touching saved user progress in `localStorage` / `SharedPreferences`.
  Future<void> applyUpdateNow() async {
    if (state.applying) return;
    state = state.copyWith(
      applying: true,
      statusMessage: 'Upgrading AksharaVarnam (progress preserved)…',
    );
    await _backend.clearAssetCachesAndReload();
  }
}

final appUpdateProvider =
    StateNotifierProvider<AppUpdateNotifier, AppUpdateState>((ref) {
  return AppUpdateNotifier();
});
