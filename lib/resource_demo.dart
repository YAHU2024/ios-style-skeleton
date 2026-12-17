import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'common/common.dart';
import 'enum/enum.dart';
import 'models/models.dart';
import 'samples.dart';

typedef ResourceCatalog = ({
  List<IconSet> iconSets,
  List<ClashProvider> ruleProviders,
  List<Script> scripts,
  List<MitmModule> modules,
});

const emptyCatalog = (
  iconSets: <IconSet>[],
  ruleProviders: <ClashProvider>[],
  scripts: <Script>[],
  modules: <MitmModule>[],
);

// Only rows that are syncable in the reference are included.
ResourceCatalog seedCatalog(String scene) {
  if (scene == 'empty') return emptyCatalog;
  final time = DateTime.utc(2026, 12, 16, 8);
  return (
    iconSets: const [
      IconSet(
        id: 12,
        name: '示例图标',
        url: 'https://sample.invalid/icons',
        icons: [IconSetIcon(name: '缺图示例', url: '')],
      ),
    ],
    ruleProviders: const [
      ClashProvider(
        id: 13,
        label: '示例资源',
        url: 'https://sample.invalid/resource',
      ),
    ],
    scripts: [
      Script(
        id: 11,
        label: '本地示例',
        url: 'https://sample.invalid/text',
        lastUpdateTime: time,
      ),
    ],
    modules: [
      if (scene == 'many')
        MitmModule(
          id: 14,
          name: '示例模块',
          url: 'https://sample.invalid/module',
          enabled: false,
          lastUpdateTime: time,
        ),
    ],
  );
}

final catalogEditorProvider = NotifierProvider<CatalogEditor, ResourceCatalog>(
  CatalogEditor.new,
);
final resourceCatalogProvider = Provider<ResourceCatalog>((ref) {
  final all = ref.watch(catalogEditorProvider);
  return (
    iconSets: all.iconSets.where((i) => i.isRemote).toList(),
    ruleProviders: all.ruleProviders.where((i) => i.isRemote).toList(),
    scripts: all.scripts,
    modules: all.modules,
  );
});

class CatalogEditor extends Notifier<ResourceCatalog> {
  final documents = <int, String>{};

  @override
  ResourceCatalog build() {
    documents.clear();

    return seedCatalog(ref.watch(sampleSceneProvider));
  }

  void _icons(List<IconSet> items) => state = (
    iconSets: items,
    ruleProviders: state.ruleProviders,
    scripts: state.scripts,
    modules: state.modules,
  );
  void _rules(List<ClashProvider> items) => state = (
    iconSets: state.iconSets,
    ruleProviders: items,
    scripts: state.scripts,
    modules: state.modules,
  );
  void deleteIcon(int id) =>
      _icons(state.iconSets.where((s) => s.id != id).toList());
  void delProvider(ClashProvider item) {
    documents.remove(item.id);
    _rules(state.ruleProviders.where((s) => s.id != item.id).toList());
  }

  void orderIcons(int a, int b) => _icons(state.iconSets.copyAndReorder(a, b));
  void orderRules(int a, int b) =>
      _rules(state.ruleProviders.copyAndReorder(a, b));
  Future<IconSet?> edit(
    IconSet item,
    String name, {
    String? url,
    DateTime? time,
  }) async {
    if (!state.iconSets.contains(item)) return null;
    final next = item.copyWith(
      name: name.isEmpty ? item.name : name,
      url: url ?? item.url,
      lastUpdateTime: time ?? item.lastUpdateTime,
    );
    _icons([for (final x in state.iconSets) x.id == item.id ? next : x]);
    return next;
  }

  Future<IconSet?> importUrl(String url, {String name = ''}) async {
    final old = state.iconSets
        .where((i) => i.url == url && url.isNotEmpty)
        .firstOrNull;
    if (old != null) return edit(old, name);
    final item = IconSet(
      id: snowflake.id,
      name: name.isEmpty ? '本地图标' : name,
      url: url,
      icons: const [IconSetIcon(name: '占位', url: '')],
    );
    _icons([...state.iconSets, item]);
    return item;
  }

  Future<ClashProvider> putProvider(
    ClashProvider item, {
    ClashProvider? previous,
    List<int>? content,
  }) async {
    if (previous != null && !state.ruleProviders.contains(previous)) {
      throw StateError('资源已变更');
    }
    if (content != null) documents[item.id] = utf8.decode(content);
    _rules([
      for (final x in state.ruleProviders) x.id == item.id ? item : x,
      if (!state.ruleProviders.any((x) => x.id == item.id)) item,
    ]);
    return item;
  }
}

