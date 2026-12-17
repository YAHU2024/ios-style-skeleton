part of '../action.dart';

@Riverpod(keepAlive: true)
class BackupAction extends _$BackupAction {
  int _generation = 0;
  bool _busy = false;
  final _snapshots =
      <
        String,
        ({
          List<Profile> profiles,
          int? selected,
          Map<int, String> files,
          Map<String, String> external,
        })
      >{};

  @override
  void build() {}

  void cancel() {
    _generation++;
    _busy = false;
  }

  Future<bool> run({RestoreOption? restore, String slot = 'local'}) async {
    if (_busy) return false;
    _busy = true;
    final token = ++_generation;
    try {
      await Future<void>.delayed(const Duration(milliseconds: 450));
      if (!ref.mounted || token != _generation) return false;
      final documents = ref.read(documentsProvider);
      if (restore == null) {
        _snapshots[slot] = (
          profiles: List.of(ref.read(profilesProvider)),
          selected: ref.read(currentProfileIdProvider),
          files: Map.of(documents.profiles),
          external: Map.of(documents.external),
        );
      } else {
        final saved = _snapshots[slot];
        final profiles =
            saved?.profiles ?? profilesFor(ref.read(sampleSceneProvider));
        await ref.read(profilesProvider.notifier).replaceSnapshot(profiles);
        if (!ref.mounted) return false;
        ref.read(currentProfileIdProvider.notifier).value =
            saved?.selected ?? profiles.firstOrNull?.id;
        documents.profiles
          ..clear()
          ..addAll(saved?.files ?? {});
        if (restore == RestoreOption.all) {
          documents.external
            ..clear()
            ..addAll(saved?.external ?? {});
        }
      }
      return true;
    } finally {
      if (token == _generation) _busy = false;
    }
  }
}
