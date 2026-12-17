import 'package:status_trailing/status_trailing.dart';
import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/resource_demo.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ResourcesView extends ConsumerStatefulWidget {
  const ResourcesView({super.key});

  @override
  ConsumerState<ResourcesView> createState() => _ResourcesViewState();
}

class _ResourcesViewState extends ConsumerState<ResourcesView> {
  ResourceCatalog? _resources;
  var _fileInfos = const <String, FileInfo?>{};

  @override
  void initState() {
    super.initState();
    ref.listenManual(resourceCatalogProvider, (_, _) => unawaited(_load()));
    unawaited(_load());
  }

  Future<void> _load() async {
    final catalog = ref.read(resourceCatalogProvider);
    final infos = await Future.value(
      ref.read(resourceUpdatesProvider.notifier).files,
    );
    if (!mounted || catalog != ref.read(resourceCatalogProvider)) return;
    setState(() {
      _resources = catalog;
      _fileInfos = infos;
    });
  }

  Future<void> _updateAll() async {
    final failures = await ref
        .read(resourceUpdatesProvider.notifier)
        .updateAll();
    if (mounted) dialogs.showFailures(failures);
  }

  Future<void> _updateInterval() async {
    final appLocalizations = context.appLocalizations;
    final updateInterval = ref.read(resourceSettingsProvider).hours;
    final value = await dialogs.showCommonDialog<String>(
      child: InputDialog(
        title: appLocalizations.resourceUpdateInterval,
        value: updateInterval.toString(),
        suffixText: appLocalizations.hours,
        keyboardType: TextInputType.number,
        inputFormatters: TextInputLimits.digitsOnly(
          TextInputLimits.geoUpdateInterval,
        ),
        validator: (value) {
          if (value == null || value.isEmpty) {
            return appLocalizations.emptyTip(
              appLocalizations.resourceUpdateInterval,
            );
          }
          final interval = int.tryParse(value);
          if (interval == null) {
            return appLocalizations.numberTip(
              appLocalizations.resourceUpdateInterval,
            );
          }
          if (interval <= 0) {
            return appLocalizations.resourceUpdateIntervalTip;
          }
          return null;
        },
      ),
    );
    final interval = int.tryParse(value ?? '');
    if (interval == null || interval <= 0 || !mounted) {
      return;
    }
    ref.read(resourceSettingsProvider.notifier).setHours(interval);
  }

  void _updateAutoUpdate(bool value) {
    ref.read(resourceSettingsProvider.notifier).setEnabled(value);
  }

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    final autoUpdate = ref.watch(
      resourceSettingsProvider.select((state) => state.enabled),
    );
    final updateInterval = ref.watch(
      resourceSettingsProvider.select((state) => state.hours),
    );
    final resources = _resources;
    final (:iconSets, :ruleProviders, :scripts, :modules) =
        resources ?? emptyCatalog;
    final resourceKeys = [
      for (final geoResource in GeoResource.values) geoResource.updatingKey,
      for (final iconSet in iconSets) iconSet.updatingKey,
      for (final provider in ruleProviders) provider.updatingKey,
      for (final script in scripts) script.updatingKey,
      for (final module in modules) module.updatingKey,
    ];
    final isUpdating = ref.watch(
      resourceUpdatesProvider.select((keys) => resourceKeys.any(keys.contains)),
    );

