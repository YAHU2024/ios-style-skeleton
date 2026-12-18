import 'dart:async';
import 'dart:ui' as ui;

import 'package:fl_clash/bootstrap.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/scaffold/scaffold.dart' as page;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/prism_ui.dart';

import 'parents_test.dart' show button;
import 'plugins/code_forge/support.dart' show initEditorNative;
import 'reference_test.dart' show frames, launch;

// A flat tint can mask missing samples in a screenshot. Inspect the texture
// behind the button while it is still partially transparent.
Future<void> expectBlueBackdrop(
  WidgetTester t,
  Finder target, {
  bool fading = false,
}) async {
  expect(target, findsOneWidget);
  // A search action also inherits the sheet fade.
  final fades = t.widgetList<LiquidGlassFade>(
    find.ancestor(of: target, matching: find.byType(LiquidGlassFade)),
  );
  expect(fades, isNotEmpty);
  final opacity = fades.fold<double>(1, (a, f) => a * f.opacity.value);
  expect(
    opacity,
    fading ? inExclusiveRange(0, 1) : equals(1),
    reason: '$target',
  );

  final rect = t.getRect(target);
  final capture = LiquidGlassDebug.lastCapture!;
  final panes = capture.panes.where((p) => p.level == 0 && p.pane == rect);
  expect(panes, hasLength(1), reason: 'page backdrop for $target at $rect');
  final pane = panes.single;
  final point = pane.place.center;
  final pixels = (await t.runAsync(
    () => pane.atlas.toByteData(format: ui.ImageByteFormat.rawRgba),
  ))!;
  final i = (point.dy.floor() * pane.atlas.width + point.dx.floor()) * 4;
  final color = pixels.buffer.asUint8List(pixels.offsetInBytes + i, 4);
  expect(color[3], greaterThan(220), reason: 'background at $rect: $color');
  expect(
    color[2] - color[0],
    greaterThan(50),
    reason: 'background at $rect: $color',
  );
}

const blue = Color(0xff0878c8);
const body = ColoredBox(color: blue, child: SizedBox.expand());

void main() {
  setUpAll(initEditorNative);
  setUpAll(seedProfiles);
  loadAppLocalizations(const Locale('zh'));
  for (final search in [false, true]) {
    testWidgets('glass backdrop during ${search ? "search" : "sorting"}', (
      t,
    ) async {
      final c = await launch(t);
      c
          .read(themeSettingProvider.notifier)
          .update((s) => s.copyWith(liquidGlass: LiquidGlassMode.standard));
      await frames(t, 800);
      const action = ValueKey('sample action');
      unawaited(
        BaseNavigator.push<void>(
          globalState.navigatorKey.currentContext!,
          page.Scaffold(
            title: '示例',
            backgroundColor: blue,
            body: body,
            canSort: !search,
            searchInBar: search,
            searchState: search
                ? page.AppBarSearchState(onSearch: (_) {})
                : null,
            actions: [
              if (search)
                const FilledButton(
                  key: action,
                  onPressed: null,
                  child: SizedBox(width: 32),
                ),
            ],
          ),
        ),
      );
      await frames(t, 900);
      final l = UiLocalizations.of(t.element(find.byWidget(body)));
      final target = search ? find.byKey(action) : button(l.back);
      await expectBlueBackdrop(t, target);
      await t.tap(button(search ? l.search : l.sort).hitTestable().first);
      await frames(t, search ? 50 : 100);
      await expectBlueBackdrop(t, target, fading: true);
      await frames(t, 950);
      await t.binding.handlePopRoute();
      await frames(t, search ? 220 : 100);
      await expectBlueBackdrop(t, target, fading: true);
      await frames(t, 950);
      await expectBlueBackdrop(t, target);
      await t.pumpWidget(const SizedBox());
    });
  }
  for (final theme in [ThemeMode.light, ThemeMode.dark]) {
    for (final mode in [LiquidGlassMode.standard, LiquidGlassMode.ultra]) {
      testWidgets(
        'glass action samples the page while fading ($mode, $theme)',
        (t) async {
          final c = await launch(t);
          c
              .read(themeSettingProvider.notifier)
              .update((s) => s.copyWith(liquidGlass: mode, themeMode: theme));
          await frames(t, 800);
          const key = ValueKey('glass action');
          unawaited(
            BaseNavigator.push<void>(
              globalState.navigatorKey.currentContext!,
              const page.Scaffold(
                title: '示例',
                backgroundColor: blue,
                actions: [
                  FilledButton(
                    key: key,
                    onPressed: null,
                    child: SizedBox(width: 32),
                  ),
                ],
                body: body,
              ),
            ),
          );
          await frames(t, 900);
          final target = find.byKey(key);
          final context = t.element(target);
          final cover = sheetCoverOf(context);
          await expectBlueBackdrop(t, target);
          void open() => unawaited(
            showSheet<void>(
              context: context,
              builder: (_) => const SizedBox(height: 260),
            ),
          );
          open();
          await frames(t, 100);
          expect(cover.value, inExclusiveRange(0, 1));
          await expectBlueBackdrop(t, target, fading: true);
          await frames(t, 1000);
          expect(cover.value, 1);
          final rect = t.getRect(target);
          expect(
            LiquidGlassDebug.lastCapture!.panes.where(
              (p) => p.level == 0 && p.pane == rect,
            ),
            isEmpty,
          );
          Navigator.of(context).pop();
          await frames(t, 20);
          expect(cover.value, inExclusiveRange(0, 1));
          await expectBlueBackdrop(t, target, fading: true);
          await frames(t, 100);
          await expectBlueBackdrop(t, target, fading: true);
          await frames(t, 900);
          await expectBlueBackdrop(t, target);
          open();
          await frames(t, 100);
          final turning = cover.value;
          Navigator.of(context).pop();
          await frames(t, 60);
          expect(cover.value, inExclusiveRange(0, turning));
          await expectBlueBackdrop(t, target, fading: true);
          await frames(t, 900);
          await expectBlueBackdrop(t, target);
          await t.pumpWidget(const SizedBox());
        },
      );
    }
  }
}
