import 'dart:async';
import 'package:fl_clash/bootstrap.dart' show seedProfiles;
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'reference_test.dart' show frames, launch;
import 'parents_test.dart' show word, press, back;

// C3 设计规范的可运行示例。仅在测试宿主中展示，实际业务从本地化资源读取文案。
enum DigestPeriod {
  day('每天'),
  week('每周');

  const DigestPeriod(this.label);
  final String label;
}

class ReadingSettings extends StatelessWidget {
  const ReadingSettings({
    super.key,
    required this.enabled,
    required this.period,
    required this.onEnabled,
    required this.onPeriod,
    required this.onReset,
  });

  final bool enabled;
  final DigestPeriod period;
  final ValueChanged<bool> onEnabled;
  final ValueChanged<DigestPeriod> onPeriod;
  final VoidCallback onReset;

  Future<void> _askReset(BuildContext context) async {
    final result = await dialogs.showMessage(
      context: context,
      title: '恢复默认设置？',
      message: const TextSpan(text: '将关闭阅读摘要，并把发送频率改为每天。'),
      confirmText: '恢复默认',
      destructive: true,
    );
    if (!context.mounted || result != true) return;
    onReset();
  }

  @override
  Widget build(BuildContext context) => BaseScaffold(
    title: '阅读设置',
    body: ListView(
      padding: context.listInsets.page(
        top: context.sectionsTopPadding,
        bottom: 16 + context.bottomInset,
      ),
      children: [
        generateSection(
          title: '摘要',
          items: [
            ListItem.toggle(
              title: const Text('阅读摘要'),
              value: enabled,
              onChanged: onEnabled,
            ),
            if (enabled)
              ListItem<DigestPeriod>.options(
                title: const Text('发送频率'),
                options: DigestPeriod.values,
                value: period,
                textBuilder: (value) => value.label,
                onChanged: onPeriod,
              ),
            ListItem.open(
              title: const Text('摘要说明'),
              widget: const DigestInfo(),
            ),
          ],
          footer: '关闭后保留上次选择的频率。',
        ),
        generateSection(
          items: [
            ListItem(
              title: Text(
                '恢复默认设置',
                style: TextStyle(color: context.colorScheme.error),
              ),
              onTap: () => _askReset(context),
            ),
          ],
        ),
      ],
    ),
  );
}

class DigestInfo extends StatelessWidget {
  const DigestInfo({super.key});
  @override
  Widget build(BuildContext context) => BaseScaffold(
    title: '摘要说明',
    body: ListView(
      padding: context.listInsets.page(
        top: context.sectionsTopPadding,
        bottom: 16 + context.bottomInset,
      ),
      children: [
        generateSection(
          items: [
            const ListItem(title: Text('摘要内容'), subtitle: Text('汇总这段时间读过的文章。')),
          ],
        ),
      ],
    ),
  );
}

void main() {
  setUpAll(seedProfiles);
  testWidgets('阅读设置保留频率，详情返回和取消重置均不写入', (tester) async {
    await launch(tester);
    var enabled = false;
    var period = DigestPeriod.day;
    var resets = 0;
    final page = StatefulBuilder(
      builder: (context, update) => ReadingSettings(
        enabled: enabled,
        period: period,
        onEnabled: (v) => update(() => enabled = v),
        onPeriod: (v) => update(() => period = v),
        onReset: () => update(() {
          resets++;
          enabled = false;
          period = DigestPeriod.day;
        }),
      ),
    );
    unawaited(
      BaseNavigator.push<void>(globalState.navigatorKey.currentContext!, page),
    );
    await frames(tester, 800);
    expect(word('发送频率'), findsNothing);
    await press(tester, word('阅读摘要'));
    await press(tester, word('发送频率'));
    await press(tester, word('每周'));
    expect(period, DigestPeriod.week);
    await press(tester, word('阅读摘要'));
    expect(word('发送频率'), findsNothing);
    await press(tester, word('阅读摘要'));
    expect(period, DigestPeriod.week);
    await press(tester, word('摘要说明'));
    expect(word('摘要内容'), findsWidgets);
    await back(tester);
    await press(tester, word('恢复默认设置'));
    await back(tester);
    expect(resets, 0);
    expect(period, DigestPeriod.week);
    await press(tester, word('恢复默认设置'));
    await press(tester, word('恢复默认'));
    expect(resets, 1);
    expect(enabled, isFalse);
    expect(period, DigestPeriod.day);
    await tester.pumpWidget(const SizedBox());
  });
}
