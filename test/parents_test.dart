import 'package:fl_clash/models/clash_config.dart' show defaultGeoXUrl;
import 'package:fl_clash/views/profiles/add.dart';
import 'package:code_forge/code_forge.dart'
    show CodeForge, CodeForgeControllerEditing;
import 'package:fl_clash/pages/editor.dart';
import 'package:fl_clash/features/connection/mitm_exchange_detail.dart';
import 'package:fl_clash/features/connection/dns_query_detail.dart';
import 'package:fl_clash/features/connection/tracker_info_detail.dart';
import 'package:fl_clash/main.dart' show buildAppRoot;
import 'package:fl_clash/views/proxies/group_tabs.dart';
import 'package:fl_clash/views/theme_color.dart';
import 'package:fl_clash/views/profiles/custom/groups.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/views/proxies/providers.dart';
import 'package:fl_clash/views/dashboard/edit.dart';
import 'package:fl_clash/common/common.dart';

import 'package:fl_clash/features/form/form_page.dart';
import 'package:fl_clash/views/usage/usage_all.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/views/dashboard/widgets/live_status_deck.dart';
import 'plugins/code_forge/support.dart' show initEditorNative, settle;
import 'package:fl_clash/pages/scan.dart';
import 'package:fl_clash/views/dashboard/status_settings.dart';
import 'package:fl_clash/views/profiles/preview.dart';
import 'package:fl_clash/views/profiles/custom/custom_proxies.dart';
import 'package:fl_clash/views/proxies/proxies.dart';
import 'package:fl_clash/bootstrap.dart';
import 'package:fl_clash/samples.dart';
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
import 'package:fl_clash/resource_demo.dart';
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

Finder word(String name) => find.text(name, findRichText: true);
Finder button(String name) => find.byWidgetPredicate(
  (w) => w is AppBarActionButton && w.data.tooltip == name,
);
Future<void> press(WidgetTester t, Finder findIt) async {
  for (int i = 0; i < 9 && findIt.hitTestable().evaluate().isEmpty; i++) {
    await t.dragFrom(const Offset(215, 570), const Offset(0, -240));
    await frames(t, 400);
  }
  expect(findIt.hitTestable(), findsWidgets);
  await t.tap(findIt.hitTestable().last);
  await frames(t, 850);
}

Future<CodeForge> loadedEditor(WidgetTester t) async {
  expect(find.byType(EditorPage), findsOneWidget);
  for (int i = 0; i < 12 && find.byType(CodeForge).evaluate().isEmpty; i++) {
    await settle(t, 2);
    await frames(t, 150);
  }
  return t.widget<CodeForge>(find.byType(CodeForge));
}

Future<void> back(WidgetTester t) async {
  await t.binding.handlePopRoute();
  await frames(t, 850);
}

