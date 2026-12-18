import 'dart:async';
import 'dart:ui' as ui;

import 'package:fl_clash/bootstrap.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/scaffold/scaffold.dart' as page;
import 'package:fl_clash/views/dashboard/dashboard.dart';
import 'package:fl_clash/views/dashboard/widgets/live_status.dart';
import 'package:fl_clash/views/dashboard/widgets/profile_detail.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/prism_ui.dart';

import 'helpers/sheet_action.dart';
import 'parents_test.dart' show button, word;
import 'plugins/code_forge/support.dart' show initEditorNative;
import 'reference_test.dart' show frames, launch;

void main() {
  setUpAll(initEditorNative);
  setUpAll(seedProfiles);
  loadAppLocalizations(const Locale('zh'));
  final l = currentAppLocalizations;

  for (final mode in LiquidGlassMode.values) {
    testWidgets('dashboard actions follow the profile sheet ($mode)', (
      t,
    ) async {
      final c = await launch(t, scene: 'many');
      c
          .read(themeSettingProvider.notifier)
          .update((s) => s.copyWith(liquidGlass: mode));
      await frames(t, 800);
      final edit = find.descendant(
        of: find.byType(DashboardView),
        matching: button(l.edit),
      );
      final cover = sheetCoverOf(t.element(edit));
      void checkFrame() {
        expectSheetActionFrame(t, edit, cover);
        expectSheetActionFrame(t, find.byType(LiveStatusButton), cover);
      }

      final profile = word('示例订阅').hitTestable();
      for (var i = 0; i < 9 && profile.evaluate().isEmpty; i++) {
        await t.dragFrom(const Offset(215, 570), const Offset(0, -240));
        await frames(t, 400);
      }
      await t.tap(profile.first);
      await frames(t, 100);
      checkFrame();
      await frames(t, 1000);
      expect(find.byType(ProfileDetailSheet), findsOneWidget);
      expect(cover.value, 1);
      await t.binding.handlePopRoute();
      await frames(t, 100);
      checkFrame();
      await frames(t, 900);
      expect(cover.value, 0);
      await t.pumpWidget(const SizedBox());
    });
  }

  for (final theme in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('solid bar paints through a sheet reversal ($theme)', (
      t,
    ) async {
      final c = await launch(t);
      c
          .read(themeSettingProvider.notifier)
          .update(
            (s) =>
                s.copyWith(liquidGlass: LiquidGlassMode.none, themeMode: theme),
          );
      await frames(t, 800);
      const key = ValueKey('red action');
      const body = ValueKey('sheet test page');
      final visible = ValueNotifier(true);
      addTearDown(visible.dispose);
      unawaited(
        BaseNavigator.push<void>(
          globalState.navigatorKey.currentContext!,
          ValueListenableBuilder(
            valueListenable: visible,
            builder: (_, shown, _) => page.Scaffold(
              title: '示例',
              actions: [
                if (shown)
                  const ColoredBox(
                    key: key,
                    color: Color(0xffff0000),
                    child: SizedBox.square(dimension: 32),
                  ),
              ],
              body: const SizedBox.expand(key: body),
            ),
          ),
        ),
      );
      await frames(t, 900);
      final target = find.byKey(body);
      final context = t.element(target);
      final snapshot = find
          .ancestor(of: target, matching: find.byType(SnapshotWidget))
          .first;
      final controller = t.widget<SnapshotWidget>(snapshot).controller;
      final boundary = t.renderObject<RenderRepaintBoundary>(
        find
            .ancestor(of: snapshot, matching: find.byType(RepaintBoundary))
            .first,
      );
      final point = boundary.globalToLocal(t.getCenter(find.byKey(key)));
      // Sample outside the snapshot, where a frozen child would keep its tint.
      Future<int> red() async => (await t.runAsync(() async {
        final image = await boundary.toImage();
        try {
          final pixels = (await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          final i = (point.dy.floor() * image.width + point.dx.floor()) * 4;
          return pixels.getUint8(i) - pixels.getUint8(i + 1);
        } finally {
          image.dispose();
        }
      }))!;
      void open() => unawaited(
        showSheet<void>(
          context: context,
          builder: (_) => const SizedBox(height: 260),
        ),
      );
      final initial = await red();
      expect(initial, greaterThan(200));
      open();
      await frames(t, 60);
      final first = await red();
      expect(first, inExclusiveRange(0, initial));
      await frames(t, 60);
      final second = await red();
      expect(second, inExclusiveRange(0, first));
      Navigator.of(context).pop();
      await t.pump();
      expect(await red(), closeTo(second, 5));
      await frames(t, 100);
      expect(await red(), inExclusiveRange(second, initial));
      await frames(t, 900);
      expect(await red(), initial);

      visible.value = false;
      await frames(t, 600);
      open();
      await frames(t, 100);
      expect(sheetCoverOf(context).isMoving, isTrue);
      expect(controller.allowSnapshotting, isTrue);
      await t.pumpWidget(const SizedBox());
    });
  }
}
