import 'dart:async';
import 'package:fl_clash/features/connection/mitm_exchange_detail.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/ip_quality.dart';
import 'package:fl_clash/views/proxies/group_tabs.dart';
import 'package:fl_clash/views/proxies/providers.dart';
import 'package:fl_clash/views/dashboard/edit.dart';
import 'package:fl_clash/pages/error.dart';
import 'package:fl_clash/features/ip_quality/ip_quality_sheet.dart';
import 'package:fl_clash/features/connection/dns_query_detail.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/main.dart' show buildAppRoot;

import 'package:fl_clash/features/form/form_page.dart';
import 'package:fl_clash/views/theme_color.dart';
import 'package:fl_clash/views/usage/usage_all.dart';
import 'package:fl_clash/models/usage_period.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/database/usage.dart';
import 'package:fl_clash/features/connection/tracker_info_detail.dart';
import 'package:fl_clash/views/dashboard/widgets/live_status.dart';
import 'package:fl_clash/views/dashboard/widgets/live_status_deck.dart';
import 'package:fl_clash/views/profiles/custom/groups.dart';
import 'plugins/code_forge/support.dart' show initEditorNative;
import 'package:fl_clash/pages/scan.dart';
import 'package:fl_clash/views/dashboard/status_settings.dart';
import 'package:fl_clash/views/profiles/preview.dart';
import 'package:fl_clash/views/profiles/custom/custom_proxies.dart';
import 'package:fl_clash/views/proxies/proxies.dart';
import 'package:fl_clash/bootstrap.dart';
import 'package:fl_clash/samples.dart';
import 'package:fl_clash/state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/prism_ui.dart';
import 'reference_test.dart' show frames, launch;
import 'package:fl_clash/views/dashboard/widgets/profile_detail.dart';
import 'package:fl_clash/views/profiles/edit.dart';
import 'package:fl_clash/views/tools.dart';
import 'package:fl_clash/views/connection/requests.dart';
import 'package:fl_clash/views/logs.dart';
import 'package:fl_clash/views/resources.dart';
import 'package:fl_clash/views/usage/usage.dart';
import 'package:fl_clash/views/theme.dart';
import 'package:fl_clash/views/font_family.dart';
import 'package:fl_clash/views/config/general.dart';
import 'package:fl_clash/views/config/network.dart';
import 'package:fl_clash/views/config/advanced.dart';
import 'package:fl_clash/views/config/dns.dart';
import 'package:fl_clash/views/config/rules.dart';
import 'package:fl_clash/views/config/filters.dart';
import 'package:fl_clash/views/config/scripts.dart';
import 'package:fl_clash/views/config/sniffer.dart';
import 'package:fl_clash/views/config/mitm.dart';
import 'package:fl_clash/views/config/ntp.dart';
import 'package:fl_clash/views/config/icon_sets.dart';
import 'package:fl_clash/views/config/providers.dart';
import 'package:fl_clash/views/config/user_agents.dart';
import 'package:fl_clash/views/config/on_demand.dart';
import 'package:fl_clash/views/config/tailscale.dart';
import 'package:fl_clash/views/backup_and_restore.dart';
import 'package:fl_clash/views/access.dart';
import 'package:fl_clash/views/about.dart';
import 'package:fl_clash/views/disclaimer.dart';
import 'package:fl_clash/views/developer.dart';
import 'package:fl_clash/views/profiles/profiles.dart';
import 'package:fl_clash/views/profiles/custom/custom.dart';
import 'package:fl_clash/views/config/mitm_modules.dart';

