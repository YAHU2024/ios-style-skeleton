import 'package:fl_clash/core/sample_backend.dart' show sampleMesh;
import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/core.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import '../samples.dart';
import 'package:fl_clash/state.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prism_ui/banner.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'config.dart';

import 'state.dart';

part 'generated/tailnet.g.dart';

@riverpod
bool tailnetEnabled(Ref ref) {
  return ref.watch(tailscaleSettingProvider.select((state) => state.enable));
}

/// The outbounds the Core adds for the joined networks.
@riverpod
List<String> meshOutbounds(Ref ref) {
  return [if (ref.watch(tailnetEnabledProvider)) tailscaleOutbound];
}

@riverpod
List<String> ruleBaseTargets(Ref ref) {
  return [...RuleTarget.baseTargetNames, ...ref.watch(meshOutboundsProvider)];
}

@Riverpod(keepAlive: true)
Future<String> tailnetDefaultHostname(Ref ref) async {
  return 'localhost';
}

extension TailnetSnapshot on AsyncValue<MeshStatus?> {
  MeshStatus? get current => isLoading || hasError ? null : value;
}

extension TailnetNode on MeshStatus {
  (String, String?) get localNode => (name, own?.id);
}

extension TailnetConfig on Tailscale {
  (String, String, bool) get registration => (controlUrl, authKey, ephemeral);
  Tailscale get withoutExit => exitNode.isEmpty ? this : copyWith(exitNode: '');
}

Tailscale? get appliedTailnet => switch (globalState.appliedConfig) {
  AppliedRunning(:final built?) => built.inputs.$2.tailscale,
  _ => null,
};

@riverpod
bool tailnetApplied(Ref ref) {
  final wanted = ref.watch(
    tailscaleSettingProvider.select((s) => s.withoutExit),
  );
  return wanted.enable && appliedTailnet?.withoutExit == wanted;
}

@riverpod
Stream<MeshStatus?> tailnetStatus(Ref ref) {
  final settings = ref.watch(
    tailscaleSettingProvider.select((s) => s.withoutExit),
  );
  if (!settings.enable || !ref.watch(_demoRunning)) {
    return Stream.value(null);
  }
  final address = ref.watch(tailscaleSettingProvider.select((s) => s.exitNode));
  return Stream.value(
    MeshStatus(
      state: sampleMesh.state,
      name: sampleMesh.name,
      own: sampleMesh.own,
      peers: sampleMesh.peers,
      exitNode:
          sampleMesh.peers
              .where((p) => p.addrs.contains(address))
              .firstOrNull
              ?.id ??
          '',
    ),
  );
}

@Riverpod(keepAlive: true)
class TailnetSignIn extends _$TailnetSignIn {
  @override
  bool build() => false;
  Future<void> signIn() async {
    state = true;
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (ref.mounted) state = false;
  }
}

@Riverpod(keepAlive: true)
class TailnetExit extends _$TailnetExit {
  @override
  String? build() => null;

  Future<void> select(MeshPeer? peer) async {
    if (state != null) return;
    state = peer?.name ?? '';
    try {
      final settings = ref.read(tailscaleSettingProvider);
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (!ref.mounted ||
          !settings.enable ||
          ref.read(tailscaleSettingProvider) != settings) {
        return;
      }
      if (peer != null &&
          (!peer.online || !peer.exitOption || peer.addrs.isEmpty)) {
        return;
      }
      ref.read(tailscaleSettingProvider.notifier).value = settings.copyWith(
        exitNode: peer?.addrs.firstOrNull ?? '',
      );
    } catch (error) {
      dialogs.showBanner(compactError(error), level: BannerLevel.error);
    } finally {
      if (ref.mounted) state = null;
    }
  }
}

// The many fixture exposes the device sheet without starting an engine.
final _demoRunning = Provider<bool>(
  (ref) =>
      ref.watch(sampleSceneProvider) == 'many' || ref.watch(isStartProvider),
);

@riverpod
TailnetPhase tailnetPhase(Ref ref) {
  if (!ref.watch(tailnetEnabledProvider)) {
    return TailnetPhase.off;
  }
  if (!ref.watch(_demoRunning)) {
    return TailnetPhase.idle;
  }
  final status = ref.watch(tailnetStatusProvider);
  if (status.hasError) return TailnetPhase.failed;
  return switch (status.current?.state) {
    null || MeshState.starting || MeshState.stopped => TailnetPhase.connecting,
    MeshState.needsLogin => TailnetPhase.needsLogin,
    MeshState.needsApproval => TailnetPhase.needsApproval,
    MeshState.running => TailnetPhase.connected,
    MeshState.failed => TailnetPhase.failed,
  };
}

@riverpod
bool tailnetLive(Ref ref) {
  final phase = ref.watch(tailnetPhaseProvider);
  // The offline sample has no connected engine. Use its local device snapshot.
  return phase == TailnetPhase.connected;
}
