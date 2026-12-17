import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/dashboard/widgets/live_status.dart';
import 'package:fl_clash/views/dashboard/widgets/live_status_builtin.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AboutView extends ConsumerWidget {
  const AboutView({super.key});

  Future<void> _checkUpdate(BuildContext context, WidgetRef ref) async {
    final outcome = await ref
        .read(updateActionProvider.notifier)
        .checkUpdate(user: true);
    if (outcome == UpdateCheckOutcome.downloading && context.mounted) {
      showLiveStatus(context, watchUpdateStatuses);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final isLoading = ref.watch(
      appUpdateStateProvider.select((state) => state is UpdateChecking),
    );
    final filledPrefixIcons = ListLeadingStyle.maybeOf(context)?.toneOf != null;
    final badgeRowHeight = filledPrefixIcons
        ? null
        : MeasureScope.of(
            context,
          ).listTwoLineRowHeight(ListTextScope.of(context));

    Widget buildLeading(Glyph glyph) {
      if (filledPrefixIcons) return GlyphIcon(glyph);
      return Builder(
        builder: (context) {
          final colorScheme = context.colorScheme;
          return DecoratedBox(
            decoration: ShapeDecoration(
              color: context.raisedSurfaceLevel.colorOf(colorScheme),
              shape: AppShape.md,
            ),
            child: SizedBox.square(
              dimension: 40,
              child: Center(
                child: GlyphIcon(
                  glyph,
                  size: 20,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          );
        },
      );
    }

    return Scaffold(
      isLoading: isLoading,
      title: appLocalizations.about,
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.contentTopPadding,
          bottom: 32 + context.bottomInset,
        ),
        children: [
          _AboutHero(
            onCheckUpdate: () {
              _checkUpdate(context, ref);
            },
            onEnterDeveloperMode: () {
              ref
                  .read(appSettingProvider.notifier)
                  .update((state) => state.copyWith(developerMode: true));
              dialogs.showBanner(
                appLocalizations.developerModeEnableTip,
                level: BannerLevel.success,
              );
            },
          ),
          const SizedBox(height: 8),
          generateSection(
            title: appLocalizations.update,
            items: [
              ConfigToggleItem(
                leading: buildLeading(AppGlyphs.autoCheckUpdate),
                minHeight: badgeRowHeight,
                title: (l) => l.autoCheckUpdate,
                selector: appSettingProvider.select(
                  (state) => state.autoCheckUpdate,
                ),
                onChanged: (ref, value) => ref
                    .read(appSettingProvider.notifier)
                    .update((state) => state.copyWith(autoCheckUpdate: value)),
              ),
              ConfigOptionsItem<UpdateChannel>(
                leading: buildLeading(AppGlyphs.updateChannel),
                minHeight: badgeRowHeight,
                title: (l) => l.updateChannel,
                options: UpdateChannel.values,
                textBuilder: (channel) => channel.label,
                selector: appSettingProvider.select(
                  (state) => state.updateChannel,
                ),
                onChanged: (ref, value) => ref
                    .read(appSettingProvider.notifier)
                    .update((state) => state.copyWith(updateChannel: value)),
              ),
            ],
          ),
          generateSection(
            title: appLocalizations.disclaimerLicenseTitle,
            items: [
              ListItem.open(
                leading: buildLeading(AppGlyphs.info),
                title: Text(appLocalizations.sourcesAndNotices),
                widget: const _NoticesView(),
              ),
              ListItem.open(
                leading: buildLeading(AppGlyphs.code),
                title: const Text('GNU GPL v3'),
                widget: const _LicenseText(
                  title: 'GNU GPL v3',
                  asset: 'LICENSE',
                ),
              ),
              ListItem.open(
                leading: buildLeading(AppGlyphs.layers),
                title: const Text('JetBrains Mono · OFL 1.1'),
                widget: const _LicenseText(title: 'OFL 1.1', asset: 'OFL.txt'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AboutHero extends StatelessWidget {
  final VoidCallback onCheckUpdate;
  final VoidCallback onEnterDeveloperMode;

  const _AboutHero({
    required this.onCheckUpdate,
    required this.onEnterDeveloperMode,
  });

  static const _logoSize = 96.0;
  static const _logoInset = 14.0;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final appLocalizations = context.appLocalizations;
    return Padding(
      padding: context.listInsets.page(top: infoSectionSpacing),
      child: Column(
        children: [
          _DeveloperModeDetector(
            onEnterDeveloperMode: onEnterDeveloperMode,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: context.raisedSurfaceLevel.colorOf(colorScheme),
                shape: AppShape.all(AppCorner.fit(_logoSize)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(_logoInset),
                child: Image.asset(
                  'assets/images/panels.png',
                  width: _logoSize - _logoInset * 2,
                  height: _logoSize - _logoInset * 2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            appName,
            style: AppTextStyle.title2.of(context, emphasized: true),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              _Pill(
                label: installedVersionLabel(globalState.packageInfo.version),
                color: colorScheme.primary,
                foregroundColor: colorScheme.onPrimary,
              ),
              _Pill(
                label: 'GPL-3.0',
                color: context.raisedSurfaceLevel.colorOf(colorScheme),
                foregroundColor: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
          const SizedBox(height: 16),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Text(
              appLocalizations.desc,
              textAlign: TextAlign.center,
              style: AppTextStyle.subheadline
                  .of(context)
                  .copyWith(color: colorScheme.onSurfaceVariant, height: 1.5),
            ),
          ),
          const SizedBox(height: 20),
          TonalButton(
            size: TonalButtonSize.bar,
            glyph: AppGlyphs.sync,
            label: appLocalizations.checkUpdate,
            onPressed: onCheckUpdate,
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final Color color;
  final Color foregroundColor;

  const _Pill({
    required this.label,
    required this.color,
    required this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: ShapeDecoration(color: color, shape: AppShape.full),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Text(
          label,
          style: AppTextStyle.caption1
              .of(context, emphasized: true)
              .copyWith(color: foregroundColor),
        ),
      ),
    );
  }
}

class _DeveloperModeDetector extends StatefulWidget {
  final Widget child;
  final VoidCallback onEnterDeveloperMode;

  const _DeveloperModeDetector({
    required this.child,
    required this.onEnterDeveloperMode,
  });

  @override
  State<_DeveloperModeDetector> createState() => _DeveloperModeDetectorState();
}

class _DeveloperModeDetectorState extends State<_DeveloperModeDetector> {
  int _counter = 0;
  Timer? _timer;

  void _handleTap() {
    _counter++;
    if (_counter >= 5) {
      widget.onEnterDeveloperMode();
      _resetCounter();
    } else {
      _timer?.cancel();
      _timer = Timer(const Duration(seconds: 1), _resetCounter);
    }
  }

  void _resetCounter() {
    _counter = 0;
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(onTap: _handleTap, child: widget.child);
  }
}

class _NoticesView extends StatelessWidget {
  const _NoticesView();

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    return Scaffold(
      title: l.sourcesAndNotices,
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.contentTopPadding,
          bottom: 32 + context.bottomInset,
        ),
        children: [
          generateSection(
            title: 'UI Skeleton · GPL-3.0',
            items: [
              for (final (title, asset) in const [
                ('FlClash · Prism UI', 'NOTICE.md'),
                ('Third-party notices', 'THIRD_PARTY_NOTICES.md'),
                ('Prism UI · NOTICE', 'plugins/prism_ui/NOTICE'),
                ('MIT · BSD · Apache 2.0', 'licenses/Components.txt'),
                ('Rust · Android ARM64', 'licenses/Rust.txt'),
              ])
                ListItem.open(
                  title: Text(title),
                  widget: _LicenseText(title: title, asset: asset),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LicenseText extends StatefulWidget {
  const _LicenseText({required this.title, required this.asset});
  final String title;
  final String asset;

  @override
  State<_LicenseText> createState() => _LicenseTextState();
}

class _LicenseTextState extends State<_LicenseText> {
  late final _lines = rootBundle
      .loadString(widget.asset)
      .then((text) => text.trim().split(RegExp(r'\r?\n\r?\n')));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      title: widget.title,
      body: FutureBuilder<List<String>>(
        future: _lines,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(context.appLocalizations.serviceFailed));
          }
          final paragraphs = snapshot.data ?? const <String>[];
          return ListView.builder(
            padding: context.listInsets.page().copyWith(
              top: context.contentTopPadding + 16,
              bottom: 32 + context.bottomInset,
            ),
            itemCount: paragraphs.length,
            itemBuilder: (context, i) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                paragraphs[i],
                style: AppTextStyle.subheadline.of(context),
              ),
            ),
          );
        },
      ),
    );
  }
}
