import 'dart:convert';
import 'package:fl_clash/views/config/tun.dart';
import 'package:fl_clash/views/config/sniffer.dart';
import 'package:fl_clash/views/config/ntp.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:code_forge/code_forge.dart';
import 'parents_test.dart' show press, word, back, loadedEditor;
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderContainer;
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/bootstrap.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/samples.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'plugins/code_forge/support.dart' show initEditorNative, settle;
import 'reference_test.dart' show launch, frames;

void main() {
  setUpAll(initEditorNative);
  setUpAll(seedProfiles);
  loadAppLocalizations(const Locale('zh'));
  testWidgets(
    '11 F01 F03 parent save cancels stale refresh and isolates drafts',
    (t) async {
      final c = await launch(t);
      final a = c.read(profilesActionProvider.notifier);
      final p = sampleProfiles.first;
      final pending = a.updateProfile(p);
      await a.saveContent(p, utf8.encode('# 修改'));
      expect(c.read(updatingKeysProvider), isNot(contains(p.updatingKey)));
      await frames(t, 600);
      await pending;
      expect(c.read(currentProfileProvider)?.lastUpdateDate, p.lastUpdateDate);
      expect(
        await c.read(setupActionProvider.notifier).getProfileWithId(1),
        '# 修改',
      );
      expect(await a.validateConfigWithData(utf8.encode('  ')), isNotNull);
      final other = ProviderContainer();
      expect(other.read(documentsProvider).profile(1), sampleText);
      other.dispose();
      await t.pumpWidget(const SizedBox());
    },
  );
  testWidgets('12 P03 cancelled sideload preserves last saved content', (
    t,
  ) async {
    final c = await launch(t, scene: 'many');
    final a = c.read(proxiesActionProvider.notifier);
    final p = c.read(providersProvider).single;
    final old = a.sideLoadExternalProvider(p, 'saved', showLoading: true);
    await frames(t, 450);
    await old;
    final pending = a.sideLoadExternalProvider(p, 'draft', showLoading: true);
    c.read(updatingKeysProvider.notifier).stopKeys([p.updatingKey]);
    await frames(t, 450);
    await pending;
    expect(c.read(documentsProvider).external[providerPath], 'saved');
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('13 S07 X01 dismiss exit keeps editing, discard and reopen', (
    t,
  ) async {
    final c = await launch(t);
    final l = currentAppLocalizations;
    await press(t, word(l.tools));
    await press(t, word(l.advancedConfig));
    await press(t, word(l.script));
    await press(t, word('本地示例'));
    await settle(t);
    final editor = await loadedEditor(t);
    editor.controller.insertAtCurrentCursor('// draft\n');
    await frames(t, 500);
    await back(t);
    expect(word(l.saveChanges), findsWidgets);
    await back(t);
    expect(editor.controller.text, contains('draft'));
    expect(editor.controller.readOnly, isFalse);
    await back(t);
    await press(t, word(l.cancel));
    expect(c.read(documentsProvider).scripts, isEmpty);
    await press(t, word('本地示例'));
    await settle(t);
    expect((await loadedEditor(t)).controller.text, isNot(contains('draft')));
    await t.pumpWidget(const SizedBox());
  });
  test('14 F07 S05 import keeps order and rejects unreadable input', () async {
    final c = referenceContainer();
    addTearDown(c.dispose);
    final a = c.read(profilesActionProvider.notifier);
    final sample = await a.readCustomImport(3, utf8.encode(customImportText));
    expect(sample.proxyGroups.single.proxies, ['DIRECT', 'REJECT']);
    expect(sample.rules.last.rawValue, 'MATCH,DIRECT');
    await expectLater(
      a.readCustomImport(3, utf8.encode('rules: [')),
      throwsA(isA<MessageException>()),
    );
  });
  test('15 S09 Windows routing options exclude Linux UID controls', () {
    final windows = appTunOverrideSpec(isLinux: false, isWindows: true);
    expect(windows.values, contains(TunOverrideKey.strictRoute));
    expect(windows.values, isNot(contains(TunOverrideKey.includeUid)));
    expect(
      appTunOverrideSpec(isLinux: true, isWindows: false).values,
      contains(TunOverrideKey.includeUid),
    );
  });
  test(
    '15 S08 S11 removing an override restores inheritance and default values',
    () {
      final ntp = NtpView(3).spec;
      final server = ntp.defaults.copyWith(server: 'sample.invalid');
      final reset = ntp.withoutKeys(
        (model: server, keys: {NtpOverrideKey.server, NtpOverrideKey.port}),
        {NtpOverrideKey.server},
      );
      expect(reset.model, ntp.defaults);
      expect(reset.keys, {NtpOverrideKey.port});
      final sniff = SnifferView(3).spec;
      final restored = sniff.withoutKeys(
        (
          model: sniff.defaults.copyWith(enable: !sniff.defaults.enable),
          keys: {SnifferOverrideKey.enable},
        ),
        {SnifferOverrideKey.enable},
      );
      expect(restored.model, sniff.defaults);
      expect(restored.keys, isEmpty);
    },
  );
  test(
    '16 S18 module rename and attachment stay inside this session',
    () async {
      final c = referenceContainer();
      addTearDown(c.dispose);
      c.listen(mitmModulesProvider, (_, _) {});
      final a = c.read(mitmModulesActionProvider.notifier);
      final m = await a.addFromFile('#!name=离线测试', 'sample.conf');
      final edited = await a.edit(m, '#!name=修改后');
      expect(edited?.name, '修改后');
      await a.attach(edited!, 'sample.txt', [65, 66]);
      final docs = c.read(documentsProvider);
      expect(docs.attachments.values.single, [65, 66]);
      await a.deleteModule(edited);
      expect(docs.attachments, isEmpty);
      expect(docs.modules.containsKey(m.id), isFalse);
    },
  );
  testWidgets('17 S17 S19 offline exit selection resets after switching off', (
    t,
  ) async {
    final c = await launch(t, scene: 'many');
    final s = c.read(tailscaleSettingProvider.notifier);
    c.listen(tailnetStatusProvider, (_, _) {});
    s.update((v) => v.copyWith(enable: true));
    await frames(t, 500);
    final peer = c.read(tailnetStatusProvider).current!.peers.first;
    final exit = c.read(tailnetExitProvider.notifier);
    final pending = exit.select(peer);
    await frames(t, 500);
    await pending;
    expect(c.read(tailnetStatusProvider).current?.exitNode, peer.id);
    final off = exit.select(null);
    s.update((v) => v.copyWith(enable: false, exitNode: ''));
    await frames(t, 500);
    await off;
    expect(c.read(tailnetStatusProvider).current, isNull);
    expect(c.read(tailnetExitProvider), isNull);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets(
    '17 S19 many opens devices from advanced settings without starting the engine',
    (t) async {
      final c = await launch(t, scene: 'many');
      final l = currentAppLocalizations;
      await press(t, word(l.tools));
      await press(t, word(l.advancedConfig));
      await press(t, word(l.tailscale));
      await press(t, word(l.enableTailscale));
      await frames(t, 650);
      expect(c.read(isStartProvider), isFalse);
      await press(t, word(l.status));
      await press(t, word('示例平板'));
      expect(word('192.0.2.8'), findsWidgets);
      await back(t);
      await back(t);
      expect(word(l.enableTailscale), findsWidgets);
      await t.pumpWidget(const SizedBox());
    },
  );
}
