import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/prism_ui.dart';

/// Exercise the parent route, including the time it spends returning to rest.
Future<void> checkDragBack(
  WidgetTester t,
  Finder target, {
  Offset? blank,
  bool complete = false,
}) async {
  final context = t.element(target);
  final route = ModalRoute.of(context)!;
  final navigator = route.navigator!;
  final box = t.renderObject<RenderBox>(target);
  final origin = box.localToGlobal(Offset.zero);
  final rest = ElasticPress.paintBoundsOf(box);
  final snapshots = <SnapshotController>[];
  context.visitAncestorElements((element) {
    if (element.widget case final SnapshotWidget w) snapshots.add(w.controller);
    return true;
  });
  expect(snapshots, isNotEmpty);
  final gesture = await t.startGesture(blank ?? t.getCenter(target));
  await t.pump();
  await t.pump(const Duration(milliseconds: 160));
  if (blank == null) {
    expect(
      ElasticPress.liftOf(box),
      greaterThan(0.2),
      reason: 'pressed at ${t.getCenter(target)}',
    );
  }
  await gesture.moveBy(const Offset(40, 0));
  await t.pump();
  await gesture.moveBy(const Offset(15, 0));
  await t.pump();
  await t.pump(const Duration(milliseconds: 120));
  expect(navigator.userGestureInProgress, isTrue);
  expect(box.localToGlobal(Offset.zero).dx, greaterThan(origin.dx + 2));
  bool frozen() => snapshots.any((s) => s.allowSnapshotting);
  expect(
    frozen(),
    blank != null,
    reason: 'Check the displayed page, including its outer snapshots',
  );
  if (blank == null) {
    final pulled = ElasticPress.paintBoundsOf(box);
    expect(pulled.center.dx, greaterThan(rest.center.dx));
    await gesture.moveBy(const Offset(-41, 0));
    await t.pump(const Duration(milliseconds: 130));
    expect(
      ElasticPress.paintBoundsOf(box).center.dx,
      lessThan(pulled.center.dx),
    );
    expect(frozen(), isFalse);
    await gesture.moveBy(const Offset(35, 0));
    await t.pump(const Duration(milliseconds: 100));
  }
  if (complete) await gesture.moveBy(const Offset(260, 0));
  await t.pump(const Duration(milliseconds: 120));
  await gesture.up();
  await t.pump();
  await t.pump(const Duration(milliseconds: 50));
  if (blank == null) {
    expect(frozen(), isFalse);
    expect(ElasticPress.paintBoundsOf(box).width, greaterThan(rest.width));
  }
  for (var i = 0; i < 35; i++) {
    await t.pump(const Duration(milliseconds: 40));
  }
  expect(navigator.userGestureInProgress, isFalse);
  if (complete) {
    expect(route.isActive, isFalse);
  } else {
    expect(route.isCurrent, isTrue);
    expect(frozen(), isFalse);
    expect((box.localToGlobal(Offset.zero) - origin).distance, lessThan(0.1));
    expect(ElasticPress.paintBoundsOf(box), rest);
  }
}
