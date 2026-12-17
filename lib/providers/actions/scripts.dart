part of '../action.dart';

@Riverpod(keepAlive: true)
class ScriptsAction extends _$ScriptsAction {
  final _writes = SerialTaskScheduler();

  @override
  void build() {}

  Future<bool> save(String label, String text, {int? id, String? url}) =>
      _writes.run(() async {
        final script = id == null
            ? Script.create(label: label, url: url)
            : await database.scriptsDao.get(id).getSingleOrNull();
        if (script == null || !ref.mounted) return false;
        final key = script.updatingKey;
        final edited =
            ref.read(updatingKeysProvider).contains(key) &&
            ref.read(documentsProvider).scripts[script.id] != text;
        final saved = await _publish(
          script,
          text,
          label: label,
          create: id == null,
        );
        if (edited && ref.mounted) {
          ref.read(updatingKeysProvider.notifier).stopKeys([key]);
        }
        return saved;
      });

  Future<void> deleteScript(int id) => _writes.run(() async {
    if (!ref.mounted) return;
    await database.transaction(() async {
      await database.scripts.remove((t) => t.id.equals(id));
    });
    if (!ref.mounted) return;
    ref.read(documentsProvider).scripts.remove(id);
    final inUse = ref.read(currentProfileProvider)?.scriptId == id;
    ref
        .read(profilesProvider.notifier)
        .updateWhere(
          (profile) => profile.scriptId == id,
          (profile) => profile.copyWith(scriptId: null),
        );
    if (inUse) _apply();
  });

  void _apply() => ref
      .read(setupActionProvider.notifier)
      .applyProfileDebounce(silence: true);

  Future<void> updateScript(Script script) => changeUrl(script, script.url!);

  /// False when [script] was deleted, moved or edited during the download.
  Future<bool> changeUrl(Script script, String url) async {
    final keys = ref.read(updatingKeysProvider.notifier);
    final operation = keys.start(script.updatingKey);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 350));
      return await _writes.run(
        () async =>
            ref.mounted &&
            keys.isActive(script.updatingKey, operation) &&
            await _publish(
              script,
              ref.read(documentsProvider).scripts[script.id] ?? scriptTemplate,
              url: url,
            ),
      );
    } finally {
      if (ref.mounted) keys.stop(script.updatingKey, operation);
    }
  }

  Future<bool> _publish(
    Script script,
    String text, {
    String? label,
    String? url,
    bool create = false,
  }) async {
    final saved = await database.transaction(() async {
      if (create) {
        await database.into(database.scripts).insert(script.toCompanion());
      } else if (!await database.scriptsDao.change(script, label, url)) {
        return false;
      }
      return true;
    });
    if (saved && ref.mounted) {
      ref.read(documentsProvider).scripts[script.id] = text;
    }
    if (saved &&
        ref.mounted &&
        ref.read(currentProfileProvider)?.scriptId == script.id) {
      _apply();
    }
    return saved;
  }
}
