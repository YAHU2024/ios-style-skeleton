import 'package:fl_clash/bootstrap.dart';
import 'package:fl_clash/main.dart' show buildAppRoot;
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/dashboard/widgets/proxy_groups.dart'
    show showProxiesSheet;
import 'package:fl_clash/views/proxies/group_tabs.dart';
import 'package:fl_clash/widgets/overflow_tabs.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/prism_ui.dart';
import 'reference_test.dart' show frames, label, launch;

void main() {
  setUpAll(seedProfiles);
  testWidgets('first dashboard switch with overflowing tabs', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(360, 804);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPhysicalSize);
    final c = referenceContainer(scene: 'many');
    addTearDown(c.dispose);
    await t.pumpWidget(buildAppRoot(c, scene: 'many'));
    final strip = find.byType(GroupTabs);
    final arrow = find.descendant(
      of: strip,
      matching: find.byType(PopupAnchor),
    );
    final list = find.descendant(of: strip, matching: find.byType(ListView));
    for (var i = 0; i < 100 && !c.read(initProvider); i++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    expect(c.read(initProvider), isTrue);
    expect(strip, findsNothing);
    await t.tap(label('代理'));
    final widths = <double>[];
    final buttons = <int>[];
    for (var i = 0; i < 60 && widths.length < 4; i++) {
      await t.pump(const Duration(milliseconds: 16));
      if (strip.evaluate().isEmpty) continue;
      widths.add(t.getSize(list).width);
      buttons.add(arrow.evaluate().length);
    }
    expect(buttons, [1, 1, 1, 1]);
    expect(widths.toSet(), hasLength(1));
    await frames(t, 900);
    expect(t.getSize(list).width, widths.first);
    final tabs = t.widget<GroupTabs>(strip);
    await t.tap(arrow);
    await frames(t, 600);
    expect(find.byType(PopupMenu), findsOneWidget);
    await t.tapAt(const Offset(6, 640));
    await frames(t, 600);
    expect(find.byType(PopupMenu), findsNothing);
    expect(tabs.controller.index, 0);
    await t.tap(arrow);
    await frames(t, 600);
    await t.tap(
      find.descendant(
        of: find.byType(PopupMenu),
        matching: find.text(tabs.groups[1].name, findRichText: true),
      ),
    );
    await frames(t, 650);
    expect(tabs.controller.index, 1);
    expect(find.byType(PopupMenu), findsNothing);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets(
    'dashboard group picker shows its own overflow menu immediately',
    (t) async {
      await launch(t, scene: 'many');
      final sheet = showProxiesSheet(globalState.navigatorKey.currentContext!);
      await t.pump();
      final strip = find.byType(GroupTabs);
      expect(
        find.descendant(of: strip, matching: find.byType(PopupAnchor)),
        findsOneWidget,
      );
      await frames(t, 650);
      await t.binding.handlePopRoute();
      await frames(t, 700);
      await sheet;
      expect(strip, findsNothing);
      await t.pumpWidget(const SizedBox());
    },
  );
  testWidgets('local width, exact fit, scroll fade and text scale', (t) async {
    await launch(t);
    final controller = TabController(length: 2, vsync: t);
    addTearDown(controller.dispose);
    var width = 380.0;
    var scale = 1.0;
    final entry = OverlayEntry(
      builder: (context) => Center(
        child: MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: SizedBox(
            width: width,
            child: OverflowTabs(
              controller: controller,
              labels: const ['First', 'Second'],
              menuTooltip: 'All tabs',
            ),
          ),
        ),
      ),
    );
    globalState.navigatorKey.currentState!.overlay!.insert(entry);
    await t.pump();
    final strip = find.byType(OverflowTabs);
    final menu = find.descendant(of: strip, matching: find.byType(PopupAnchor));
    final list = find.descendant(of: strip, matching: find.byType(ListView));
    expect(menu, findsNothing);
    final cards = find.descendant(of: strip, matching: find.byType(Card));
    final first = t.getRect(cards.first);
    final last = t.getRect(cards.last);
    final fit =
        last.right - first.left + 2 * (first.left - t.getTopLeft(strip).dx);
    Future<void> resize(double value) async {
      width = value;
      entry.markNeedsBuild();
      await t.pump();
    }

    await resize(fit);
    expect(menu, findsNothing);
    await resize(fit - 1);
    expect(menu, findsOneWidget);
    final paint = t.widget<CustomPaint>(
      find.ancestor(of: list, matching: find.byType(CustomPaint)).first,
    );
    void paintFade(Canvas canvas) =>
        paint.foregroundPainter!.paint(canvas, t.getSize(list));
    expect(paintFade, paints..rect());
    final position = t.widget<ListView>(list).controller!.position;
    position.jumpTo(position.maxScrollExtent);
    await t.pump();
    expect(paintFade, paintsNothing);
    expect(menu, findsOneWidget);
    await resize(fit);
    expect(menu, findsNothing);
    await frames(t, 100);
    expect(menu, findsNothing);
    scale = 2;
    await resize(fit);
    expect(menu, findsOneWidget);
    entry.remove();
    entry.dispose();
    await t.pumpWidget(const SizedBox());
  });
}
