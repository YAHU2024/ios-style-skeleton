// Derived from FlClash list rows, 2026-12-17. GPL-3.0.
import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

/// Keeps the original trailing edge stable while the busy indicator fades.
class StatusTrailing extends StatelessWidget {
  const StatusTrailing({super.key, required this.busy, required this.child});

  final bool busy;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: context.motionDuration(commonDuration),
    layoutBuilder: (currentChild, previousChildren) => Stack(
      alignment: AlignmentDirectional.centerEnd,
      children: [...previousChildren, ?currentChild],
    ),
    child: busy
        ? const ActivityIndicator(key: ValueKey('updating'), size: 24)
        : child,
  );
}
