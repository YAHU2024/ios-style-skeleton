part of '../action.dart';

@Riverpod(keepAlive: true)
class SystemAction extends _$SystemAction {
  CoreController get _core => ref.read(coreHandlerProvider);

  @override
  void build() {}

  Future<List<Package>> getPackages() async {
    final packages = [
      for (var i = 1; i <= 20; i++)
        Package(
          packageName: 'test.example.app$i',
          label: '示例应用 $i',
          system: i.isEven,
          internet: true,
          lastUpdateTime: i,
        ),
    ];
    ref.read(packagesProvider.notifier).value = packages;
    return packages;
  }

  Future<List<String>> getChinaPackageNames() async {
    return [
      for (final p in ref.read(packagesProvider))
        if (!p.system) p.packageName,
    ];
  }

  Future<bool> isInstalledAppsPermissionGranted() async {
    return true;
  }

  Future<bool> requestInstalledAppsPermission() async {
    return true;
  }

  Future<bool> requestLocalNetworkPermission() async {
    return await app?.requestLocalNetworkPermission() ?? true;
  }

  Future<bool?> openAppSettings() async {
    return app?.openAppSettings();
  }

  Future<bool?> openCertificateSettings({bool userCredentials = false}) async {
    return app?.openCertificateSettings(userCredentials: userCredentials);
  }

  Future<void> handleExit([bool needSave = true]) async {
    ref.read(currentPageLabelProvider.notifier).toPage(PageLabel.dashboard);
  }

  @protected
  Duration get exitWatchdogDuration => const Duration(seconds: 3);

  @protected
  Future<void> cleanupExitResources(bool needSave) async {
    final saveOperation = needSave ? _savePreferencesSafely() : null;
    final tray = trayPort;
    if (tray != null) {
      await tray.shutdown().onError<Object>((error, stackTrace) {
        commonPrint.log(
          'Tray shutdown failed: ${compactError(error)}',
          logLevel: LogLevel.error,
        );
      });
    }
    await Future.wait([?saveOperation, bootGuard.markClosed()]);
  }

  @protected
  Future<void> restoreSystemProxy() async {
    await systemProxyQueue?.close();
  }

  Future<void> _savePreferencesSafely() async {
    try {
      await savePreferences();
    } catch (error) {
      commonPrint.log(
        'Preferences save failed: ${compactError(error)}',
        logLevel: LogLevel.error,
      );
    }
  }

  @protected
  Future<void> savePreferences() async {
    final port = windowPort;
    if (port != null) {
      try {
        final current = ref.read(windowSettingProvider);
        final geometry = await port.captureNormalGeometry(current);
        if (geometry != null) {
          ref.read(windowSettingProvider.notifier).value = geometry;
        }
      } catch (error) {
        commonPrint.log(
          'Window geometry capture failed: ${compactError(error)}',
          logLevel: LogLevel.warning,
        );
      }
    }
    await preferences.saveConfig(ref.read(configProvider));
  }

  @protected
  Future<void> closeWindow() async {
    await windowPort?.close();
  }

  @protected
  Future<void> closeCore() async {
    await ref.read(usageActionProvider.notifier).collectLast();
    await _core.close();
    commonPrint.log('exit');
  }

  @protected
  Future<void> exitApplication() async {
    await system.exit();
    windowPort?.forceExit();
  }

  Future<void> handleClose([bool exit = true]) async {
    if (ref.read(appSettingProvider).minimizeOnExit || !exit) {
      if (system.isDesktop) {
        await _savePreferencesSafely();
      }
      await app?.moveTaskToBack();
      await windowPort?.hide();
    } else {
      await handleExit();
    }
  }

  Future<void> updateVisible() async {
    await windowPort?.toggle();
  }

  void updateTun() {
    ref
        .read(patchClashConfigProvider.notifier)
        .update((state) => state.copyWith.tun(enable: !state.tun.enable));
  }

  void updateSystemProxy() {
    ref
        .read(networkSettingProvider.notifier)
        .update((state) => state.copyWith(systemProxy: !state.systemProxy));
  }

  Future<void> copyProxyEnv() async {
    final port = ref.read(
      patchClashConfigProvider.select((state) => state.mixedPort),
    );
    await Clipboard.setData(
      ClipboardData(text: proxyEnvCommand(port, isWindows: system.isWindows)),
    );
  }

  void updateAutoLaunch() {
    ref
        .read(appSettingProvider.notifier)
        .update((state) => state.copyWith(autoLaunch: !state.autoLaunch));
  }

  /// Logs a tray the platform refuses rather than throwing, as the first
  /// show at startup has no caller to report to.
  Future<void> updateTray() async {
    try {
      await trayPort?.update(
        trayState: ref.read(trayStateProvider),
        traffic: ref.read(
          trafficsProvider.select(
            (state) => state.list.safeLast(const Traffic()),
          ),
        ),
        read: globalState.container.read,
      );
    } catch (error) {
      commonPrint.log(
        'Tray operation failed: ${compactError(error)}',
        logLevel: LogLevel.error,
      );
    }
  }

  Future<void> updateLocalIp() async {
    await Future.delayed(commonDuration);
    ref.read(localIpProvider.notifier).value = '192.0.2.10';
  }
}
