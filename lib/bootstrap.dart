import 'demo_settings.dart';
import 'dart:typed_data';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'common/common.dart';
import 'database/database.dart';
import 'enum/enum.dart';
import 'models/models.dart';
import 'providers/providers.dart';
import 'samples.dart';
import 'state.dart';
import 'views/navigation.dart';
import 'views/disclaimer.dart';
import 'features/ip_quality/ip_quality_sheet.dart';

ProviderContainer referenceContainer({
  bool floating = true,
  bool? empty,
  String scene = scenario,
}) {
  final isEmpty = empty ?? scene == 'empty';
  final count = isEmpty
      ? 0
      : scene == 'single'
      ? 1
      : scene == 'many'
      ? 48
      : 12;
  navigationPort = navigation;

  globalState
    ..appEnv = 'stable'
    ..packageInfo = PackageInfo(
      appName: appName,
      packageName: 'local.reference.capturec3',
      version: '0.4.0',
      buildNumber: '5',
    );
  final config = demoSettings(scene, floating: floating, isEmpty: isEmpty);
  final state = AppState(
    brightness: Brightness.light,
    version: 36,
    viewSize: Size.zero,
    requests: ConnectionLog(maxRequestsLength).poll(
      [
        for (var i = 1; i <= count; i++)
          TrackerInfo(
            id: i,
            dnsQueries: [i],
            start: DateTime.utc(2026, 12, 16, 8, 0, i),
            metadata: Metadata(network: 'tcp', host: '$i.example.test'),
            chains: const ['Beta'],
            rule: 'MATCH',
            rulePayload: '',
            download: i * 1024,
          ),
      ],
      Int64List.fromList(List.generate(count, (i) => i + 1)),
      DateTime.utc(2026, 12, 16, 8, 1),
    ),
    logs: FixedList(
      maxLogsLength,
      list: [
        for (var i = 0; i < (count == 12 ? 20 : count); i++)
          Log(
            dateTime: '2026-12-16 12:00:00',
            payload: '本地记录 $i · example.test',
          ),
      ],
    ),
    traffics: FixedList(
      trafficSampleLength,
      list: [
        for (var i = 1; i < 12; i++) Traffic(up: i * 1024, down: i * 8192),
      ],
    ),
    totalTraffic: const Traffic(up: 524288, down: 16777216),
    systemUiOverlayStyle: const SystemUiOverlayStyle(),
  );
  final c = ProviderContainer(
    overrides: [
      sampleSceneProvider.overrideWithValue(scene),
      ...buildAppStateOverrides(state),
      ...buildConfigOverrides(config),
    ],
  );
  globalState.container = c;
  c
      .read(dynamicColorProvider.notifier)
      .seed(
        lightSeed: null,
        darkSeed: null,
        accentColor: const Color(defaultPrimaryColor),
      );
  c.read(profilesProvider.notifier).reorder(isEmpty ? [] : profilesFor(scene));
  c.read(dnsQueriesProvider.notifier).addQueries([
    for (var i = 1; i <= count; i++)
      DnsQuery(
        id: i,
        domain: 'dns$i.example.test',
        type: 'A',
        answers: ['192.0.2.$i'],
        time: DateTime.utc(2026, 12, 16, 8, 0, i),
      ),
  ]);
  loadAppLocalizations(const Locale('zh'));
  c.listen(profilesProvider, (before, after) {
    if (after.isEmpty) {
      debouncer.cancel(FunctionTag.updateGroups);
      c.read(groupsProvider.notifier).value = [];
    } else if (before?.isEmpty == true && c.read(initProvider)) {
      c.read(groupsProvider.notifier).value = c.read(sampleGroupsProvider);
    }
  });
  c.listen(needUpdateGroupsProvider, (prev, next) {
    if (prev != next &&
        c.read(initProvider) &&
        c.read(profilesProvider).isNotEmpty) {
      c.read(proxiesActionProvider.notifier).updateGroupsDebounce();
    }
  });
  return c;
}

Future<void> seedProfiles() async {
  if (scenario == 'empty') return;
  final timestamp = DateTime.utc(2026, 12, 16, 8);
  await database
      .into(database.scripts)
      .insert(
        Script(
          id: 11,
          label: '本地示例',
          url: 'https://sample.invalid/text',
          lastUpdateTime: timestamp,
        ).toCompanion(),
      );
  await database
      .into(database.iconSets)
      .insert(
        const IconSet(
          id: 12,
          name: '示例图标',
          url: 'https://sample.invalid/icons',
          icons: [IconSetIcon(name: '缺图示例', url: '')],
        ).toCompanion(),
      );
  await database
      .into(database.clashProviders)
      .insert(
        const ClashProvider(
          id: 13,
          label: '示例资源',
          url: 'https://sample.invalid/resource',
        ).toCompanion(),
      );
  await database
      .into(database.mitmModules)
      .insert(
        MitmModule(
          id: 14,
          name: '示例模块',
          enabled: false,
          lastUpdateTime: timestamp,
        ).toCompanion(),
      );
  await resetSampleProfiles(scenario);
}

Future<void> resetSampleProfiles(String scene) async {
  await database.transaction(() async {
    await database.delete(database.profiles).go();
    for (final profile in profilesFor(scene)) {
      await database.profiles.put(profile.toCompanion());
    }
  });
}

void finishLoading(ProviderContainer c, {String scene = scenario}) {
  if (c.read(profilesProvider).isNotEmpty) {
    c.read(groupsProvider.notifier).value = c.read(sampleGroupsProvider);
  }
  if (scene == 'many') {
    c.read(providersProvider.notifier).value = [
      ExternalProvider(
        name: '外部示例',
        path: providerPath,
        type: 'Proxy',
        count: 3,
        vehicleType: 'HTTP',
        updateAt: DateTime.utc(2026, 12, 16),
      ),
    ];
  }
  if (scene == 'devices') c.read(runTimeProvider.notifier).value = 184;
  c.read(coreStatusProvider.notifier).value = CoreStatus.disconnected;
  c.read(initProvider.notifier).value = true;
}

Future<void> showSampleEvent(String scene) async {
  switch (scene) {
    case 'consent':
      if (!await requestDisclaimerConsent()) {
        dialogs.showBanner('已取消，继续浏览本地示例');
      }
    case 'recovery':
      await dialogs.showAlert(
        title: currentAppLocalizations.launchInterrupted,
        dismissible: false,
        message: TextSpan(text: currentAppLocalizations.launchInterruptedTip),
      );
    case 'corrupt':
      await dialogs.showMessage(
        title: currentAppLocalizations.tip,
        message: TextSpan(text: currentAppLocalizations.cacheCorrupt),
      );
    case 'reset':
      dialogs.showMixedPortReset(-1, 7890);
    case 'event':
      final accepted = await dialogs.showMessage(
        title: currentAppLocalizations.externalLink,
        message: const TextSpan(text: 'https://sample.invalid/demo'),
      );
      if (accepted == true) dialogs.showBanner('本地示例已更新');
    case 'quality':
      await showIpQualitySheet(
        globalState.navigatorKey.currentContext!,
        ip: '192.0.2.1',
      );
  }
}
