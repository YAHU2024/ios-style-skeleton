import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/prism_ui.dart';

import 'helpers/test_app.dart';

void main() {
  for (final quality in [null, ...LiquidGlassQuality.values]) {
    testWidgets(
      'tint survives reversal and returns before handoff ($quality)',
      (t) async {
        final key = GlobalKey();
        await t.pumpWidget(
          RepaintBoundary(
            key: key,
            child: TestApp(
              includeNavigatorKey: false,
              theme: ThemeData(
                colorScheme: ColorScheme.fromSeed(
                  seedColor: const Color(0xFF008960),
                ),
              ),
              liquidGlass: quality,
              child: ColoredBox(
                color: Colors.white,
                child: Center(
                  child: TonalButtonTheme(
                    glass: quality != null,
                    child: PopupAnchor(
                      targetBuilder: (open) => FilledButton(
                        onPressed: open,
                        child: const SizedBox(width: 50),
                      ),
                      popupBuilder: (_) => const PopupMenu(
                        items: [PopupMenuItem(label: 'File')],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        // Compare the green cast of the painted pane as it moves across the
        // neutral backdrop. No fixed coordinates or golden image are needed.
        Future<int> tint() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          return (await t.runAsync(() async {
            final image = await boundary.toImage();
            try {
              final data = (await image.toByteData(
                format: ui.ImageByteFormat.rawRgba,
              ))!;
              var peak = 0;
              for (var i = 0; i < data.lengthInBytes; i += 4) {
                final green = data.getUint8(i + 1) - data.getUint8(i);
                if (green > peak) peak = green;
              }
              return peak;
            } finally {
              image.dispose();
            }
          }))!;
        }

        await t.pumpAndSettle();
        final button = await tint();
        expect(button, greaterThan(20));
        await t.tap(find.byType(FilledButton));
        await t.pump();
        await t.pump(const Duration(milliseconds: 55));
        final opening = await tint();
        expect(opening, inExclusiveRange(0, button));
        Navigator.of(t.element(find.byType(PopupMenu))).pop();
        await t.pump();
        expect(await tint(), closeTo(opening, 5));
        await t.pump(const Duration(milliseconds: 275));
        expect(await tint(), inExclusiveRange(opening, button));
        await t.pump(const Duration(milliseconds: 190));
        expect(await tint(), closeTo(button, 5));
        await t.pumpAndSettle();
        expect(await tint(), button);
      },
    );
  }

  for (final brightness in Brightness.values) {
    testWidgets('solid capsule has just one background in $brightness', (
      t,
    ) async {
      await t.pumpWidget(
        TestApp(
          includeNavigatorKey: false,
          theme: ThemeData(brightness: brightness),
          child: Center(
            child: TonalButtonTheme(
              child: PopupAnchor(
                targetBuilder: (open) => FilledButton(
                  onPressed: open,
                  child: const ColoredBox(
                    color: Colors.white,
                    child: SizedBox(width: 18, height: 10),
                  ),
                ),
                popupBuilder: (_) => const PopupMenu(
                  items: [
                    PopupMenuItem(label: 'File'),
                    PopupMenuItem(label: 'URL'),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      final button = find.byType(FilledButton);
      final size = t.getSize(button);
      await t.tap(button);
      await t.pump();
      await t.pump(const Duration(milliseconds: 65));
      final menu = find.byType(PopupMenu);
      final route = ModalRoute.of(t.element(menu))! as AnchoredPopupRoute;
      final image = route.sourceImage!.value!;
      final data = (await t.runAsync(() => image.toByteData()))!;
      int alpha(int x, int y) => data.getUint8((y * image.width + x) * 4 + 3);
      expect(image.width, closeTo(size.width * t.view.devicePixelRatio, 1));
      expect(image.height, closeTo(size.height * t.view.devicePixelRatio, 1));
      expect(alpha(image.width ~/ 2, image.height ~/ 2), 255);
      expect(alpha(image.width ~/ 6, image.height ~/ 2), 0);
      PopupMenuCard card() =>
          t.widget<PopupMenuCard>(find.byType(PopupMenuCard));
      expect(card().bare, isTrue);
      await t.pumpAndSettle();
      expect(card().bare, isFalse);
      await t.tapAt(const Offset(10, 10));
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      expect(card().bare, isTrue);
      await t.pumpAndSettle();
      expect(menu, findsNothing);
      expect(t.getSize(button), size);
    });
  }

  for (final brightness in Brightness.values) {
    for (final quality in [null, ...LiquidGlassQuality.values]) {
      testWidgets('filled popup in $brightness with $quality', (t) async {
        final scheme = ColorScheme.fromSeed(
          seedColor: const Color(0xFF008960),
          brightness: brightness,
        );
        var calls = 0;
        await t.pumpWidget(
          TestApp(
            includeNavigatorKey: false,
            theme: ThemeData(colorScheme: scheme),
            liquidGlass: quality,
            child: Center(
              child: TonalButtonTheme(
                glass: quality != null,
                child: PopupAnchor(
                  targetBuilder: (open) => FilledButton(
                    onPressed: open,
                    child: const Text('Import'),
                  ),
                  popupBuilder: (_) => PopupMenu(
                    items: [
                      PopupMenuItem(label: 'File', onPressed: () => calls++),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        final button = find.byType(FilledButton);
        await t.tap(button);
        await t.pump();
        await t.pump(const Duration(milliseconds: 55));
        final menu = find.byType(PopupMenu);
        final route = ModalRoute.of(t.element(menu))! as AnchoredPopupRoute;
        if (quality == null) {
          expect(route.sourceGlass, isNull);
          expect(route.sourceColor, scheme.primary);
        } else {
          expect(
            route.sourceGlass,
            LiquidGlassStyle.tinted(scheme, scheme.primary),
          );
          expect(route.sourceColor.a, 0);
        }
        Navigator.of(t.element(menu)).pop();
        await t.pumpAndSettle();
        expect(menu, findsNothing);
        expect(calls, 0);
        await t.tap(button);
        await t.pumpAndSettle();
        await t.tap(find.text('File', findRichText: true));
        await t.pumpAndSettle();
        expect(calls, 1);
        expect(menu, findsNothing);
      });
    }
  }

  for (final quality in [null, LiquidGlassQuality.standard]) {
    testWidgets('ordinary icon keeps the regular popup ($quality)', (t) async {
      await t.pumpWidget(
        TestApp(
          includeNavigatorKey: false,
          liquidGlass: quality,
          child: Center(
            child: TonalButtonTheme(
              glass: quality != null,
              child: PopupAnchor(
                targetBuilder: (open) =>
                    IconButton(onPressed: open, icon: const Text('…')),
                popupBuilder: (_) =>
                    const PopupMenu(items: [PopupMenuItem(label: 'More')]),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.byType(IconButton));
      await t.pump();
      await t.pump(const Duration(milliseconds: 65));
      expect(
        t.widget<PopupMenuCard>(find.byType(PopupMenuCard)).bare,
        quality != null,
      );
      await t.pumpAndSettle();
      final menu = find.byType(PopupMenu);
      final route = ModalRoute.of(t.element(menu))! as AnchoredPopupRoute;
      expect(route.sourceGlass, isNull);
      await t.tapAt(const Offset(8, 8));
      await t.pumpAndSettle();
      expect(menu, findsNothing);
    });
  }
}