void main() {
  setUpAll(initEditorNative);
  setUpAll(seedProfiles);
  testWidgets('H03 status deck', (t) async {
    await launch(t);
    showLiveStatusPreview(t.element(find.byType(NavigationDock)));
    await frames(t, 750);
    expect(find.byType(LiveStatusDeck), findsWidgets);
    await t.binding.handlePopRoute();
    await frames(t, 750);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('G03 resize and empty navigation', (t) async {
    final c = await launch(t);
    expect(c.read(isMobileViewProvider), isTrue);
    t.view.physicalSize = const Size(890, 844);
    await frames(t, 700);
    expect(c.read(isMobileViewProvider), isFalse);
    t.view.physicalSize = const Size(390, 844);
    await frames(t, 700);
    expect(c.read(isMobileViewProvider), isTrue);
    c.read(profilesProvider.notifier).reorder([]);
    await frames(t, 700);
    expect(c.read(groupsProvider), isEmpty);
    c.read(profilesProvider.notifier).reorder(sampleProfiles);
    await frames(t, 700);
    expect(c.read(groupsProvider), isNotEmpty);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('G01 error exit callback', (t) async {
    var exit = false;
    await t.pumpWidget(
      InitErrorApp(
        error: 'local',
        stack: StackTrace.empty,
        onClearData: () async {},
        onExit: () async {
          exit = true;
        },
      ),
    );
    await frames(t, 500);
    expect(find.byType(InitErrorScreen), findsOneWidget);
    await t.tap(find.text(currentAppLocalizations.exit).last);
    await frames(t, 550);
    expect(exit, isTrue);
    await t.pumpWidget(const SizedBox());
  });
  for (final name in ['event', 'corrupt', 'recovery', 'consent', 'reset']) {
    testWidgets('G02 G04 X05 $name', (t) async {
      await launch(t);
      final done = showSampleEvent(name);
      await frames(t, 750);
      final l = currentAppLocalizations;
      if (name == 'reset') {
        expect(find.textContaining('7890', findRichText: true), findsWidgets);
      } else {
        if (name == 'event') {
          expect(
            find.textContaining('sample.invalid', findRichText: true),
            findsWidgets,
          );
        }
        if (name == 'consent') {
          expect(find.byType(DisclaimerView), findsOneWidget);
        }
        await t.tap(
          find
              .text(name == 'consent' ? l.exit : l.confirm, findRichText: true)
              .last,
        );
      }
      await frames(t, 650);
      await done;
      await frames(t, 4500);
      await t.pumpWidget(const SizedBox());
    });
  }
  testWidgets('H02 edit and return', (t) async {
    await launch(t);
    Finder action(String s) => find.byWidgetPredicate(
      (w) => w is AppBarActionButton && w.data.tooltip == s,
    );
    await t.tap(action(currentAppLocalizations.edit).first);
    await frames(t, 750);
    expect(find.byType(DashboardEditBadge), findsWidgets);
    await t.tap(action(currentAppLocalizations.done).first);
    await frames(t, 750);
    expect(find.byType(DashboardEditBadge), findsNothing);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('X03 X06 score refresh and switch', (t) async {
    final c = await launch(t);
    const ip = '192.0.2.99';
    unawaited(
      showIpQualitySheet(t.element(find.byType(NavigationDock)), ip: ip),
    );
    await frames(t, 950);
    expect(c.read(ipQualityProvider(ip)).error, isNotNull);
    c.invalidate(ipQualityProvider(ip));
    await frames(t, 600);
    expect(c.read(ipQualityProvider(ip)).value?.ip, ip);
    final before = c.read(appSettingProvider).hideIp;
    final toggle = find.text(
      currentAppLocalizations.hideIp,
      findRichText: true,
    );
    for (var i = 0; i < 5 && toggle.hitTestable().evaluate().isEmpty; i++) {
      await t.drag(find.byType(ListView).last, const Offset(0, -230));
      await frames(t, 400);
    }
    await t.tap(toggle.hitTestable().last);
    await frames(t, 400);
    expect(c.read(appSettingProvider).hideIp, !before);
    await t.binding.handlePopRoute();
    await frames(t, 700);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('P02 P03 tab overflow and provider update', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPhysicalSize);
    final c = referenceContainer(scene: 'many');
    addTearDown(c.dispose);
    await t.pumpWidget(buildAppRoot(c));
    await frames(t, 750);
    finishLoading(c, scene: 'many');
    await t.tap(find.text('代理', findRichText: true).last);
    await frames(t, 850);
    expect(t.widget<GroupTabs>(find.byType(GroupTabs)).groups.length, 10);
    await t.drag(find.byType(GroupTabs), const Offset(-230, 0));
    await frames(t, 650);
    unawaited(
      BaseNavigator.push<void>(
        globalState.navigatorKey.currentContext!,
        const ProfileDetailSheet(),
      ),
    );
    await frames(t, 650);
    expect(find.byType(ExternalProvidersSliver), findsOneWidget);
    final p = c.read(providersProvider).single;
    final operation = c
        .read(proxiesActionProvider.notifier)
        .updateProvider(p, showLoading: true);
    expect(c.read(updatingKeysProvider), isNotEmpty);
    await frames(t, 450);
    await operation;
    expect(c.read(updatingKeysProvider), isEmpty);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('R08 HTTP segment and stop', (t) async {
    final c = await launch(t);
    final patch = c.read(patchClashConfigProvider.notifier);
    patch.update(
      (s) => s.copyWith.mitm(
        enable: true,
        capture: true,
        hostname: ['example.test'],
      ),
    );
    c
        .read(appSettingProvider.notifier)
        .update((s) => s.copyWith.requestsView(segment: RequestsSegment.http));
    unawaited(
      BaseNavigator.push<void>(
        globalState.navigatorKey.currentContext!,
        const RequestsView(),
      ),
    );
    await frames(t, 1700);
    expect(
      find.textContaining('web8.example.test', findRichText: true),
      findsWidgets,
    );
    await t.tap(
      find
          .textContaining('web8.example.test', findRichText: true)
          .hitTestable()
          .first,
    );
    await frames(t, 750);
    expect(find.byType(MitmExchangeView), findsOneWidget);
    await t.binding.handlePopRoute();
    await frames(t, 750);
    patch.update((s) => s.copyWith.mitm(capture: false));
    await frames(t, 750);
    expect(
      find.textContaining('web8.example.test', findRichText: true),
      findsNothing,
    );
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('R07 DNS details', (t) async {
    await launch(t);
    unawaited(
      BaseNavigator.push<void>(
        globalState.navigatorKey.currentContext!,
        const RequestsView(entry: RequestsEntry.dns),
      ),
    );
    await frames(t, 950);
    await t.tap(
      find.textContaining('dns', findRichText: true).hitTestable().first,
    );
    await frames(t, 700);
    expect(find.byType(DnsQueryDetailView), findsOneWidget);
    await t.binding.handlePopRoute();
    await frames(t, 700);
    await t.pumpWidget(const SizedBox());
  });
  final scenes = <String, Widget Function()>{
    'R09': () => UsageAllView(
      dimension: UsageDimension.app,
      scope: '全部',
      range: UsageRange(UsagePeriod.day, 0, DateTime(2026, 12, 16)),
      from: 20261216,
      to: 20261216,
    ),
    'X02': () =>
        FormPage(title: '示例', onSave: () {}, children: const [Text('表单')]),
    'H04': () => const StatusSettingsSheet(),
    'H05': () => const ProxiesView(picker: true),
    'F04': () => const ScanPage(),
    'F05': () => const ReorderableProfilesSheet(profiles: sampleProfiles),
    'F08': () => const CustomProxiesView(),
    'X01': () => PreviewProfileView(profile: sampleProfiles.first),
    'R10': () =>
        const UpdateGeoUrlFormDialog(title: '示例', url: 'https://example.test'),
    'F02': () => const ProfileDetailSheet(),
    'F03': () => EditProfileView(profile: sampleProfiles.first),
    'T01': () => const ToolsView(),
    'R01': () => const RequestsView(),
    'R03': () => const LogsView(),
    'R05': () => const ResourcesView(),
    'R06': () => const UsageView(),
    'T02': () => const ThemeView(),
    'T04': () => const FontFamilyView(),
    'S01': () => const GeneralView(),
    'S02': () => const NetworkListView(),
    'S03': () => const AdvancedConfigView(),
    'S04': () => const DnsView(),
    'S05': () => const AddedRulesView(),
    'S06': () => const FiltersView(),
    'S07': () => const ScriptsView(),
    'S08': () => SnifferView(3),
    'S10': () => const MitmOptionsView(isAndroid: true),
    'S11': () => NtpView(3),
    'S13': () => const IconSetsView(),
    'S14': () => const ClashProvidersView(),
    'S15': () => const UserAgentsView(),
    'S16': () => const OnDemandView(),
    'S17': () => const TailscaleView(),
    'T05': () => const BackupAndRestore(),
    'T06': () => const AccessView(),
    'T07': () => const AboutView(),
    'T08': () => const DisclaimerView(),
    'T09': () => const DeveloperView(),
    'F01': () => const ProfilesView(),
    'F06': () => const CustomProfileView(profileId: 3),
    'S18': () => const MitmModulesView(),
    'S19': () => const TailnetView(),
  };
  for (final entry in scenes.entries) {
    testWidgets('route ${entry.key}', (t) async {
      await launch(t);
      final page = entry.value();
      unawaited(
        BaseNavigator.push<void>(
          globalState.navigatorKey.currentContext!,
          page,
        ),
      );
      await frames(t, 700);
      expect(find.byWidget(page), findsOneWidget);
      expect(t.takeException(), isNull);
      if (entry.key == 'F06' || entry.key == 'T02') {
        final item = find.byType(
          entry.key == 'F06' ? CustomProxyGroupsSection : ThemePrimaryColorItem,
        );
        for (var i = 0; i < 6 && item.evaluate().isEmpty; i++) {
          await t.dragFrom(const Offset(200, 580), const Offset(0, -300));
          await frames(t, 350);
        }
        expect(item, findsWidgets);
      }
      if (entry.key == 'R01' || entry.key == 'R03') {
        final target = find
            .textContaining(
              entry.key == 'R01' ? '.example.test' : '本地记录',
              findRichText: true,
            )
            .hitTestable()
            .first;
        await t.tap(target);
        await frames(t, 750);
        if (entry.key == 'R01') {
          expect(find.byType(TrackerInfoDetailView), findsOneWidget);
        } else {
          expect(
            find.byWidgetPredicate(
              (w) => w.runtimeType.toString() == '_LogDetailView',
            ),
            findsOneWidget,
          );
        }
        await t.binding.handlePopRoute();
        await frames(t, 650);
      }

      await t.binding.handlePopRoute();
      await frames(t, 700);
      await t.pumpWidget(const SizedBox());
    });
  }
}