void main() {
  setUpAll(initEditorNative);
  setUpAll(seedProfiles);
  loadAppLocalizations(const Locale('zh'));
  final l = currentAppLocalizations;
  final paths = <String, (List<String>, Type)>{
    'T01': ([], ToolsView),
    'T02': ([l.theme], ThemeView),
    'T04': ([l.theme, 'Aa'], FontFamilyView),
    'T05': ([l.backupAndRestore], BackupAndRestore),
    'T06': ([l.accessControl], AccessView),
    'T07': ([l.about], AboutView),
    'T08': ([l.disclaimer], DisclaimerView),
    'T09': ([l.developerMode], DeveloperView),
    'H03': ([l.developerMode, l.liveStatusTest], LiveStatusDeck),
    'R09': ([l.trafficUsage, l.usageAllApps], UsageAllView),
    'R10': (
      [l.resources, GeoResource.values.first.name],
      UpdateGeoUrlFormDialog,
    ),
    'R01': ([l.requests], RequestsView),
    'R03': ([l.logs], LogsView),
    'R05': ([l.resources], ResourcesView),
    'R06': ([l.trafficUsage], UsageView),
    'S01': ([l.general], GeneralView),
    'S15': ([l.general, l.userAgent], UserAgentsView),
    'S16': ([l.general, l.onDemand], OnDemandView),
    'S03': ([l.advancedConfig], AdvancedConfigView),
    'S02': ([l.advancedConfig, l.network], NetworkListView),
    'S04': ([l.advancedConfig, 'DNS'], DnsView),
    'S05': ([l.advancedConfig, l.addedRules], AddedRulesView),
    'S06': ([l.advancedConfig, l.filters], FiltersView),
    'S07': ([l.advancedConfig, l.script], ScriptsView),
    'S10': ([l.advancedConfig, l.options], MitmOptionsView),
    'S13': ([l.advancedConfig, l.iconSets], IconSetsView),
    'S14': ([l.advancedConfig, l.ruleProviders], ClashProvidersView),
    'S17': ([l.advancedConfig, l.tailscale], TailscaleView),
    'S18': ([l.advancedConfig, l.mitmModules], MitmModulesView),
    'S19': ([l.advancedConfig, l.tailscale, l.status], TailnetView),
    'F08': ([l.advancedConfig, l.proxies], CustomProxiesView),
  };
  for (final entry in paths.entries) {
    testWidgets('parent ${entry.key}', (t) async {
      final c = await launch(
        t,
        scene: switch (entry.key) {
          'T09' || 'H03' => 'developer',
          'S19' => 'devices',
          _ => 'home',
        },
      );
      await press(t, word(l.tools));
      for (final name in entry.value.$1) {
        await press(t, word(name));
      }
      expect(find.byType(entry.value.$2), findsOneWidget);
      if (entry.key == 'T02') {
        final part = find.byType(ThemePrimaryColorItem);
        for (int i = 0; i < 7 && part.evaluate().isEmpty; i++) {
          await t.dragFrom(const Offset(190, 530), const Offset(0, -240));
          await frames(t, 400);
        }
        expect(part, findsWidgets);
      }
      if (entry.key == 'S18') {
        await press(t, word('示例模块'));
        expect(find.byType(MitmModuleView), findsOneWidget);
        await back(t);
      }
      if (entry.key == 'S19') {
        await press(t, word('示例平板'));
        expect(
          find.byWidgetPredicate(
            (w) => w.runtimeType.toString() == '_PeerSheet',
          ),
          findsOneWidget,
        );
        await back(t);
      }
      if (entry.key == 'R10') {
        final field = find.byType(EditableText).last;
        await t.enterText(field, 'bad');
        await frames(t, 450);
        expect(word(l.urlTip('').trim()), findsWidgets);
        await t.enterText(field, 'https://example.test/local');
        await frames(t, 350);
        await t.testTextInput.receiveAction(TextInputAction.done);
        await frames(t, 850);
        expect(
          c.read(resourceSettingsProvider).urls[GeoResource.values.first],
          'https://example.test/local',
        );
        expect(c.read(patchClashConfigProvider).geoXUrl, defaultGeoXUrl);
      } else if (entry.value.$1.isNotEmpty) {
        await back(t);
        expect(find.byType(entry.value.$2), findsNothing);
      }
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('H01 H02 H04 hold, cancel and drop', (t) async {
    final c = await launch(t);
    await press(t, button(l.edit));
    await press(t, find.byType(StatusSettingsBadge));
    expect(find.byType(StatusSettingsSheet), findsOneWidget);
    await back(t);
    final before = c.read(appSettingProvider).dashboardWidgets;
    final cards = find.byType(DashboardEditSway);
    for (final cancel in [true, false]) {
      final a = t.getCenter(cards.at(1));
      final b = t.getCenter(cards.at(2));
      expect((a - b).distance, greaterThan(60));
      final g = await t.startGesture(a);
      await frames(t, 670);
      await g.moveTo(b);
      await frames(t, 480);
      if (cancel) {
        await g.cancel();
      } else {
        await g.up();
      }
      await frames(t, 700);
      expect(
        c.read(appSettingProvider).dashboardWidgets,
        cancel ? equals(before) : isNot(equals(before)),
      );
    }
    await press(t, button(l.done));
    expect(find.byType(DashboardEditBadge), findsNothing);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('F01 F05 reorder discard save', (t) async {
    final c = await launch(t);
    await press(t, word(l.profiles));
    expect(find.byType(ProfilesView), findsOneWidget);
    for (final save in [false, true]) {
      await press(t, button(l.profilesSort));
      final sheet = find.byType(ReorderableProfilesSheet);
      expect(sheet, findsOneWidget);
      final row = find.descendant(of: sheet, matching: word('示例订阅'));
      final g = await t.startGesture(t.getCenter(row.first));
      await frames(t, 650);
      for (int i = 0; i < 10; i++) {
        await g.moveBy(const Offset(0, 10));
        await frames(t, 60);
      }
      await g.up();
      await frames(t, 650);
      if (save) {
        await press(t, button(l.save));
      } else {
        await back(t);
      }
      expect(c.read(profilesProvider).first.id, save ? 2 : 1);
      expect(c.read(currentProfileProvider)?.id, 1);
    }
    await t.pumpWidget(const SizedBox());
  });
  for (final custom in [false, true]) {
    testWidgets(
      custom ? 'F06 F07 S08 S11 S12 custom' : 'F03 dirty discard save',
      (t) async {
        final c = await launch(t);
        await press(t, word(l.profiles));
        Future<void> edit() async {
          await t.longPress(
            word(custom ? '自定义配置' : '示例订阅').hitTestable().first,
          );
          await frames(t, 850);
          await press(t, word(l.edit));
        }

        await edit();
        if (custom) {
          expect(find.byType(CustomProfileView), findsOneWidget);
          await press(t, word(l.more));
          await press(t, word('NTP'));
          expect(find.byType(NtpView), findsOneWidget);
          await back(t);
          await press(t, word(l.sniffer));
          expect(find.byType(SnifferView), findsOneWidget);
          await back(t);
          await back(t);
          for (
            int i = 0;
            i < 6 && find.byType(CustomProxyGroupsSection).evaluate().isEmpty;
            i++
          ) {
            await t.dragFrom(const Offset(190, 530), const Offset(0, -240));
            await frames(t, 400);
          }
          expect(find.byType(CustomProxyGroupsSection), findsWidgets);
        } else {
          for (final save in [false, true]) {
            expect(find.byType(EditProfileView), findsOneWidget);
            final name = find.byWidgetPredicate(
              (w) => w is EditableText && w.controller.text == '示例订阅',
            );
            if (!save) {
              await t.enterText(name.first, '');
              await frames(t, 350);
              await press(t, button(l.save));
              expect(word(l.profileNameNullValidationDesc), findsWidgets);
            }
            await t.enterText(find.byType(EditableText).first, '已改名');
            await frames(t, 450);
            if (save) {
              await press(t, button(l.save));
            } else {
              await back(t);
              expect(find.byType(EditProfileView), findsNothing);
            }
            expect(
              c.read(currentProfileProvider)?.label,
              save ? '已改名' : '示例订阅',
            );
            if (!save) await edit();
          }
        }
        await t.pumpWidget(const SizedBox());
      },
    );
  }

  testWidgets('F02 P03 X01 home profile and preview', (t) async {
    await launch(t, scene: 'many');
    await press(t, word('示例订阅'));
    expect(find.byType(ProfileDetailSheet), findsOneWidget);
    expect(find.byType(ExternalProvidersSliver), findsOneWidget);
    await press(t, button(l.runtimeConfig));
    expect(find.byType(PreviewProfileView), findsOneWidget);
    await back(t);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets(
    'overflow menu returns to the painted button in a floating sheet',
    (t) async {
      await launch(t, scene: 'many');
      await press(t, word('示例订阅'));
      await press(t, button(l.runtimeConfig));
      await loadedEditor(t);
      await frames(t, 700);

      final more = find.descendant(
        of: find.byType(EditorPage),
        matching: find.byType(PopupAnchor),
      );
      final buttonRect = Rect.fromPoints(
        t.getTopLeft(more),
        t.getBottomRight(more),
      );
      expect(buttonRect.width, lessThan(t.getSize(more).width));

      await t.tap(more);
      await frames(t, 700);
      final route =
          ModalRoute.of(t.element(find.byType(PopupMenu)))
              as AnchoredPopupRoute;
      await t.tapAt(const Offset(30, 600));
      await t.pump();
      await t.pump(
        route.reverseTransitionDuration - const Duration(milliseconds: 1),
      );
      final anchor = route.anchorOf()!;
      final navigator =
          route.navigator!.context.findRenderObject() as RenderBox;
      expect(
        navigator.localToGlobal(anchor.topLeft),
        offsetMoreOrLessEquals(buttonRect.topLeft),
      );
      expect(
        navigator.localToGlobal(anchor.bottomRight),
        offsetMoreOrLessEquals(buttonRect.bottomRight),
      );
      await frames(t, 100);
      expect(find.byType(PopupMenu), findsNothing);
      expect(t.getCenter(more), offsetMoreOrLessEquals(buttonRect.center));
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets('H05 group picker', (t) async {
    await launch(t);
    await press(t, word(l.proxyGroup));
    expect(t.widget<ProxiesView>(find.byType(ProxiesView).last).picker, isTrue);
    await back(t);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('F04 X02 scan and nested link', (t) async {
    await launch(t);
    await press(t, word(l.profiles));
    await press(t, find.byType(AddProfileMenu));
    await press(t, word(l.qrcode));
    expect(find.byType(ScanPage), findsOneWidget);
    await back(t);
    await press(t, find.byType(AddProfileMenu));
    await press(t, word(l.link));
    expect(find.byType(FormPage), findsOneWidget);
    await back(t);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('F03 X01 file dirty exit and save', (t) async {
    final c = await launch(t);
    await press(t, word(l.profiles));
    for (final save in [false, true]) {
      await t.longPress(word('示例订阅').hitTestable().first);
      await frames(t, 800);
      await press(t, word(l.edit));
      await press(
        t,
        find.descendant(
          of: find.byType(EditProfileView),
          matching: word(l.profile),
        ),
      );
      expect(find.byType(EditorPage), findsOneWidget);
      await settle(t);
      final editor = await loadedEditor(t);
      editor.controller.insertAtCurrentCursor('# local edit\n');
      await frames(t, 480);
      await press(t, button(l.save));
      await settle(t);
      await frames(t, 800);
      await back(t);
      expect(word(l.fileIsUpdate), findsWidgets);
      await press(t, word(save ? l.confirm : l.no));
      expect(
        c.read(documentsProvider).profiles[1]?.contains('local edit') ?? false,
        save,
      );
    }
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('S01 X02 X05 nested Hosts form', (t) async {
    final c = await launch(t);
    await press(t, word(l.tools));
    await press(t, word(l.general));
    await press(t, word('Hosts'));
    final original = c.read(patchClashConfigProvider).hosts;
    for (final save in [false, true]) {
      await press(t, button(l.add));
      await press(t, word(l.add));
      await press(t, button(l.confirm));
      expect(find.byType(FormPage), findsOneWidget);
      await t.enterText(find.byType(EditableText).first, 'demo.example.test');
      await t.enterText(find.byType(EditableText).last, '192.0.2.3');
      if (!save) {
        await back(t);
        expect(c.read(patchClashConfigProvider).hosts, original);
      } else {
        await press(t, button(l.confirm));
        await press(t, button(l.save));
        expect(
          c.read(patchClashConfigProvider).hosts['demo.example.test'],
          '192.0.2.3',
        );
      }
    }
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('P03 local resource editor', (t) async {
    final c = await launch(t, scene: 'many');
    await press(t, word('示例订阅'));
    final row = find.byType(ProviderItem);
    for (int i = 0; i < 4 && row.hitTestable().evaluate().isEmpty; i++) {
      await t.dragFrom(const Offset(190, 660), const Offset(0, -180));
      await frames(t, 500);
    }
    await t.longPress(row.hitTestable().first);
    await frames(t, 800);
    await press(t, word(l.edit));
    await settle(t);
    final editor = await loadedEditor(t);
    editor.controller.insertAtCurrentCursor('# local resource\n');
    await settle(t);
    await frames(t, 500);
    await press(t, button(l.save));
    await settle(t);
    await frames(t, 1200);
    expect(
      c.read(documentsProvider).external[providerPath],
      contains('local resource'),
    );
    await press(t, row);
    await settle(t);
    expect((await loadedEditor(t)).controller.text, contains('local resource'));
    await back(t);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('R01 R02 R07 R08 segments from dock', (t) async {
    final c = await launch(t, scene: 'records');
    await press(t, word(l.requests));
    await press(
      t,
      find.textContaining('.example.test', findRichText: true).first,
    );
    expect(find.byType(TrackerInfoDetailView), findsOneWidget);
    await back(t);
    await press(t, word('DNS'));
    await press(t, find.textContaining('dns', findRichText: true).first);
    expect(find.byType(DnsQueryDetailView), findsOneWidget);
    await back(t);
    await press(t, word('HTTP'));
    await press(
      t,
      find.textContaining('web8.example.test', findRichText: true),
    );
    expect(find.byType(MitmExchangeView), findsOneWidget);
    await back(t);
    expect(find.byType(RequestsView), findsWidgets);
    await press(t, word(l.connections));
    expect(c.read(requestsProvider).activeCount, 12);
    await press(
      t,
      find.descendant(
        of: find.byType(RequestsView),
        matching: find.byWidgetPredicate(
          (w) => w.runtimeType.toString() == '_OverflowMenuButton',
        ),
      ),
    );
    expect(
      t.widget<PopupMenu>(find.byType(PopupMenu)).items.map((i) => i.label),
      contains(l.closeActiveConnections),
    );
    await press(t, word(l.closeActiveConnections));
    await press(t, word(l.close));
    expect(c.read(requestsProvider).activeCount, 0);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('R03 R04 X04 log detail and retained scroll', (t) async {
    await launch(t, scene: 'many');
    await press(t, word(l.tools));
    await press(t, word(l.logs));
    final row = find.textContaining('本地记录', findRichText: true).hitTestable();
    final position = Scrollable.of(t.element(row.first)).position;
    final start = position.pixels;
    await t.dragFrom(
      const Offset(195, 440),
      Offset(0, start > 150 ? 240 : -240),
    );
    await frames(t, 950);
    final after = position.pixels;
    expect(after, isNot(start));
    await t.tap(row.first);
    await frames(t, 850);
    expect(
      find.byWidgetPredicate(
        (w) => w.runtimeType.toString() == '_LogDetailView',
      ),
      findsOneWidget,
    );
    await back(t);
    expect(position.pixels, closeTo(after, 1));
    await t.pumpWidget(const SizedBox());
  });
  for (final scene in ['empty', 'single', 'many', 'loading']) {
    testWidgets('states $scene', (t) async {
      await t.runAsync(() => resetSampleProfiles(scene));
      final c = await launch(t, scene: scene);
      final count = switch (scene) {
        'empty' => 0,
        'single' => 1,
        'many' => 48,
        _ => 12,
      };
      expect(c.read(requestsProvider).length, count);
      expect(c.read(dnsQueriesProvider).list.length, count);
      expect(c.read(logsProvider).list.length, scene == 'loading' ? 20 : count);
      expect(c.read(profilesProvider).length, switch (scene) {
        'empty' => 0,
        'single' => 1,
        'many' => 32,
        _ => 3,
      });
      if (scene == 'empty') {
        expect(word(l.proxies), findsNothing);
      }
      if (scene == 'single') {
        expect(c.read(groupsProvider).single.all.single.name, 'Beta');
      }
      if (scene == 'many') {
        await press(t, word(l.proxies));
        final tabs = t.widget<GroupTabs>(find.byType(GroupTabs));
        await press(t, word('更多示例分组 1'));
        expect(tabs.controller.index, 1);
      }
      await press(t, word(l.profiles));
      if (scene == 'empty') {
        expect(word(l.addProfile), findsWidgets);
      }
      if (scene == 'many') {
        expect(find.textContaining('用于验证窄屏', findRichText: true), findsWidgets);
      }
      await t.pumpWidget(const SizedBox());
    });
  }
  testWidgets('loading transition and reset', (t) async {
    final c = referenceContainer(scene: 'loading');
    addTearDown(c.dispose);
    await t.pumpWidget(buildAppRoot(c, scene: 'loading'));
    await frames(t, 4450);
    expect(c.read(initProvider), isFalse);
    expect(c.read(groupsProvider), isEmpty);
    await frames(t, 550);
    expect(c.read(initProvider), isTrue);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('P01 selection delay timeout cancellation', (t) async {
    final c = await launch(t);
    await press(t, word(l.proxies));
    await press(t, word('Alpha'));
    await frames(t, 1100);
    expect(c.read(currentProfileProvider)?.selectedMap['示例组'], 'Alpha');
    final action = c.read(proxiesActionProvider.notifier);
    final cancelled = action.delayTest(sampleGroup.all);
    await frames(t, 100);
    expect(c.read(pendingDelayTestsProvider), isNotEmpty);
    action.cancelDelayTests();
    await frames(t, 500);
    await cancelled;
    expect(c.read(delayDataSourceProvider), isEmpty);
    final done = action.delayTest(sampleGroup.all);
    await frames(t, 550);
    await done;
    expect(c.read(delayDataSourceProvider).values.single, {
      'Zulu': -1,
      'Alpha': 62,
      'Beta': 28,
    });
    expect(c.read(pendingDelayTestsProvider), isEmpty);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('R05 partial failure then retry', (t) async {
    final c = await launch(t, scene: 'error');
    await press(t, word(l.tools));
    await press(t, word(l.resources));
    for (final retry in [false, true]) {
      final result = c.read(resourceUpdatesProvider.notifier).updateAll();
      await frames(t, 120);
      expect(c.read(resourceUpdatesProvider), hasLength(6));
      expect(c.read(updatingKeysProvider), isEmpty);
      await frames(t, 950);
      final errors = await result;
      expect(errors.map((e) => e.label), retry ? isEmpty : equals(['示例资源']));
      expect(c.read(resourceUpdatesProvider), isEmpty);
    }
    await t.pumpWidget(const SizedBox());
  });
}
