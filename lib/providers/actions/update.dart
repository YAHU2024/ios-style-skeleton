part of '../action.dart';

@Riverpod(keepAlive: true)
class UpdateAction extends _$UpdateAction {
  @override
  void build() {}

  set _state(UpdateState value) =>
      ref.read(appUpdateStateProvider.notifier).value = value;

  Future<UpdateCheckOutcome> checkUpdate({bool user = false}) async {
    _state = UpdateChecking(user: user);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (ref.mounted) _state = const UpdateIdle();
    return UpdateCheckOutcome.settled;
  }

  Future<void> testDownload() async {
    await checkUpdate(user: true);
  }

  void cancelDownload() {
    _state = const UpdateIdle();
  }

  Future<void> discard() async {
    cancelDownload();
  }

  Future<void> install() async {
    cancelDownload();
  }

  Future<void> settle() async {
    cancelDownload();
  }
}
