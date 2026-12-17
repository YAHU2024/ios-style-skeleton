import 'package:flutter_riverpod/flutter_riverpod.dart' show Provider;
import '../samples.dart';
import '../usage_demo.dart';
export '../usage_demo.dart' show usageDemoDate;
import 'dart:math' as math;

import 'package:fl_clash/common/app_localizations.dart';
import 'package:fl_clash/common/search.dart';
import 'package:fl_clash/models/usage_data.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/usage_period.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'generated/usage.g.dart';

const _topCount = 5;

const usageAllLimit = 2000;

final usageDemoProvider = Provider<UsageDemo>(
  (ref) => UsageDemo(empty: ref.watch(sampleSceneProvider) == 'empty'),
);

@riverpod
Future<String?> appLabel(Ref ref, String name) async => null;

String usageShownName(
  AppLocalizations l,
  UsageDimension dimension,
  String name, {
  String? label,
}) {
  if (name.isEmpty) {
    return dimension == UsageDimension.app ? l.unknown : l.other;
  }
  if (dimension == UsageDimension.node && name == 'DIRECT') {
    return l.direct;
  }
  return label ?? name;
}

typedef UsageTop = ({List<UsageRank> rows, int count});

Stream<T> _watched<T>(Ref ref, Future<T> Function(UsageDemo) read) {
  final demo = ref.watch(usageDemoProvider);
  return Stream.fromFuture(
    Future.delayed(const Duration(milliseconds: 40), () => read(demo)),
  );
}

/// One sum for each bar of [range].
@riverpod
Stream<List<UsageSum>> usageBars(Ref ref, UsageRange range) {
  return _watched(ref, (demo) async {
    if (range.period == UsagePeriod.day) {
      final hours = await demo.hours(range.from);
      return [
        for (var hour = 0; hour < range.barCount; hour++)
          hours[hour] ?? const UsageSum(),
      ];
    }
    final days = await demo.days(range.from, range.to);
    return [
      for (var index = 0; index < range.barCount; index++)
        days[usageDay(range.dateOfBar(index))] ?? const UsageSum(),
    ];
  });
}

@riverpod
Stream<UsageTop> usageTop(Ref ref, UsageDimension dimension, int from, int to) {
  return _watched(ref, (demo) async {
    final rows = await demo.ranking(dimension, from, to, limit: _topCount);
    final count = rows.length < _topCount
        ? rows.length
        : await demo.nameCount(dimension, from, to);
    return (rows: rows, count: count);
  });
}

typedef UsageDetail = ({
  UsageSum sum,
  int share,
  List<UsageSum> bars,
  List<(UsageDimension, List<UsageRank>)> parts,
});

List<UsageDimension> usageDetailDimensions(UsageDimension dimension) =>
    switch (dimension) {
      UsageDimension.app => const [UsageDimension.domain, UsageDimension.node],
      UsageDimension.domain => const [
        UsageDimension.app,
        UsageDimension.host,
        UsageDimension.node,
      ],
      UsageDimension.host ||
      UsageDimension.node => const [UsageDimension.app, UsageDimension.domain],
    };

UsageSum usageSumOf(Iterable<UsageSum> sums) =>
    sums.fold(const UsageSum(), (total, sum) => total + sum);

/// The numbers and rankings are of [from] to [to], one day of [range] or all
/// of it; the bars are always the whole range, which a day's has none of.
@riverpod
Stream<UsageDetail> usageDetail(
  Ref ref,
  UsageDimension dimension,
  String name,
  UsageRange range,
  int from,
  int to,
) {
  final item = (dimension: dimension, name: name);
  return _watched(ref, (demo) async {
    final (days, all, parts) = await (
      demo.daysOf(item, range.from, range.to),
      demo.days(from, to),
      [
        for (final other in usageDetailDimensions(dimension))
          demo
              .ranking(other, from, to, within: item, limit: _topCount)
              .then((rows) => (other, rows)),
      ].wait,
    ).wait;
    final sum = usageSumOf([
      for (final MapEntry(:key, :value) in days.entries)
        if (key >= from && key <= to) value,
    ]);
    final total = usageSumOf(all.values).total;
    return (
      sum: sum,
      share: sum.total == 0 || total == 0
          ? 0
          : math.max(1, (sum.total * 200 + total) ~/ (total * 2)),
      bars: range.period == UsagePeriod.day
          ? const <UsageSum>[]
          : [
              for (var index = 0; index < range.barCount; index++)
                days[usageDay(range.dateOfBar(index))] ?? const UsageSum(),
            ],
      parts: [
        for (final (other, rows) in parts)
          if (rows.any(
            (row) => other != UsageDimension.host || row.name.isNotEmpty,
          ))
            (other, rows),
      ],
    );
  });
}

@riverpod
Stream<UsageSum> usageTotal(Ref ref, int from, int to) {
  return _watched(
    ref,
    (demo) async => usageSumOf((await demo.days(from, to)).values),
  );
}

Duration? _noRetry(int retryCount, Object error) => null;

typedef UsageAll = ({List<UsageRank> rows, bool more});

@Riverpod(retry: _noRetry)
Stream<List<UsageRank>> usageNames(
  Ref ref,
  UsageDimension dimension,
  int from,
  int to,
  String query,
) {
  final terms = SearchQuery(query).terms;
  return _watched(
    ref,
    (demo) => demo.ranking(
      dimension,
      from,
      to,
      terms: terms,
      limit: dimension == UsageDimension.domain ? usageAllLimit + 1 : null,
    ),
  );
}

@riverpod
AsyncValue<UsageAll> usageAll(
  Ref ref,
  UsageDimension dimension,
  int from,
  int to,
  String query,
) {
  final search = SearchQuery(query);
  final inDatabase = dimension == UsageDimension.domain || search.isEmpty;
  final names = ref.watch(
    usageNamesProvider(
      dimension,
      from,
      to,
      dimension == UsageDimension.domain ? search.terms.join(' ') : '',
    ),
  );
  return names.whenData((rows) {
    final kept = inDatabase
        ? rows
        : [
            for (final row in rows)
              if (search.matches([
                row.name,
                usageShownName(
                  currentAppLocalizations,
                  dimension,
                  row.name,
                  label: dimension == UsageDimension.app && row.name.isNotEmpty
                      ? ref.watch(appLabelProvider(row.name)).value
                      : null,
                ),
              ]))
                row,
          ];
    return (
      rows: kept.length > usageAllLimit ? kept.sublist(0, usageAllLimit) : kept,
      more: kept.length > usageAllLimit,
    );
  });
}

typedef UsageRecent = ({DateTime today, List<UsageSum> days});

/// Same calendar anchor as the full usage view.
@riverpod
Stream<UsageRecent> usageRecent(Ref ref) {
  return _watched(ref, (demo) async {
    final now = usageDemoDate;
    final dates = [
      for (var back = 6; back >= 0; back--)
        DateTime(now.year, now.month, now.day - back),
    ];
    final days = await demo.days(usageDay(dates.first), usageDay(dates.last));
    return (
      today: dates.last,
      days: [
        for (final date in dates) days[usageDay(date)] ?? const UsageSum(),
      ],
    );
  });
}

@riverpod
Stream<bool> usageRecorded(Ref ref) => _watched(ref, (demo) => demo.recorded());
