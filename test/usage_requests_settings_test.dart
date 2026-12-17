import 'package:fl_clash/resource_demo.dart';
import 'package:fl_clash/views/config/dns.dart';
import 'package:fl_clash/views/connection/capture_stats.dart';
import 'package:fl_clash/samples.dart';
import 'package:fl_clash/plugins/wifi_ssid.dart' show WifiSsidPermission;
import 'package:prism_ui/prism_ui.dart'
    show ThemeMode, IconButton, AppBarActionButton;
import 'package:fl_clash/bootstrap.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/usage_data.dart';
import 'package:fl_clash/models/usage_period.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/usage.dart';
import 'package:fl_clash/views/usage/usage_detail.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'parents_test.dart' show word, press, back, button;
import 'reference_test.dart' show frames, launch;
import 'plugins/code_forge/support.dart' show initEditorNative;

void main() {
  setUpAll(initEditorNative);
  setUpAll(seedProfiles);
  loadAppLocalizations(const Locale('zh'));
  final l = currentAppLocalizations;
  testWidgets('05 R06 R09 retained ranking, dimensions, detail and back', (
    t,
  ) async {
    final c = await launch(t);
    c
        .read(appSettingProvider.notifier)
        .update((s) => s.copyWith(trafficStatistics: false));
    await press(t, word(l.tools));
    await press(t, word(l.trafficUsage));
    const first = 'test.example.app12';
    expect(word(first), findsWidgets);
    for (final period in [l.usageWeek, l.usageMonth, l.usageDay]) {
      await t.tap(word(period).hitTestable().first);
      await t.pump();
      expect(word(first), findsWidgets);
      await frames(t, 650);
      expect(word(first), findsWidgets);
    }
    await press(t, word(l.usageAllApps));
    await press(t, word(first));
    expect(find.byType(UsageDetailSheet), findsOneWidget);
    expect(word('example.test'), findsWidgets);
    await t.drag(word('example.test').last, const Offset(0, -290));
    await frames(t, 650);
    expect(word('Beta'), findsWidgets);
    await back(t);
    expect(word(first), findsWidgets);
    await t.pumpWidget(const SizedBox());
  });
  test(
    '05 grouped totals, search, cross dimension, empty and previous day',
    () async {
      final demo = referenceContainer();
      addTearDown(demo.dispose);
      final data = demo.read(usageDemoProvider);
      final range = UsageRange(UsagePeriod.day, 0, usageDemoDate);
      final day = range.from;
      expect((await data.hours(day)).length, 12);
      expect((await data.days(day, day))[day]?.total, 78 * 81 * 1024);
      expect((await data.days(day - 1, day - 1)), isEmpty);
      expect(
        (await data.ranking(
          UsageDimension.domain,
          day,
          day,
          terms: ['absent'],
        )),
        isEmpty,
      );
      expect(
        (await data.ranking(
          UsageDimension.host,
          day,
          day,
          within: (dimension: UsageDimension.app, name: 'test.example.app12'),
        )).single.name,
        '12.example.test',
      );
      final empty = referenceContainer(scene: 'empty');
      addTearDown(empty.dispose);
      expect(await empty.read(usageDemoProvider).recorded(), false);
    },
  );

  testWidgets(
    '06 R02 R07 R08 path, traffic, DNS relation, HTTP sections and stop',
    (t) async {
      final c = await launch(t, scene: 'records');
      await press(t, word(l.requests));
      await press(t, word('12.example.test'));
      await press(t, word(l.connectionInfo));
      expect(word(l.connectionPath), findsWidgets);
      await t.drag(word(l.connectionPath).last, const Offset(0, -240));
      await frames(t, 600);
      final a = t.getCenter(word(l.download).last);
      final b = t.getCenter(word(l.upload).last);
      expect(a.dx, lessThan(b.dx));
      expect(a.dy, closeTo(b.dy, 1));
      await t.drag(word(l.download).last, const Offset(0, -290));
      await frames(t, 600);
      expect(word(l.creationTime), findsWidgets);
      await back(t);
      await press(t, word('DNS'));
      await press(t, word('dns12.example.test'));
      expect(word('192.0.2.12'), findsWidgets);
      expect(word('12.example.test'), findsWidgets);
      expect(word(l.dnsQueryFields), findsWidgets);
      await back(t);
      await press(t, word('HTTP'));
      await press(
        t,
        find.textContaining('web7.example.test', findRichText: true).first,
      );
      expect(word(l.basicInfo), findsWidgets);
      await t.drag(word(l.basicInfo).last, const Offset(0, -340));
      await frames(t, 600);
      expect(word(l.owningConnection), findsWidgets);
      for (final response in [false, true]) {
        await press(t, word(response ? l.response : l.request).last);
        final title = word(response ? l.responseHeaders : l.requestHeaders);
        expect(title, findsWidgets);
        final first = word(response ? 'Content-Type' : 'Accept');
        final last = word('X-Example');
        expect(
          t.getTopLeft(first.last).dy,
          lessThan(t.getTopLeft(last.last).dy),
        );
      }
      await back(t);
      c
          .read(patchClashConfigProvider.notifier)
          .update((s) => s.copyWith.mitm(capture: false));
      await frames(t, 1100);
      expect(word('HTTP'), findsNothing);
      expect(c.read(requestsProvider).activeCount, 12);
      await t.pumpWidget(const SizedBox());
    },
  );
  testWidgets('07 T02 T03 T04 dark palette cancel, font selection, restore', (
    t,
  ) async {
    final c = await launch(t);
    await press(t, word(l.tools));
    await press(t, word(l.theme));
    final initial = c.read(themeSettingProvider);
    await press(t, word(l.dark));
    expect(c.read(themeSettingProvider).themeMode, ThemeMode.dark);
    await press(
      t,
      find.byWidgetPredicate(
        (w) => w.runtimeType.toString() == '_AddColorButton',
      ),
    );
    expect(
      find.byWidgetPredicate(
        (w) => w.runtimeType.toString() == '_CustomColorSheet',
      ),
      findsOneWidget,
    );
    await back(t);
    expect(c.read(themeSettingProvider).primaryColors, initial.primaryColors);
    await press(t, word(l.docked));
    expect(c.read(appSettingProvider).floatingNavigationBar, isFalse);
    await press(t, word(l.fade));
    await press(t, word(l.ultra));
    expect(c.read(themeSettingProvider).liquidGlass, LiquidGlassMode.ultra);
    await press(t, word('Aa'));
    await press(t, word('JetBrainsMono'));
    expect(c.read(themeSettingProvider).fontFamily, 'JetBrainsMono');
    await back(t);
    await back(t);
    await press(t, word(l.tools));
    await press(t, word(l.trafficUsage));
    expect(word('test.example.app12'), findsWidgets);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('07 live large text and reduced motion in resources', (t) async {
    await launch(t);
    await press(t, word(l.tools));
    await press(t, word(l.resources));
    await frames(t, 1100);
    t.platformDispatcher.textScaleFactorTestValue = 2;
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await frames(t, 900);
    await press(t, word('MMDB'));
    expect(find.byType(EditableText), findsWidgets);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
    '08 S01 S15 S16 X02 cancel port, UA, simulated permission and SSID',
    (t) async {
      final c = await launch(t);
      await press(t, word(l.tools));
      await press(t, word(l.general));
      final port = c.read(patchClashConfigProvider).mixedPort;
      await press(t, word(l.port));
      await t.enterText(find.byType(EditableText).first, '65536');
      await back(t);
      expect(c.read(patchClashConfigProvider).mixedPort, port);
      await press(t, word(l.userAgent));
      await press(
        t,
        find.byWidgetPredicate(
          (w) =>
              w is IconButton && w.tooltip == l.add ||
              w is AppBarActionButton && w.data.tooltip == l.add,
        ),
      );
      final name = 'Demo/${'long-' * 24}1';
      await t.enterText(find.byType(EditableText).last, name);
      await press(t, word(l.submit));
      await press(t, word(name));
      expect(c.read(patchClashConfigProvider).globalUa, name);
      await back(t);
      await press(t, word(l.onDemand));
      await press(t, word(l.tapToAuthorize).last);
      await press(t, word(l.go));
      expect(c.read(locationPermissionsProvider), WifiSsidPermission.granted);
      await press(
        t,
        find.byWidgetPredicate(
          (w) =>
              w is IconButton && w.tooltip == l.add ||
              w is AppBarActionButton && w.data.tooltip == l.add,
        ),
      );
      await t.enterText(find.byType(EditableText).last, 'Test Network');
      await back(t);
      expect(c.read(excludeSSIDsProvider), isEmpty);
      await t.pumpWidget(const SizedBox());
    },
  );
  test('06 records host statistics and DNS count', () async {
    final c = referenceContainer(scene: 'records');
    addTearDown(c.dispose);
    // Keep the fixture alive through its initial profile stream emission.
    await c.read(profilesStreamProvider.future);
    final hosts = RecentConnections(c.read(requestsProvider));
    expect(hosts.ranked(byTraffic: true).first.host, '12.example.test');
    expect(hosts.count, 12);
    expect(dnsQuality(c.read(dnsQueriesProvider)).count, 12);
    final quality = httpQuality((await sampleHttpPage(limit: 8)).exchanges);
    expect(quality.fraction, 7 / 8);
    expect(quality.meanMs, 42);
  });

  testWidgets(
    '09 S03 S02 S04 busy, network list, DNS overrides and restoration',
    (t) async {
      final c = await launch(t);
      await press(t, word(l.tools));
      await press(t, word(l.advancedConfig));
      expect(word(l.meshNetworks), findsWidgets);
      expect(word(l.customResources), findsWidgets);
      final busy = c.read(loadingProvider(LoadingTag.mitm).notifier);
      busy.start();
      await frames(t, 400);
      expect(c.read(loadingProvider(LoadingTag.mitm)), true);
      busy.value = false;
      await frames(t, 650);
      await press(t, word(l.network));
      final before = c.read(networkSettingProvider).bypassDomain;
      await press(t, word(l.bypassDomain));
      await back(t);
      expect(c.read(networkSettingProvider).bypassDomain, before);
      await back(t);
      await press(t, word('DNS'));
      expect(find.byType(DnsView), findsOneWidget);
      final original = c.read(patchClashConfigProvider).dnsOverrideKeys;
      await press(t, word(l.addOverrideEntry));
      await press(t, word('Default Nameserver'));
      expect(
        c.read(patchClashConfigProvider).dnsOverrideKeys.length,
        original.length + 1,
      );
      await back(t);
      await press(t, word('DNS'));
      await press(t, word('Default Nameserver'));
      await back(t);
      await press(
        t,
        find
            .byWidgetPredicate(
              (w) => w.runtimeType.toString().startsWith('_RemoveButton'),
            )
            .last,
      );
      expect(c.read(patchClashConfigProvider).dnsOverrideKeys, original);
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets('10 S13 S14 R05 shared catalog, failure retry and deletion', (
    t,
  ) async {
    final c = await launch(t);
    await press(t, word(l.tools));
    await press(t, word(l.advancedConfig));
    await press(t, word(l.iconSets));
    await press(t, word('示例图标'));
    expect(word('缺图示例'), findsWidgets);
    await back(t);
    final editor = c.read(catalogEditorProvider.notifier);
    final item = c.read(catalogEditorProvider).iconSets.single;
    final first = expectLater(
      c.read(resourceUpdatesProvider.notifier).syncIcon(item),
      throwsStateError,
    );
    await frames(t, 500);
    await first;
    final again = c.read(resourceUpdatesProvider.notifier).syncIcon(item);
    await frames(t, 550);
    expect((await again)?.lastUpdateTime, isNotNull);
    await back(t);
    await press(t, word(l.ruleProviders));
    final rule = c.read(catalogEditorProvider).ruleProviders.single;
    final next = await editor.putProvider(
      rule.copyWith(label: '新资源'),
      previous: rule,
    );
    await frames(t, 800);
    expect(word('新资源'), findsWidgets);
    expect(c.read(resourceCatalogProvider).ruleProviders.single, next);
    editor.delProvider(next);
    await frames(t, 650);
    expect(word('新资源'), findsNothing);
    expect(c.read(resourceCatalogProvider).ruleProviders, isEmpty);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('10 S06 invalid input, correct, reopen, cancel', (t) async {
    final c = await launch(t);
    await press(t, word(l.tools));
    await press(t, word(l.advancedConfig));
    await press(t, word(l.filters));
    await press(
      t,
      find.byWidgetPredicate(
        (w) =>
            w is IconButton && w.tooltip == l.add ||
            w is AppBarActionButton && w.data.tooltip == l.add,
      ),
    );
    await t.enterText(
      find
          .byType(EditableText)
          .at(find.byType(EditableText).evaluate().length - 2),
      'Demo',
    );
    await t.enterText(find.byType(EditableText).last, '[');
    await press(t, button(l.save));
    expect(
      c.read(appSettingProvider).filters.where((x) => x.label == 'Demo'),
      isEmpty,
    );
    await t.enterText(find.byType(EditableText).last, 'abc');
    await press(t, button(l.save));
    expect(c.read(appSettingProvider).filters.last.label, 'Demo');
    await press(t, find.textContaining('Demo', findRichText: true).last);
    await t.enterText(find.byType(EditableText).last, 'def');
    await back(t);
    expect(
      c
          .read(appSettingProvider)
          .filters
          .singleWhere((x) => x.label == 'Demo')
          .regex,
      'abc',
    );
    await t.pumpWidget(const SizedBox());
  });
}
