import 'dart:async';
import 'package:fl_clash/bootstrap.dart' show showSampleEvent;
import 'package:fl_clash/features/ip_quality/ip_quality_sheet.dart';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/common.dart';
import 'package:fl_clash/providers/action.dart';
import 'package:fl_clash/providers/app.dart';
import 'package:fl_clash/providers/config.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/dashboard/widgets/live_status.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class DeveloperView extends ConsumerWidget {
  const DeveloperView({super.key});

  Widget _getDeveloperList(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    return generateSection(
      title: appLocalizations.options,
      items: [
        ListItem(
          title: Text(appLocalizations.messageTest),
          onTap: () {
            for (final level in BannerLevel.values) {
              dialogs.showBanner(
                '${level.name}: ${appLocalizations.messageTestTip}',
                level: level,
              );
            }
          },
        ),
        ListItem(
          title: Text(appLocalizations.logsTest),
          onTap: () {
            for (int i = 0; i < 1000; i++) {
              ref
                  .read(logsProvider.notifier)
                  .add(
                    Log.app(
                      '[$i]${generateRandomString(maxLength: 200, minLength: 20)}',
                    ),
                  );
            }
          },
        ),
        if (globalState.canCrashCore)
          ListItem(
            title: Text(appLocalizations.crashTest),
            onTap: () async {
              final coreAction = ref.read(coreActionProvider.notifier);
              final res = await dialogs.showMessage(
                message: TextSpan(text: appLocalizations.confirmForceCrashCore),
                destructive: true,
              );
              if (res != true) {
                return;
              }
              unawaited(coreAction.crash());
            },
          ),
        if (selfUpdateAsset != null)
          ListItem(
            title: Text(appLocalizations.updateDownloadTest),
            onTap: () => unawaited(
              ref.read(updateActionProvider.notifier).testDownload(),
            ),
          ),
        ListItem(
          title: Text(appLocalizations.liveStatusTest),
          onTap: () => showLiveStatusPreview(context),
        ),
        ListItem(
          title: Text(appLocalizations.clearData),
          onTap: () async {
            final storeAction = ref.read(storeActionProvider.notifier);
            final res = await dialogs.showMessage(
              message: TextSpan(text: appLocalizations.confirmClearAllData),
              destructive: true,
              confirmText: appLocalizations.clearData,
            );
            if (res != true) {
              return;
            }
            await storeAction.handleClear();
            if (context.mounted) dialogs.showBanner('已重置示例订阅、备份与首页布局');
          },
        ),
        ListItem(
          title: Text(appLocalizations.pruneCache),
          onTap: () async {
            await ref.read(storeActionProvider.notifier).shakingStore();
            if (context.mounted) dialogs.showBanner('离线示例没有磁盘缓存');
          },
        ),
        ListItem(
          title: const Text('IP 质量测试'),
          onTap: () => showIpQualitySheet(context, ip: '192.0.2.99'),
        ),
        ListItem(
          title: const Text('外链提示测试'),
          onTap: () => showSampleEvent('event'),
        ),
        ListItem(
          title: const Text('首次声明测试'),
          onTap: () => showSampleEvent('consent'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, ref) {
    final appLocalizations = context.appLocalizations;
    final enable = ref.watch(
      appSettingProvider.select((state) => state.developerMode),
    );
    return BaseScaffold(
      title: appLocalizations.developerMode,
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 16 + context.bottomInset,
        ),
        children: [
          generateSection(
            items: [
              ListItem.toggle(
                title: Text(appLocalizations.developerMode),
                value: enable,
                onChanged: (value) {
                  ref
                      .read(appSettingProvider.notifier)
                      .update((state) => state.copyWith(developerMode: value));
                },
              ),
            ],
          ),
          _getDeveloperList(context, ref),
        ],
      ),
    );
  }
}
