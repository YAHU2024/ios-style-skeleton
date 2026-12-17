part of '../action.dart';

@Riverpod(keepAlive: true)
class StoreAction extends _$StoreAction {
  @override
  void build() {}
  Future<void> shakingStore() async {}
  void savePreferencesDebounce() {}

  Future<void> handleClear() async {
    ref.read(documentsProvider).reset();
    ref.read(runTimeProvider.notifier).value = null;
    debouncer.cancel(FunctionTag.updateGroups);
    ref.read(backupActionProvider.notifier).cancel();
    ref.invalidate(backupActionProvider);
    final scene = ref.read(sampleSceneProvider);
    final profiles = profilesFor(scene);
    await ref.read(profilesProvider.notifier).replaceSnapshot(profiles);
    if (!ref.mounted) return;
    ref.read(currentProfileIdProvider.notifier).value =
        profiles.firstOrNull?.id;
    ref.read(davSettingProvider.notifier).value = null;
    ref.read(appSettingProvider.notifier).value = AppSettingProps(
      locale: 'zh',
      openLogs: true,
      developerMode: scene == 'developer',
      floatingNavigationBar: scene != 'fixed',
    );
    ref.read(groupsProvider.notifier).value = ref.read(sampleGroupsProvider);
    ref.read(proxiesStyleSettingProvider.notifier).value = ProxiesStyleProps(
      type: scene == 'many' ? ProxiesType.tab : ProxiesType.list,
    );
  }
}
