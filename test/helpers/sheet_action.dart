import 'package:flutter/rendering.dart'
    show OpacityLayer, RenderAnimatedOpacity;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/prism_ui.dart';

/// Resolve the live button and its painted opacity again on every sampled frame.
void expectSheetActionFrame(WidgetTester t, Finder target, SheetCover cover) {
  expect(target, findsOneWidget);
  expect(cover.value, inExclusiveRange(0, 1));
  expect(t.getSize(target).isEmpty, isFalse);
  final fade = find.ancestor(
    of: target,
    matching: find.byWidgetPredicate(
      (w) => switch (w) {
        FadeTransition(opacity: ReverseAnimation(:final parent)) ||
        LiquidGlassFade(
          opacity: ReverseAnimation(:final parent),
        ) => parent == cover,
        _ => false,
      },
    ),
  );
  expect(fade, findsOneWidget);
  final render = t.renderObject(fade);
  expect(render.attached, isTrue);
  final expected = (1 - cover.value) * 255;
  final layer = render is RenderAnimatedOpacity
      ? render.debugLayer
      : t.layerListOf(fade).whereType<OpacityLayer>().first;
  expect(layer, isA<OpacityLayer>());
  expect((layer as OpacityLayer).alpha, closeTo(expected, 1));

  final snapshots = t.widgetList<SnapshotWidget>(
    find.ancestor(of: target, matching: find.byType(SnapshotWidget)),
  );
  expect(snapshots, isNotEmpty);
  for (final snapshot in snapshots) {
    expect(snapshot.controller.allowSnapshotting, isFalse);
  }
}
