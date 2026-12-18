import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:fl_clash/bootstrap.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/profiles/custom/custom.dart';
import 'package:fl_clash/views/profiles/custom/groups.dart';
import 'package:fl_clash/views/theme_color.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/prism_ui.dart';

import 'helpers/drag_back.dart';
import 'helpers/sheet_action.dart';
import 'helpers/test_app.dart';
import 'parents_test.dart' show back, button, press, word;
import 'plugins/code_forge/support.dart' show initEditorNative;
import 'reference_test.dart' show frames, launch;

Future<void> checkDrag(WidgetTester t, Finder target) async {
  final box = t.renderObject<RenderBox>(target);
  final rest = ElasticPress.paintBoundsOf(box);
  final gesture = await t.startGesture(t.getCenter(target));
  await frames(t, 200);
  expect(ElasticPress.paintBoundsOf(box).width, greaterThan(rest.width));
  await gesture.moveBy(const Offset(-24, 0));
  await frames(t, 160);
  expect(ElasticPress.paintBoundsOf(box).center.dx, lessThan(rest.center.dx));
  await gesture.cancel();
  await frames(t, 1000);
  expect(ElasticPress.paintBoundsOf(box), rest);
}

void main() {
  setUpAll(initEditorNative);
  setUpAll(seedProfiles);
  loadAppLocalizations(const Locale('zh'));
  final l = currentAppLocalizations;

  testWidgets('switching tabs during rebound restores home snapshots', (
    t,
  ) async {
    await launch(t);
    final edit = button(l.edit).hitTestable().first;
    final element = t.element(edit);
    final route = ModalRoute.of(element)!;
    final cover = sheetCoverOfRoute(route);
    final snapshot = t
        .widget<SnapshotWidget>(
          find.ancestor(of: edit, matching: find.byType(SnapshotWidget)).last,
        )
        .controller;
    final gesture = await t.startGesture(t.getCenter(edit));
    await frames(t, 180);
    await gesture.moveBy(const Offset(-52, 0));
    await frames(t, 100);
    await gesture.up();
    await frames(t, 80);
    expect(cover.hasActivePress, isTrue);
    await press(t, word(l.tools));
    expect(element.mounted, isTrue);
    expect(TickerMode.valuesOf(element).enabled, isFalse);
    final theme = word(l.theme).hitTestable().first;
    expect(ModalRoute.of(t.element(theme)), same(route));
    await t.tap(theme);
    await frames(t, 140);
    expect(route.secondaryAnimation!.status, AnimationStatus.forward);
    expect(snapshot.allowSnapshotting, isTrue);
    expect(cover.hasActivePress, isFalse);
    await frames(t, 1000);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('zoom keeps the pressed content live under both snapshots', (
    t,
  ) async {
    const key = ValueKey('zoom target');
    await t.pumpWidget(
      TestApp(
        includeNavigatorKey: false,
        child: Center(
          child: OpenContainer<void>(
            transition: OpenContainerTransition.zoom,
            closedBuilder: (_, open) =>
                GestureDetector(onTap: open, child: const Text('open')),
            openBuilder: (_, close) => const ColoredBox(
              color: Colors.white,
              child: Center(
                child: ElasticPress(
                  child: ColoredBox(
                    key: key,
                    color: Colors.black,
                    child: SizedBox.square(dimension: 44),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await frames(t, 1200);
    await checkDragBack(t, find.byKey(key));
    await checkDragBack(t, find.byKey(key), blank: const Offset(130, 150));
    await checkDragBack(t, find.byKey(key), complete: true);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a muted press protects the page again when resumed', (t) async {
    const key = ValueKey('press');
    final ticking = ValueNotifier(true);
    addTearDown(ticking.dispose);
    await t.pumpWidget(
      TestApp(
        includeNavigatorKey: false,
        child: ValueListenableBuilder(
          valueListenable: ticking,
          builder: (_, enabled, child) =>
              TickerMode(enabled: enabled, child: child!),
          child: const Center(child: _TestButton(key: key)),
        ),
      ),
    );
    final target = find.byKey(key);
    final cover = sheetCoverOf(t.element(target));
    final gesture = await t.startGesture(t.getCenter(target));
    await frames(t, 160);
    expect(cover.hasActivePress, isTrue);
    ticking.value = false;
    await t.pump();
    expect(cover.hasActivePress, isFalse);
    ticking.value = true;
    await t.pump();
    expect(cover.hasActivePress, isTrue);
    await gesture.up();
    await frames(t, 1000);
    expect(cover.hasActivePress, isFalse);
  });

  testWidgets(
    'nested sheet holds both routes until the last press is removed',
    (t) async {
      const first = ValueKey('first');
      const last = ValueKey('last');
      final shown = ValueNotifier(true);
      addTearDown(shown.dispose);
      await launch(t);
      unawaited(
        showNestedSheet<void>(
          t.element(button(l.edit).hitTestable().first),
          builder: (_) => ValueListenableBuilder(
            valueListenable: shown,
            builder: (_, visible, _) => Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const _TestButton(key: first),
                if (visible) const _TestButton(key: last),
              ],
            ),
          ),
        ),
      );
      await frames(t, 1200);
      final context = t.element(find.byKey(first));
      final inner = sheetCoverOfRoute(ModalRoute.of(context)!);
      final outer = sheetCoverOf(context);
      expect(inner, isNot(same(outer)));
      void expectBoth(bool held) {
        expect(inner.hasActivePress, held);
        expect(outer.hasActivePress, held);
      }

      expectBoth(false);
      final a = await t.startGesture(t.getCenter(find.byKey(first)));
      expectBoth(true);
      final b = await t.startGesture(t.getCenter(find.byKey(last)));
      await frames(t, 180);
      await a.cancel();
      await frames(t, 1000);
      expectBoth(true);
      await b.up();
      await frames(t, 60);
      expectBoth(true);
      shown.value = false;
      await t.pump();
      expectBoth(false);
      await t.pumpWidget(const SizedBox());
    },
  );

  Future<Finder> openColors(WidgetTester t) async {
    await press(t, word(l.tools));
    await press(t, word(l.theme));
    final add = find.descendant(
      of: find.byType(ThemePrimaryColorItem),
      matching: find.byWidgetPredicate(
        (w) => w is Tooltip && w.message == l.add,
      ),
    );
    final surface = find.descendant(
      of: add,
      matching: find.byType(PressSurface),
    );
    for (var i = 0; i < 6 && surface.hitTestable().evaluate().isEmpty; i++) {
      await t.dragFrom(const Offset(200, 580), const Offset(0, -230));
      await frames(t, 400);
    }
    expect(surface.hitTestable(), findsOneWidget);
    await Scrollable.ensureVisible(t.element(surface), alignment: 0.5);
    await frames(t, 1100);
    return surface;
  }

  for (final mode in LiquidGlassMode.values) {
    for (final segment in [...RequestsSegment.values, null]) {
      final colors = segment == null;
      testWidgets('right drag from ${segment?.name ?? "colors"} in $mode', (
        t,
      ) async {
        final c = await launch(t, scene: 'many');
        c
            .read(themeSettingProvider.notifier)
            .update((s) => s.copyWith(liquidGlass: mode));
        await frames(t, 800);
        final Finder target;
        if (colors) {
          target = await openColors(t);
        } else {
          await press(t, word(l.tools));
          await press(t, word(l.requests));
          // Enabling capture before opening Requests puts it on the dock.
          if (segment == RequestsSegment.http) {
            c
                .read(patchClashConfigProvider.notifier)
                .update(
                  (s) => s.copyWith.mitm(
                    enable: true,
                    capture: true,
                    hostname: ['example.test'],
                  ),
                );
            await frames(t, 800);
          }
          if (segment != RequestsSegment.connections) {
            await press(t, word(segment.name.toUpperCase()));
          }
          final tabs = find.byType(SegmentedControl<RequestsSegment>);
          expect(
            t.widget<SegmentedControl<RequestsSegment>>(tabs).value,
            segment,
          );
          target = button(l.addCondition);
        }
        expect(ModalRoute.of(t.element(target)), isA<CardPageRoute>());
        expect(
          LiquidGlassScope.of(t.element(target)),
          mode != LiquidGlassMode.none,
        );
        await checkDragBack(t, target);
        expect(word(colors ? l.customColor : l.addCondition), findsNothing);
        await checkDragBack(t, target, blank: const Offset(196, 37));
        await checkDragBack(t, target, complete: true);
        expect(target, findsNothing);
        expect(word(colors ? l.customColor : l.addCondition), findsNothing);
        await t.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('color add mouse hover lifts, clicks and releases', (t) async {
    await launch(t);
    final target = await openColors(t);
    final box = t.renderObject<RenderBox>(target);
    final rest = ElasticPress.paintBoundsOf(box);
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    final point = t.getCenter(target);
    await mouse.moveTo(point);
    await frames(t, 600);
    expect(ElasticPress.paintBoundsOf(box).width, greaterThan(rest.width));
    await mouse.down(point);
    await mouse.up();
    await frames(t, 1000);
    expect(word(l.customColor), findsWidgets);
    await back(t);
    await mouse.moveTo(point + const Offset(1, 0));
    await frames(t, 700);
    expect(ElasticPress.paintBoundsOf(box).width, greaterThan(rest.width));
    await mouse.moveTo(Offset.zero);
    await frames(t, 1000);
    expect(ElasticPress.paintBoundsOf(box), rest);
    await mouse.removePointer();
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('request filters spring back on cancel and open once on tap', (
    t,
  ) async {
    await launch(t, scene: 'records');
    await press(t, word(l.requests));
    for (final segment in [null, 'DNS', 'HTTP']) {
      if (segment != null) await press(t, word(segment));
      final add = button(l.addCondition).hitTestable().first;
      await checkDrag(t, add);
      expect(word(l.addCondition), findsNothing);
      await press(t, add);
      expect(word(l.addCondition), findsWidgets);
      await back(t);
      expect(word(l.addCondition), findsNothing);
    }
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
    'custom color add keeps its hit area and cancels without saving',
    (t) async {
      final c = await launch(t);
      final initial = c.read(themeSettingProvider);
      final surface = await openColors(t);
      expect(t.getSize(surface), const Size.square(44));
      await checkDrag(t, surface);
      await press(t, surface);
      expect(word(l.customColor), findsWidgets);
      await back(t);
      expect(c.read(themeSettingProvider).primaryColors, initial.primaryColors);
      expect(c.read(themeSettingProvider).primaryColor, initial.primaryColor);
      await t.pumpWidget(const SizedBox());
    },
  );

  for (final mode in LiquidGlassMode.values) {
    testWidgets('group form opens while the page stays live ($mode)', (
      t,
    ) async {
      final c = await launch(t);
      c
          .read(themeSettingProvider.notifier)
          .update((s) => s.copyWith(liquidGlass: mode));
      await frames(t, 800);
      unawaited(
        BaseNavigator.push<void>(
          globalState.navigatorKey.currentContext!,
          const CustomProfileView(profileId: 3),
        ),
      );
      await frames(t, 800);
      final add = find.descendant(
        of: find.byType(CustomProxyGroupsSection),
        matching: button(l.add),
      );
      for (var i = 0; i < 6 && add.hitTestable().evaluate().isEmpty; i++) {
        await t.dragFrom(const Offset(200, 580), const Offset(0, -230));
        await frames(t, 400);
      }
      final context = t.element(add);
      final cover = sheetCoverOf(context);
      final importAction = find.descendant(
        of: find.byType(CustomProfileView),
        matching: find.widgetWithText(FilledButton, l.import),
      );
      expect(LiquidGlassScope.of(context), mode != LiquidGlassMode.none);
      final snapshot = t
          .widget<SnapshotWidget>(
            find.ancestor(of: add, matching: find.byType(SnapshotWidget)).first,
          )
          .controller;
      await checkDrag(t, add);
      expect(cover.hasActivePress, isFalse);
      await t.tap(add);
      await frames(t, 120);
      expect(cover.isMoving, isTrue);
      expect(cover.hasActivePress, isTrue);
      expectSheetActionFrame(t, importAction, cover);
      expect(snapshot.allowSnapshotting, isFalse);
      await frames(t, 1200);
      expect(find.byType(EditProxyGroupView), findsOneWidget);
      expect(cover.hasActivePress, isFalse);
      await t.binding.handlePopRoute();
      await frames(t, 120);
      expect(cover.isMoving, isTrue);
      // The add button has settled, but the import action is fading back in.
      expect(cover.hasActivePress, isFalse);
      expectSheetActionFrame(t, importAction, cover);
      expect(snapshot.allowSnapshotting, isFalse);
      await frames(t, 850);
      expect(find.byType(EditProxyGroupView), findsNothing);
      expect(snapshot.allowSnapshotting, isFalse);
      await t.pumpWidget(const SizedBox());
    });
  }
}

class _TestButton extends StatelessWidget {
  const _TestButton({super.key});

  @override
  Widget build(BuildContext context) => const ElasticPress(
    child: ColoredBox(
      color: Colors.black,
      child: SizedBox.square(dimension: 44),
    ),
  );
}
