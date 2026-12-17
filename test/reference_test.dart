import 'dart:async';
import 'dart:io';
import 'package:fl_clash/models/profile.dart';
import 'package:fl_clash/samples.dart';
import 'package:fl_clash/main.dart' show MemoryIO, Offline;
import 'package:fl_clash/core/sample_backend.dart';
import 'package:fl_clash/core/controller.dart';
import 'package:fl_clash/bootstrap.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/main.dart' show buildAppRoot;
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/views/proxies/proxies.dart';
import 'package:fl_clash/views/config/general.dart';
import 'package:fl_clash/state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/prism_ui.dart';

Future<void> frames(WidgetTester t, int ms) async {
  await t.pump();
  for (var i = 0; i < ms; i += 20) {
    await t.pump(Duration(milliseconds: (ms - i).clamp(1, 20)));
  }
}

Future<ProviderContainer> launch(
  WidgetTester t, {
  bool fixed = false,
  String scene = 'home',
}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = const Size(390, 844);
  addTearDown(t.view.resetDevicePixelRatio);
  addTearDown(t.view.resetPhysicalSize);
  final c = referenceContainer(
    floating: !fixed,
    scene: scene,
    empty: scene == 'empty',
  );
  addTearDown(c.dispose);
  await t.pumpWidget(buildAppRoot(c, scene: scene));
  expect(c.read(initProvider), isFalse);
  await frames(t, scene == 'loading' ? 4600 : 800);
  expect(c.read(initProvider), isTrue);
  expect(c.read(groupsProvider).length, sampleGroups(scene).length);
  if (scene == 'home') expect(c.read(groupsProvider).single.all.length, 3);
  expect(c.read(currentPageLabelProvider), PageLabel.dashboard);
  return c;
}

Finder get more => find
    .descendant(
      of: find.byType(ProxiesView),
      matching: find.byType(PopupAnchor),
    )
    .first;
Finder label(String s) => find.text(s, findRichText: true).last;
Future<void> proxies(WidgetTester t, ProviderContainer c) async {
  await t.tap(label('代理'));
  await frames(t, 900);
  expect(c.read(currentPageLabelProvider), PageLabel.proxies);
  expect(label('Zulu'), findsOneWidget);
}

List<String> order(ProviderContainer c) =>
    c.read(groupsProvider).single.all.map((e) => e.name).toList();