    return Scaffold(
      title: appLocalizations.resources,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.sync,
          tooltip: appLocalizations.update,
          isLoading: isUpdating,
          onPressed: _updateAll,
        ),
      ],
      body: NullStatusSwitcher(
        isLoading: resources == null,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: context.listInsets.page().copyWith(
                top: context.sectionsTopPadding,
                bottom: 16 + context.bottomInset,
              ),
              sliver: SliverMainAxisGroup(
                slivers: [
                  SliverToBoxAdapter(
                    child: generateSection(
                      items: [
                        ListItem.toggle(
                          title: Text(appLocalizations.autoUpdate),
                          value: autoUpdate,
                          onChanged: _updateAutoUpdate,
                        ),
                        if (autoUpdate)
                          ListItem(
                            title: Text(
                              appLocalizations.resourceUpdateInterval,
                            ),
                            subtitle: Text(
                              '$updateInterval ${appLocalizations.hours}',
                            ),
                            onTap: _updateInterval,
                          ),
                      ],
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: generateSection(
                      title: appLocalizations.geoResources,
                      items: [
                        for (final geoResource in GeoResource.values)
                          _GeoResourceItem(geoResource, preloaded: _fileInfos),
                      ],
                    ),
                  ),
                  generateSliverSection(
                    title: appLocalizations.iconSets,
                    items: iconSets,
                    itemBuilder: (iconSet) =>
                        _IconSetItem(iconSet, key: ValueKey(iconSet.id)),
                  ),
                  generateSliverSection(
                    title: appLocalizations.ruleProviders,
                    items: ruleProviders,
                    itemBuilder: (provider) => _RuleProviderItem(
                      provider,
                      preloaded: _fileInfos,
                      key: ValueKey(provider.id),
                    ),
                  ),
                  generateSliverSection(
                    title: appLocalizations.script,
                    items: scripts,
                    itemBuilder: (script) => _ScriptItem(
                      script,
                      preloaded: _fileInfos,
                      key: ValueKey(script.id),
                    ),
                  ),
                  generateSliverSection(
                    title: appLocalizations.mitmModules,
                    items: modules,
                    itemBuilder: (module) =>
                        _ModuleItem(module, key: ValueKey(module.id)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResourceItem extends StatelessWidget {
  final String title;
  final String? url;
  final String? chip;
  final DateTime? lastUpdateTime;
  final bool pending;
  final bool isUpdating;
  final Future<void> Function() onSync;
  final VoidCallback? onEdit;

  const _ResourceItem({
    required this.title,
    required this.url,
    required this.chip,
    required this.lastUpdateTime,
    this.pending = false,
    required this.isUpdating,
    required this.onSync,
    this.onEdit,
  });

  Future<void> _copyLink(BuildContext context, String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (context.mounted) {
      dialogs.showBanner(
        context.appLocalizations.copySuccess,
        level: BannerLevel.success,
      );
    }
  }

  List<PopupMenuItem> _menuItems(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    final url = this.url;
    return [
      if (!isUpdating)
        PopupMenuItem(
          glyph: AppGlyphs.sync,
          label: appLocalizations.sync,
          onPressed: () {
            globalState.safeRun<void>(onSync, title: title, silence: false);
          },
        ),
      if (onEdit != null)
        PopupMenuItem(
          glyph: AppGlyphs.edit,
          label: appLocalizations.edit,
          onPressed: onEdit,
        ),
      if (url != null)
        PopupMenuItem(
          glyph: AppGlyphs.copy,
          label: appLocalizations.copyLink,
          onPressed: () {
            _copyLink(context, url);
          },
        ),
    ];
  }

  Widget _buildTrailing(BuildContext context) {
    final chip = this.chip;
    final colorScheme = context.colorScheme;
    return StatusTrailing(
      busy: isUpdating,
      child: chip == null
          ? const SizedBox.shrink()
          : TonalChip(
              key: const ValueKey('chip'),
              label: chip,
              color: context.raisedSurfaceLevel.colorOf(colorScheme),
              foregroundColor: colorScheme.onSurfaceVariant,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final subtitleStyle = context.listCaptionStyle;
    return ContextMenuRegion(
      menuItems: _menuItems(context),
      child: DecorationListItem(
        onPressed: onEdit,
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: lastUpdateTime != null || pending
            ? LastUpdateTimeText(
                lastUpdateDate: lastUpdateTime,
                style: subtitleStyle,
              )
            : Text(context.appLocalizations.unknown, style: subtitleStyle),
        trailing: _buildTrailing(context),
      ),
    );
  }
}

/// An update can rewrite the file without changing [source], so the file is
/// read again once [updatingKey] settles.
class _FileInfoBuilder extends ConsumerStatefulWidget {
  final Object source;
  final String updatingKey;
  final Map<String, FileInfo?> preloaded;
  final Future<FileInfo?> Function() load;
  final Widget Function(BuildContext context, FileInfo? fileInfo, bool pending)
  builder;

  const _FileInfoBuilder({
    required this.source,
    required this.updatingKey,
    required this.preloaded,
    required this.load,
    required this.builder,
  });

  @override
  ConsumerState<_FileInfoBuilder> createState() => _FileInfoBuilderState();
}

class _FileInfoBuilderState extends ConsumerState<_FileInfoBuilder> {
  Future<FileInfo?>? _fileInfoFuture;

  @override
  void initState() {
    super.initState();
    if (!widget.preloaded.containsKey(widget.updatingKey)) {
      _fileInfoFuture = widget.load();
    }
  }

  @override
  void didUpdateWidget(covariant _FileInfoBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source) {
      _fileInfoFuture = widget.load();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(resourceBusyProvider(widget.updatingKey), (previous, next) {
      if (previous == true && !next) {
        setState(() {
          _fileInfoFuture = widget.load();
        });
      }
    });
    return FutureBuilder<FileInfo?>(
      future: _fileInfoFuture,
      initialData: widget.preloaded[widget.updatingKey],
      builder: (context, snapshot) => widget.builder(
        context,
        snapshot.data,
        _fileInfoFuture != null &&
            snapshot.connectionState != ConnectionState.done &&
            !snapshot.hasData,
      ),
    );
  }
}

class _GeoResourceItem extends ConsumerWidget {
  final GeoResource type;
  final Map<String, FileInfo?> preloaded;

  const _GeoResourceItem(this.type, {required this.preloaded});

  Future<void> _updateUrl(
    BuildContext context,
    WidgetRef ref,
    String url,
  ) async {
    final newUrl = await dialogs.showCommonDialog<String>(
      child: UpdateGeoUrlFormDialog(
        title: type.name,
        url: url,
        defaultValue: defaultGeoXUrl[type],
      ),
    );
    if (newUrl != null && newUrl != url && context.mounted) {
      try {
        ref.read(resourceSettingsProvider.notifier).setUrl(type, newUrl);
      } catch (e) {
        unawaited(
          dialogs.showAlert(
            title: type.name,
            message: TextSpan(text: e.toString()),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isUpdating = ref.watch(resourceBusyProvider(type.updatingKey));
    final url = ref.watch(
      resourceSettingsProvider.select((state) => state.urls[type]),
    );
    return _FileInfoBuilder(
      source: type,
      updatingKey: type.updatingKey,
      preloaded: preloaded,
      load: () async =>
          ref.read(resourceUpdatesProvider.notifier).files[type.updatingKey],
      builder: (context, fileInfo, pending) => _ResourceItem(
        title: type.name,
        url: url,
        chip: fileInfo?.size.traffic.show,
        lastUpdateTime: fileInfo?.lastModified,
        pending: pending,
        isUpdating: isUpdating,
        onSync: () async {
          final updated = await ref
              .read(resourceUpdatesProvider.notifier)
              .sync(type.updatingKey);
          if (updated && context.mounted) {
            dialogs.showBanner(context.appLocalizations.geoUpdated(type.name));
          }
        },
        onEdit: url == null ? null : () => _updateUrl(context, ref, url),
      ),
    );
  }
}

class _IconSetItem extends ConsumerWidget {
  final IconSet iconSet;

  const _IconSetItem(this.iconSet, {super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _ResourceItem(
      title: iconSet.name,
      url: iconSet.url,
      chip: iconSet.icons.length.compact,
      lastUpdateTime:
          ref
              .watch(resourceUpdatesProvider.notifier)
              .completedAt(iconSet.updatingKey) ??
          iconSet.lastUpdateTime,
      isUpdating: ref.watch(resourceBusyProvider(iconSet.updatingKey)),
      onSync: () async {
        await ref
            .read(resourceUpdatesProvider.notifier)
            .sync(iconSet.updatingKey);
      },
    );
  }
}

class _RuleProviderItem extends ConsumerWidget {
  final ClashProvider provider;
  final Map<String, FileInfo?> preloaded;

  const _RuleProviderItem(this.provider, {required this.preloaded, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isUpdating = ref.watch(resourceBusyProvider(provider.updatingKey));
    return _FileInfoBuilder(
      source: provider,
      updatingKey: provider.updatingKey,
      preloaded: preloaded,
      load: () async => ref
          .read(resourceUpdatesProvider.notifier)
          .files[provider.updatingKey],
      builder: (context, fileInfo, pending) => _ResourceItem(
        title: provider.label,
        url: provider.url,
        chip: fileInfo?.size.traffic.show,
        lastUpdateTime: fileInfo?.lastModified,
        pending: pending,
        isUpdating: isUpdating,
        onSync: () async {
          await ref
              .read(resourceUpdatesProvider.notifier)
              .sync(provider.updatingKey);
        },
      ),
    );
  }
}

class _ScriptItem extends ConsumerWidget {
  final Script script;
  final Map<String, FileInfo?> preloaded;

  const _ScriptItem(this.script, {required this.preloaded, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isUpdating = ref.watch(resourceBusyProvider(script.updatingKey));
    return _FileInfoBuilder(
      source: script,
      updatingKey: script.updatingKey,
      preloaded: preloaded,
      load: () async =>
          ref.read(resourceUpdatesProvider.notifier).files[script.updatingKey],
      builder: (context, fileInfo, _) => _ResourceItem(
        title: script.label,
        url: script.url,
        chip: fileInfo?.size.traffic.show,
        lastUpdateTime:
            ref
                .watch(resourceUpdatesProvider.notifier)
                .completedAt(script.updatingKey) ??
            script.lastUpdateTime,
        isUpdating: isUpdating,
        onSync: () async {
          await ref
              .read(resourceUpdatesProvider.notifier)
              .sync(script.updatingKey);
        },
      ),
    );
  }
}

class _ModuleItem extends ConsumerWidget {
  final MitmModule module;

  const _ModuleItem(this.module, {super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _ResourceItem(
      title: module.name,
      url: module.url,
      chip: null,
      lastUpdateTime:
          ref
              .watch(resourceUpdatesProvider.notifier)
              .completedAt(module.updatingKey) ??
          module.lastUpdateTime,
      isUpdating: ref.watch(resourceBusyProvider(module.updatingKey)),
      onSync: () async {
        await ref
            .read(resourceUpdatesProvider.notifier)
            .sync(module.updatingKey);
      },
    );
  }
}

class UpdateGeoUrlFormDialog extends StatelessWidget {
  final String title;
  final String url;
  final String? defaultValue;

  const UpdateGeoUrlFormDialog({
    super.key,
    required this.title,
    required this.url,
    this.defaultValue,
  });

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    return InputDialog(
      autovalidateMode: AutovalidateMode.onUserInteraction,
      title: title,
      value: url,
      resetValue: defaultValue,
      keyboardType: TextInputType.url,
      inputFormatters: TextInputLimits.limit(TextInputLimits.url),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return appLocalizations.emptyTip('').trim();
        }
        if (!value.isUrl) {
          return appLocalizations.urlTip('').trim();
        }
        return null;
      },
    );
  }
}
