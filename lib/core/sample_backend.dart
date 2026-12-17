import 'core.dart';

const sampleMesh = MeshStatus(
  state: MeshState.running,
  name: '示例设备',
  own: MeshPeer(id: 'local', name: '示例设备', online: true),
  peers: [
    MeshPeer(
      id: '1',
      name: '示例平板',
      online: true,
      exitOption: true,
      addrs: ['192.0.2.8'],
      os: 'android',
    ),
    MeshPeer(id: '2', name: '用于核对长文本省略和排版的离线示例设备', os: 'windows'),
  ],
);

class SampleBackend extends CoreBackend {
  @override
  final CoreApi api = _SampleApi();
  @override
  int lifecycleRevision = 0;
  @override
  Future<CoreLifecycleResult> start() async => CoreLifecycleResult(
    revision: ++lifecycleRevision,
    outcome: CoreLifecycleOutcome.applied,
  );
  @override
  Future<CoreLifecycleResult> close() => start();
  @override
  Future<CoreLifecycleResult> restart() => start();
}

class _SampleApi implements CoreApi {
  @override
  Future<List<ProviderInfo>> providers() async => [];
  @override
  Future<void> releaseMemory() async {}
  @override
  Future<void> resetTraffic() async {}
  @override
  Future<List<WarningInfo>> lastWarnings() async => [];
  @override
  Future<Map<int, String>> validateFilters(List<String> filters) async => {
    for (final (i, line) in filters.indexed)
      if (line.trim().isEmpty) i: '示例输入为空',
  };
  @override
  Future<void> closeConnections({List<int>? ids}) async {}
  @override
  Future<JsonMap> mitmModuleStatus() async => {};
  @override
  Future<JsonMap> validateMitm(JsonMap config) async => {};
  @override
  Future<Object?> runMitmScript(String name, {Duration? guard}) async => {
    'result': '本地示例',
  };
  @override
  Future<void> fetchMitmModule({String? name}) async {}
  @override
  Future<void> clearDnsCache() async {}
  @override
  Future<CoreStats> stats({StatsView? view}) async =>
      const CoreStats(rss: 24 * 1024 * 1024);
  @override
  Future<JsonMap> generateMitmCertificate() async => {
    'pem': 'OFFLINE SAMPLE',
    'subject': '示例',
    'fingerprint': '00' * 32,
    'not-before': '2026-01-01T00:00:00Z',
    'not-after': '2027-01-01T00:00:00Z',
  };
  @override
  Future<T> readMitmModule<T>(
    String text, {
    Map<String, String> arguments = const {},
    Map<String, String> attachments = const {},
    String language = '',
    required T Function(JsonMap answer) read,
  }) async {
    return read({
      'format': 'surge',
      'meta': {
        'name': RegExp(
          r'^#!name=(.+)',
          multiLine: true,
        ).firstMatch(text)?.group(1)?.trim(),
        'desc': '离线示例',
      },
    });
  }

  @override
  Future<void> debugCrash() async {}
  @override
  Future<void> stopUsage() async {}
  @override
  int? get readySession => null;
  @override
  Future<void> updateGeo(String kind) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
  }

  @override
  Future<void> updateProvider(String name) => updateGeo(name);
  @override
  Future<MeshStatus> tailnetStatus() async => sampleMesh;
  @override
  Future<void> logoutTailnet() async {}
  @override
  Future<void> setExitNode(String exitNode) async {}
  @override
  Future<void> clearEffect(int profileId) async {}
  @override
  Future<JsonMap?> proxyDefinition(String name) async => {
    'name': name,
    'type': 'direct',
  };
  @override
  Future<Object?> ruleList() async => [];
  @override
  Future<TextOutput> dumpRuleSet(
    String profilePath, {
    String? outputFile,
  }) async => const TextOutput(text: 'DOMAIN,example.test');
  @override
  Future<Map<int, String>> validateProxies(List<JsonMap> proxies) async => {
    for (final (index, item) in proxies.indexed)
      if ((item['name']?.toString().trim() ?? '').isEmpty) index: '请填写名称',
  };
  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('未配置此离线示例 ${invocation.memberName}');
}
