import 'package:flutter_test/flutter_test.dart';
import 'package:reading_demo/main.dart';

void main() {
  testWidgets('reading progress can be replaced and restored', (t) async {
    await t.pumpWidget(const ReadingDemo());
    for (final busy in [true, false]) {
      await t.tap(find.text('阅读进度  '));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('42%'), busy ? findsNothing : findsOneWidget);
    }
  });
}