void main() {
  setUpAll(seedProfiles);
  test('memory files, network guards and local backend', () async {
    final io = MemoryIO();
    const path = 'reference-fixture.txt';
    io.createFile(path).writeAsStringSync('local');
    expect(io.createFile(path).readAsStringSync(), 'local');
    expect(File(path).existsSync(), isFalse);
    expect(() => Offline().createHttpClient(null), throwsUnsupportedError);
    await expectLater(
      io.socketConnect('example.test', 443),
      throwsA(isA<SocketException>()),
    );
    await expectLater(
      io.socketStartConnect('example.test', 443),
      throwsA(isA<SocketException>()),
    );
    expect(coreController, isA<SampleBackend>());
  });
  testWidgets('profile failure retry and cancel, local start stop', (t) async {
    final c = await launch(t);
    final profile = sampleProfiles.first.copyWith(
      url: 'https://error.invalid/',
    );
    final a = c.read(profilesActionProvider.notifier);
    final pending = expectLater(a.updateProfile(profile), throwsStateError);
    expect(c.read(updatingKeysProvider), contains(profile.updatingKey));
    await frames(t, 550);
    await pending;
    expect(c.read(updatingKeysProvider), isEmpty);
    final retry = a.updateProfile(profile);
    await frames(t, 550);
    await retry;
    expect(
      c.read(currentProfileProvider)?.lastUpdateDate?.toUtc(),
      DateTime.utc(2026, 12, 16, 8),
    );
    final cancelled = a.updateProfile(profile);
    c.read(updatingKeysProvider.notifier).stopKeys([profile.updatingKey]);
    await frames(t, 550);
    await cancelled;
    expect(c.read(updatingKeysProvider), isEmpty);
    final setup = c.read(setupActionProvider.notifier);
    await setup.setRunning(true);
    expect(c.read(isStartProvider), isTrue);
    await setup.setRunning(false);
    expect(c.read(isStartProvider), isFalse);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('HOME-01 DOCK-01 drag outside and switch', (t) async {
    final c = await launch(t);
    final bar = find.byType(NavigationDock);
    expect(bar, findsOneWidget);
    final rect = t.getRect(bar);
    final g = await t.startGesture(
      Offset(rect.left + rect.width / 8, rect.center.dy),
    );
    await frames(t, 180);
    await g.moveTo(rect.center);
    await frames(t, 140);
    await g.moveTo(Offset(rect.right + 30, rect.center.dy));
    await g.up();
    await frames(t, 900);
    expect(c.read(currentPageLabelProvider), isNot(PageLabel.dashboard));
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('DOCK-02 fixed rapid return and route back', (t) async {
    final c = await launch(t, fixed: true);
    expect(find.byType(NavigationBar), findsOneWidget);
    await t.tap(label('工具'));
    await frames(t, 60);
    await t.tap(label('代理'));
    await frames(t, 900);
    expect(c.read(currentPageLabelProvider), PageLabel.proxies);
    unawaited(
      BaseNavigator.push<void>(
        globalState.navigatorKey.currentContext!,
        const GeneralView(),
      ),
    );
    await frames(t, 600);
    expect(find.byType(GeneralView), findsOneWidget);
    await t.binding.handlePopRoute();
    await frames(t, 750);
    expect(find.byType(GeneralView), findsNothing);
    expect(c.read(currentPageLabelProvider), PageLabel.proxies);
    await t.pumpWidget(const SizedBox());
  });
  for (final id in [1, 2, 3, 4, 5]) {
    testWidgets('MENU-0$id', (t) async {
      final c = await launch(t);
      await proxies(t, c);
      final start = t.binding.clock.now();
      int now() => t.binding.clock.now().difference(start).inMilliseconds;
      final changes = <int>[];
      final lists = <int>[];
      c.listen(
        proxiesStyleSettingProvider.select((s) => s.sortType),
        (_, _) => changes.add(now()),
      );
      c.listen(groupsProvider, (_, _) => lists.add(now()));
      final source = t.getCenter(more);
      final slide = id == 2 || id == 3;
      final g = await t.startGesture(source);
      if (!slide) await g.up();
      await frames(t, 600);
      if (slide) {
        await g.moveTo(t.getCenter(label('排序')));
        await frames(t, 950);
      } else {
        await t.tap(label('排序'));
        await frames(t, id == 4 ? 100 : 550);
      }
      if (id == 4) {
        await t.binding.handlePopRoute();
        await frames(t, 500);
        expect(find.byType(PopupMenu), findsOneWidget);
        await t.binding.handlePopRoute();
      } else if (slide) {
        await g.moveTo(
          id == 3 ? const Offset(4, 780) : t.getCenter(label('名称')),
        );
        await frames(t, 40);
        await g.up();
      } else {
        await t.tap(label('名称'));
      }
      final release = now();
      await frames(t, 100);
      expect(changes, isEmpty);
      if (id == 5) await t.tapAt(source);
      for (var i = 0; i < 65 && changes.isEmpty; i++) {
        await frames(t, 10);
      }
      if (id == 3 || id == 4) {
        expect(changes, isEmpty);
        expect(order(c), ['Zulu', 'Alpha', 'Beta']);
        if (find.byType(PopupMenu).evaluate().isNotEmpty) {
          await t.binding.handlePopRoute();
          await frames(t, 600);
        }
      } else {
        expect(changes, hasLength(1));
        expect(
          c.read(proxiesStyleSettingProvider).sortType,
          ProxiesSortType.name,
        );
        expect(order(c), ['Zulu', 'Alpha', 'Beta']);
        if (id == 5) await t.tapAt(source);
        await frames(t, 550);
        expect(order(c), ['Zulu', 'Alpha', 'Beta']);
        await frames(t, 150);
        expect(order(c), ['Alpha', 'Beta', 'Zulu']);
        expect(c.read(currentProfileProvider)?.selectedMap['示例组'], 'Beta');
        expect(lists.last - changes.single, greaterThanOrEqualTo(600));
        if (id == 1 || id == 5) {
          if (id == 1) {
            await t.tapAt(source);
            await frames(t, 600);
          }
          expect(find.byType(PopupMenu), findsOneWidget);
          final menu = t.widget<PopupMenu>(find.byType(PopupMenu));
          expect(
            menu.items
                .firstWhere((e) => e.label == '排序')
                .subItems
                .firstWhere((e) => e.label == '名称')
                .checked,
            isTrue,
          );
          await t.binding.handlePopRoute();
          await frames(t, 700);
        }
      }
      debugPrint(
        'MENU-0$id release=$release commit=$changes groups=$lists stable=${now()}',
      );
      await t.pumpWidget(const SizedBox());
    });
  }
  testWidgets('last change resets 600 ms timer', (t) async {
    final c = await launch(t);
    final n = c.read(proxiesStyleSettingProvider.notifier);
    n.update((s) => s.copyWith(sortType: ProxiesSortType.delay));
    await frames(t, 400);
    n.update((s) => s.copyWith(sortType: ProxiesSortType.name));
    await frames(t, 590);
    expect(order(c).first, 'Zulu');
    await frames(t, 30);
    expect(order(c).first, 'Alpha');
    await t.pumpWidget(const SizedBox());
  });
}
