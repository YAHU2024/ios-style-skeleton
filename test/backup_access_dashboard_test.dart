import 'package:fl_clash/bootstrap.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/samples.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'parents_test.dart' show word, press, back, button;
import 'package:fl_clash/views/dashboard/status_settings.dart';
import 'package:fl_clash/providers/ip_quality.dart';
import 'package:fl_clash/views/dashboard/edit.dart';
import 'package:fl_clash/views/hotkey.dart';
import 'package:fl_clash/database/database.dart';
import 'reference_test.dart' show frames, launch;

void main() {
  setUpAll(seedProfiles);
  loadAppLocalizations(const Locale('zh'));
  final l = currentAppLocalizations;
  testWidgets('T05 cancel and restore only committed data', (t) async {
    final c = await launch(t);
    final a = c.read(backupActionProvider.notifier);
    final docs = c.read(documentsProvider);
    docs.profiles[1] = 'one';
    final saved = a.run();
    await frames(t, 500);
    expect(await saved, true);
    docs.profiles[1] = 'two';
    final cancelled = a.run(restore: RestoreOption.all);
    a.cancel();
    await frames(t, 500);
    expect(await cancelled, false);
    expect(docs.profiles[1], 'two');
    await t.runAsync(
      () => c.read(profilesProvider.notifier).replaceSnapshot([
        sampleProfiles.first.copyWith(id: 99),
      ]),
    );
    final restored = a.run(restore: RestoreOption.onlyProfiles);
    await frames(t, 500);
    await t.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 120));
    });
    await frames(t, 100);
    expect(await restored, true);
    final rows = await t.runAsync(() => database.profilesDao.query().get());
    expect(rows!.map((r) => r.id), sampleProfiles.map((r) => r.id));
    expect(docs.profiles[1], 'one');
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('T06 access selects sample packages without device inventory', (
    t,
  ) async {
    final c = await launch(t);
    await press(t, word(l.tools));
    await press(t, word(l.accessControl));
    await frames(t, 800);
    expect(c.read(packagesProvider).length, 20);
    await press(t, word('示例应用 1'));
    expect(
      c.read(accessControlStateProvider).currentList,
      contains('test.example.app1'),
    );
    await t.pumpWidget(const SizedBox());
  });

  test(
    'T10 collision leaves original intact until accepted and allows unbind',
    () {
      const a = HotKeyAction(action: HotAction.view, key: 4);
      const b = HotKeyAction(action: HotAction.exit, key: 4);
      const original = [a];
      expect(hotKeyConflictOf(original, b), a);
      final changed = withHotKeyBinding(original, b);
      expect(original, [a]);
      expect(changed, [b]);
      expect(withHotKeyBinding(changed, b.copyWith(key: null)), isEmpty);
    },
  );
  testWidgets('T07 T09 logo threshold and offline check', (t) async {
    final c = await launch(t);
    await press(t, word(l.tools));
    await press(t, word(l.about));
    final logo = find.byWidgetPredicate(
      (w) => w.runtimeType.toString() == '_DeveloperModeDetector',
    );
    for (var n = 1; n <= 5; n++) {
      await t.tap(logo);
      await frames(t, 100);
      expect(c.read(appSettingProvider).developerMode, n == 5);
    }
    final check = c.read(updateActionProvider.notifier).checkUpdate(user: true);
    expect(c.read(appUpdateStateProvider), isA<UpdateChecking>());
    await frames(t, 500);
    expect(await check, UpdateCheckOutcome.settled);
    expect(c.read(appUpdateStateProvider), isA<UpdateIdle>());
    expect(await openReleasePage('demo'), false);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('About opens source notices and GPL offline then returns', (
    t,
  ) async {
    await launch(t);
    await press(t, word(l.tools));
    await press(t, word(l.about));
    expect(word('UI Skeleton'), findsOneWidget);
    await press(t, word(l.sourcesAndNotices));
    await press(t, word('FlClash · Prism UI'));
    expect(word('# UI Skeleton'), findsOneWidget);
    await back(t);
    await back(t);
    await press(t, word('GNU GPL v3'));
    expect(
      find.textContaining('GNU GENERAL PUBLIC LICENSE', findRichText: true),
      findsWidgets,
    );
    await back(t);
    expect(word(l.sourcesAndNotices), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  test('H02 remove and readd retain one hidden desktop card', () {
    const hidden = DashboardWidget.networkTakeover;
    const a = DashboardWidget.networkSpeed;
    const b = DashboardWidget.profiles;
    const platform = SupportPlatform.Android;
    final removed = dashboardWidgetsKeeping(
      [a, hidden, b, hidden],
      [b, b],
      platform,
    );
    expect(removed, [hidden, b]);
    expect(dashboardWidgetsKeeping(removed, [b, a, hidden], platform), [
      hidden,
      b,
      a,
    ]);
  });

  testWidgets('H04 setting survives dismissal and reopening', (t) async {
    final c = await launch(t);
    final saved = c.read(appSettingProvider).statusCardExitAddress;
    await press(t, button(l.edit));
    for (final expected in [!saved, saved]) {
      await press(t, find.byType(StatusSettingsBadge));
      await press(t, word(l.statusExitAddress));
      await back(t);
      expect(c.read(appSettingProvider).statusCardExitAddress, expected);
    }
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('X03 simulated failure opens from developer options', (t) async {
    final c = await launch(t, scene: 'developer');
    await press(t, word(l.tools));
    await press(t, word(l.developerMode));
    await press(t, word('IP 质量测试'));
    final lookup = ipQualityProvider('192.0.2.99');
    expect(c.read(lookup).error, isNotNull);
    await press(t, button(l.ipQualityRetry));
    await frames(t, 600);
    expect(c.read(lookup).value?.organization, '示例网络');
    await back(t);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('G03 X05 clear restores many and discards in-flight backup', (
    t,
  ) async {
    await t.runAsync(() => resetSampleProfiles('many'));
    final c = await launch(t, scene: 'many');
    c.read(documentsProvider).profiles[1] = 'changed';
    final pending = c.read(backupActionProvider.notifier).run();
    await t.runAsync(() => c.read(storeActionProvider.notifier).handleClear());
    await frames(t, 650);
    expect(await pending, false);
    expect(c.read(profilesProvider), hasLength(32));
    expect(c.read(groupsProvider), hasLength(10));
    expect(c.read(proxiesStyleSettingProvider).type, ProxiesType.tab);
    expect(c.read(documentsProvider).profiles, isEmpty);
    await t.pumpWidget(const SizedBox());
    await t.runAsync(() => resetSampleProfiles('home'));
  });
}
