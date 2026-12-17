import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'enum/enum.dart';
import 'models/models.dart';

const customImportText = '''proxy-groups:
  - name: 示例选择
    type: select
    proxies: [DIRECT, REJECT]
rules:
  - DOMAIN,example.test,示例选择
  - MATCH,DIRECT
''';

const sampleText = '''mode: rule
dns:
  enable: true
  hosts:
    example.test: 192.0.2.1
rules:
  - MATCH,DIRECT
''';
final sampleRules = <int, String>{};
const moduleSample = '#!name=示例模块';
// Drafts belong to the editor until its parent accepts the save.
final documentsProvider = Provider((ref) => DemoDocuments());

class DemoDocuments {
  final modules = <int, String>{14: moduleSample};
  final attachments = <String, List<int>>{};
  final scripts = <int, String>{};
  final profiles = <int, String>{};
  String profile(int id) => profiles[id] ?? sampleText;
  final external = <String, String>{};
  String? lastExport;
  void reset() {
    profiles.clear();
    external.clear();
    scripts.clear();
    lastExport = null;
  }
}

const sampleGroup = Group(
  name: '示例组',
  type: GroupType.Selector,
  hidden: false,
  now: 'Beta',
  all: [
    Proxy(name: 'Zulu', type: 'Direct'),
    Proxy(name: 'Alpha', type: 'Direct'),
    Proxy(name: 'Beta', type: 'Direct'),
  ],
);
const scenario = String.fromEnvironment('SCENE', defaultValue: 'home');
final sampleSceneProvider = Provider<String>((ref) => scenario);
const providerPath = 'sample://external';
final sampleGroupsProvider = Provider<List<Group>>(
  (ref) => sampleGroups(ref.watch(sampleSceneProvider)),
);
List<Group> sampleGroups(String scene) => [
  if (scene != 'empty')
    scene == 'single'
        ? sampleGroup.copyWith(all: [sampleGroup.all.last])
        : sampleGroup,
  if (scene == 'many')
    for (var i = 1; i <= 9; i++) sampleGroup.copyWith(name: '更多示例分组 $i'),
];
List<Profile> profilesFor(String scene) => switch (scene) {
  'empty' => [],
  'single' => [sampleProfiles.first],
  'many' => [
    ...sampleProfiles,
    for (var i = 4; i <= 32; i++)
      sampleProfiles[1].copyWith(
        id: i,
        order: i - 1,
        label: '本地记录 $i · 这是一条用于验证窄屏换行和省略的长名称示例',
      ),
  ],
  _ => sampleProfiles,
};
const sampleProfiles = [
  Profile(
    id: 1,
    label: '示例订阅',
    type: ProfileType.url,
    url: 'https://sample.invalid/demo',
    autoUpdate: false,
    autoUpdateDuration: Duration.zero,
    selectedMap: {'示例组': 'Beta'},
    unfoldSet: {'示例组'},
    currentGroupName: '示例组',
  ),
  Profile(
    id: 2,
    label: '本地配置',
    autoUpdateDuration: Duration.zero,
    autoUpdate: false,
    order: 1,
  ),
  Profile(
    id: 3,
    label: '自定义配置',
    type: ProfileType.custom,
    autoUpdateDuration: Duration.zero,
    autoUpdate: false,
    order: 2,
  ),
];

Future<MitmQueryPage> sampleHttpPage({
  int? before,
  int? since,
  required int limit,
}) async {
  final matches = [
    for (var i = 8; i > 0; i--)
      if ((before == null || i < before) && (since == null || i > since))
        MitmExchangeSummary(
          id: i,
          start: DateTime.utc(2026, 12, 16, 8, 0, i),
          method: 'GET',
          url: 'https://web$i.example.test/demo',
          host: 'web$i.example.test',
          path: '/demo',
          status: i == 3 ? 404 : 200,
          duration: 42,
          connectionId: i,
        ),
  ];
  return MitmQueryPage(
    capturing: true,
    version: 1,
    oldest: 1,
    held: 8,
    matched: 8,
    since: DateTime.utc(2026, 12, 16, 8),
    exchanges: matches.take(limit).toList(),
    next: limit > 0 && matches.length > limit ? matches[limit - 1].id : null,
  );
}
