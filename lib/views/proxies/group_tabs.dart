import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/common.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

class GroupTabs extends StatelessWidget {
  const GroupTabs({super.key, required this.controller, required this.groups});

  final TabController controller;
  final List<Group> groups;

  @override
  Widget build(BuildContext context) => OverflowTabs(
    controller: controller,
    labels: [for (final group in groups) group.name],
    menuTooltip: context.appLocalizations.proxyGroup,
  );
}
