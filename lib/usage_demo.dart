import 'models/usage_data.dart';
import 'models/usage_period.dart';

final usageDemoDate = DateTime(2026, 12, 16);

/// Immutable per launch. All four dimensions share the same offline rows.
class UsageDemo {
  UsageDemo({bool empty = false})
    : rows = [
        if (!empty)
          for (var i = 1; i <= 12; i++)
            UsageSample(
              slot: usageDemoDate.add(Duration(hours: i)),
              app: 'test.example.app$i',
              domain: 'example.test',
              host: '$i.example.test',
              node: 'Beta',
              direct: false,
              up: i * 1024,
              down: i * 81920,
            ),
      ];
  final List<UsageSample> rows;

  String name(UsageSample row, UsageDimension d) => switch (d) {
    UsageDimension.app => row.app,
    UsageDimension.domain => row.domain,
    UsageDimension.host => row.host,
    UsageDimension.node => row.node,
  };

  Iterable<UsageSample> select(int from, int to, UsageItem? item) =>
      rows.where((row) {
        final day = usageDay(row.slot);
        return day >= from &&
            day <= to &&
            (item == null || name(row, item.dimension) == item.name);
      });

  Map<int, UsageSum> group(
    int from,
    int to, {
    UsageItem? within,
    bool hourly = false,
  }) {
    final sums = <int, UsageSum>{};
    for (final row in select(from, to, within)) {
      final key = hourly ? row.slot.hour : usageDay(row.slot);
      sums[key] =
          (sums[key] ?? const UsageSum()) +
          (row.direct
              ? UsageSum(directUp: row.up, directDown: row.down)
              : UsageSum(proxyUp: row.up, proxyDown: row.down));
    }
    return sums;
  }

  Future<Map<int, UsageSum>> hours(int day) async =>
      group(day, day, hourly: true);
  Future<Map<int, UsageSum>> days(int from, int to) async => group(from, to);
  Future<Map<int, UsageSum>> daysOf(UsageItem item, int from, int to) async =>
      group(from, to, within: item);
  Future<bool> recorded() async => rows.isNotEmpty;
  Future<int> nameCount(UsageDimension d, int from, int to) async =>
      (await ranking(d, from, to)).length;
  Future<List<UsageRank>> ranking(
    UsageDimension d,
    int from,
    int to, {
    UsageItem? within,
    int? limit,
    Iterable<String> terms = const [],
  }) async {
    final ranks = <String, UsageRank>{};
    for (final row in select(from, to, within)) {
      final key = name(row, d);
      if (!terms.every(key.toLowerCase().contains)) continue;
      final old = ranks[key];
      ranks[key] = (
        name: key,
        up: (old?.up ?? 0) + row.up,
        down: (old?.down ?? 0) + row.down,
      );
    }
    final result = ranks.values.toList()
      ..sort((a, b) {
        final order = (b.up + b.down).compareTo(a.up + a.down);
        return order == 0 ? a.name.compareTo(b.name) : order;
      });
    return result.take(limit ?? result.length).toList();
  }
}
