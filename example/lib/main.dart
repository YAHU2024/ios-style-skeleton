import 'package:flutter/widgets.dart';
import 'package:status_trailing/status_trailing.dart';

void main() => runApp(const ReadingDemo());

class ReadingDemo extends StatefulWidget {
  const ReadingDemo({super.key});
  @override
  State<ReadingDemo> createState() => _ReadingDemoState();
}

class _ReadingDemoState extends State<ReadingDemo> {
  bool busy = false;
  @override
  Widget build(BuildContext context) => WidgetsApp(
    color: const Color(0xFF222222),
    builder: (context, _) => Center(
      child: GestureDetector(
        onTap: () => setState(() => busy = !busy),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('阅读进度  '),
            StatusTrailing(busy: busy, child: const Text('42%')),
          ],
        ),
      ),
    ),
  );
}