Map<String, FileInfo> fileSamples(ResourceCatalog catalog) => {
  for (final type in GeoResource.values)
    type.updatingKey: FileInfo(
      size: (type.index + 1) * 1048576,
      lastModified: DateTime.utc(2026, 12, 16),
    ),
  for (final item in catalog.ruleProviders)
    item.updatingKey: const FileInfo(size: 2048),
  for (final item in catalog.scripts)
    item.updatingKey: const FileInfo(size: 512),
};

final resourceSettingsProvider =
    NotifierProvider<
      ResourceSettings,
      ({bool enabled, int hours, Map<GeoResource, String> urls})
    >(ResourceSettings.new);

class ResourceSettings
    extends
        Notifier<({bool enabled, int hours, Map<GeoResource, String> urls})> {
  @override
  ({bool enabled, int hours, Map<GeoResource, String> urls}) build() =>
      (enabled: true, hours: 24, urls: defaultGeoXUrl);

  void setEnabled(bool value) =>
      state = (enabled: value, hours: state.hours, urls: state.urls);
  void setHours(int value) {
    if (value <= 0) throw ArgumentError.value(value);
    state = (enabled: state.enabled, hours: value, urls: state.urls);
  }

  void setUrl(GeoResource type, String value) {
    if (!value.isUrl) throw ArgumentError.value(value);
    state = (
      enabled: state.enabled,
      hours: state.hours,
      urls: Map.unmodifiable({...state.urls, type: value}),
    );
  }
}

final resourceUpdatesProvider = NotifierProvider<ResourceUpdates, Set<String>>(
  ResourceUpdates.new,
);
final resourceBusyProvider = Provider.family<bool, String>(
  (ref, key) =>
      ref.watch(resourceUpdatesProvider.select((keys) => keys.contains(key))),
);

class ResourceUpdates extends Notifier<Set<String>> {
  late Map<String, FileInfo> files;
  final _completed = <String, DateTime>{};
  bool _failed = false;
  final _attempted = <int>{};
  Future<IconSet?> syncIcon(IconSet item) async {
    final key = item.updatingKey;
    if (state.contains(key)) return null;
    final accepted = await sync(key, fail: _attempted.add(item.id));
    if (!accepted || !ref.mounted) return null;
    return ref
        .read(catalogEditorProvider.notifier)
        .edit(item, item.name, time: completedAt(key));
  }

  @override
  Set<String> build() {
    ref.watch(sampleSceneProvider);
    files = fileSamples(ref.read(resourceCatalogProvider));
    ref.listen(resourceCatalogProvider, (_, next) {
      final refreshed = fileSamples(next);
      files.removeWhere((k, _) => !refreshed.containsKey(k));
      files.addAll(refreshed);
      final keys = {
        ...refreshed.keys,
        for (final item in next.iconSets) item.updatingKey,
        for (final item in next.modules) item.updatingKey,
      };
      _completed.removeWhere((k, _) => !keys.contains(k));
    });
    _completed.clear();
    _attempted.clear();
    _failed = false;
    return const {};
  }

  DateTime? completedAt(String key) => _completed[key];

  Future<bool> sync(String key, {bool fail = false}) async {
    if (state.contains(key)) return false;
    final snapshot = files;
    state = {...state, key};
    try {
      final ms = key.startsWith('geo_resource_')
          ? 450
          : key.startsWith('script_')
          ? 350
          : key.startsWith('mitm_module_')
          ? 300
          : 320;
      await Future<void>.delayed(Duration(milliseconds: ms));
      if (!ref.mounted || !identical(snapshot, files)) return false;
      if (fail) throw StateError('示例资源更新失败');
      final now = DateTime.now().toUtc();
      _completed[key] = now;
      // Geo fixtures retain the upstream timestamp even after a refresh.
      final old = files[key];
      if (old != null) {
        files[key] = FileInfo(size: old.size, lastModified: old.lastModified);
      }
      return true;
    } finally {
      if (ref.mounted && identical(snapshot, files)) {
        state = {...state}..remove(key);
      }
    }
  }

  Future<List<UpdatingMessage>> updateAll() async {
    if (state.isNotEmpty) return const [];
    final catalog = ref.read(resourceCatalogProvider);
    final failureKey = _failed
        ? null
        : catalog.ruleProviders.firstOrNull?.updatingKey;
    if (failureKey != null) _failed = true;
    final tasks = {
      for (final g in GeoResource.values) g.updatingKey: g.name,
      for (final i in catalog.iconSets) i.updatingKey: i.name,
      for (final r in catalog.ruleProviders) r.updatingKey: r.label,
      for (final s in catalog.scripts) s.updatingKey: s.label,
      for (final m in catalog.modules) m.updatingKey: m.name,
    };
    final failures = <UpdatingMessage>[];
    await Future.wait(
      tasks.entries.map((item) async {
        try {
          await sync(item.key, fail: item.key == failureKey);
        } on StateError catch (error) {
          failures.add(
            UpdatingMessage(label: item.value, message: error.message),
          );
        }
      }),
    );
    return failures;
  }
}
