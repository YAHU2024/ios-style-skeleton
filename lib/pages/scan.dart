import 'package:flutter/widgets.dart';
import 'package:fl_clash/ui/ui.dart';
import 'scan_overlay.dart';

class ScanPage extends StatelessWidget {
  const ScanPage({super.key});
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xff36393e),
    child: LayoutBuilder(
      builder: (context, c) {
        final layout = ScanLayout(
          size: c.biggest,
          padding: MediaQuery.paddingOf(context),
          hintHeight: 36,
        );
        return Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: ScannerOverlay(
                  scanWindow: layout.scanWindow,
                  color: const Color(0xffeeeeee),
                ),
              ),
            ),
            Positioned.fromRect(
              rect: layout.scanWindow,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () =>
                    Navigator.pop(context, 'https://sample.invalid/scan'),
                child: const Center(
                  child: Text(
                    '点按使用示例二维码',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('取消', style: TextStyle(color: Colors.white)),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}
