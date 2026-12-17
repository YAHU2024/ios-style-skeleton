import 'package:fl_clash/bootstrap.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/resource_demo.dart';
import 'package:fl_clash/views/resources.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prism_ui/prism_ui.dart';
import 'parents_test.dart' show word, press, back, button;
import 'reference_test.dart' show frames, launch;
import 'plugins/code_forge/support.dart' show initEditorNative;

Future<ProviderContainer> open(WidgetTester t, {String scene = 'home'}) async {
  final c = await launch(t, scene: scene);
  await press(t, word('工具'));
  await press(t, word('资源'));
  expect(find.byType(ResourcesView), findsOneWidget);
  await frames(t, 1100);
  return c;
}

void main() {
  setUpAll(initEditorNative);
  testWidgets('R05-01 large text and reduced motion', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await open(t);
    await frames(t, 600);
    final context = t.element(word('MMDB'));
    expect(MediaQuery.disableAnimationsOf(context), isTrue);
    expect(MediaQuery.textScalerOf(context).scale(10), closeTo(14, 0.01));
    await press(t, word('MMDB'));
    expect(find.byType(UpdateGeoUrlFormDialog), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
  setUpAll(seedProfiles);
  testWidgets('R05-02 empty catalog omits optional sections', (t) async {
    await open(t, scene: 'empty');
    expect(word('MMDB'), findsOneWidget);
    for (final name in ['图标集', '规则集', '脚本', '示例模块']) {
      expect(word(name), findsNothing);
    }
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('R05-02 remote module is last and can sync', (t) async {
    final c = await open(t, scene: 'many');
    await t.dragFrom(const Offset(230, 690), const Offset(0, -490));
    await frames(t, 700);
    expect(
      t.getTopLeft(word('示例模块')).dy,
      greaterThan(t.getTopLeft(word('本地示例')).dy),
    );
    final result = c.read(resourceUpdatesProvider.notifier).updateAll();
    expect(c.read(resourceUpdatesProvider), hasLength(7));
    await frames(t, 500);
    expect(await result, hasLength(1));
    expect(c.read(resourceUpdatesProvider), isEmpty);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('R05-05 and R05-06 busy rows, repeated invocations and retry', (
    t,
  ) async {
    final c = await open(t);
    final a = c.read(resourceUpdatesProvider.notifier);
    final key = GeoResource.MMDB.updatingKey;
    final before = a.files[key];
    final single = a.sync(key);
    expect(await a.sync(key), isFalse);
    expect(await a.updateAll(), isEmpty);
    await frames(t, 100);
    expect(c.read(resourceUpdatesProvider), {key});
    expect(c.read(updatingKeysProvider), isEmpty);
    expect(
      t.widget<AppBarActionButton>(button('更新').last).data.isLoading,
      isTrue,
    );
    await frames(t, 390);
    expect(await single, isTrue);
    expect(a.files[key], isNot(same(before)));
    expect(c.read(resourceUpdatesProvider), isEmpty);
    final first = a.updateAll();
    expect(await a.updateAll(), isEmpty);
    await frames(t, 340);
    expect(c.read(resourceUpdatesProvider), hasLength(4));
    await frames(t, 140);
    expect((await first).single.label, '示例资源');
    final rule = c
        .read(resourceCatalogProvider)
        .ruleProviders
        .single
        .updatingKey;
    expect(a.completedAt(rule), isNull);
    final retry = a.sync(rule);
    await frames(t, 600);
    expect(await retry, isTrue);
    expect(a.completedAt(rule), isNotNull);
    expect(c.read(resourceUpdatesProvider), isEmpty);
    expect(
      t.widget<AppBarActionButton>(button('更新').last).data.isLoading,
      isFalse,
    );
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('R05-03 R10-02 R10-03 edit, cancel, reopen and reset', (t) async {
    final c = await open(t);
    final settings = c.read(resourceSettingsProvider.notifier);
    settings.setEnabled(false);
    await frames(t, 400);
    expect(word('自动更新间隔'), findsNothing);
    settings.setEnabled(true);
    await frames(t, 400);
    await press(t, word('自动更新间隔'));
    final input = find.byType(EditableText).last;
    await t.enterText(input, '0');
    await frames(t, 300);
    await press(t, word('提交'));
    expect(find.byType(InputDialog), findsOneWidget);
    await t.enterText(input, '36');
    await press(t, word('提交'));
    expect(c.read(resourceSettingsProvider).hours, 36);
    await press(t, word('MMDB'));
    expect(t.widget<EditableText>(input).keyboardType, TextInputType.url);
    await t.enterText(input, '');
    await frames(t, 350);
    expect(word('不能为空'), findsWidgets);
    await t.enterText(input, 'bad');
    await frames(t, 350);
    expect(word('必须为URL'), findsWidgets);
    const url = 'https://example.test/geo';
    await t.enterText(input, url);
    await back(t);
    expect(c.read(resourceSettingsProvider).urls, defaultGeoXUrl);
    await press(t, word('MMDB'));
    await t.enterText(input, url);
    await press(t, word('提交'));
    await back(t);
    await press(t, word('资源'));
    await press(t, word('MMDB'));
    expect(t.widget<EditableText>(input).controller.text, url);
    await press(t, word('重置'));
    expect(c.read(resourceSettingsProvider).urls, defaultGeoXUrl);
    expect(c.read(patchClashConfigProvider).geoUpdateInterval, 24);
    c.invalidate(resourceSettingsProvider);
    expect(c.read(resourceSettingsProvider).hours, 24);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('R10-01 narrow dark long URL and keyboard', (t) async {
    final c = await open(t);
    c
        .read(themeSettingProvider.notifier)
        .update((s) => s.copyWith(themeMode: ThemeMode.dark));
    t.view.physicalSize = const Size(320, 740);
    await frames(t, 800);
    await press(t, word('MMDB'));
    t.view.viewInsets = const FakeViewPadding(bottom: 270);
    addTearDown(t.view.resetViewInsets);
    final text = 'https://example.test/${'path/' * 55}';
    await t.enterText(find.byType(EditableText).last, text);
    await frames(t, 700);
    expect(t.getBottomLeft(word('提交')).dy, lessThanOrEqualTo(470));
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
