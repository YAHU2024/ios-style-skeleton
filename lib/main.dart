import 'dart:async';
import 'dart:io';
import 'package:file/memory.dart';

import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rust_api/rust_api.dart';
import 'application.dart';
import 'bootstrap.dart';
import 'common/common.dart';
import 'enum/enum.dart';
import 'pages/error.dart';
import 'providers/providers.dart';
import 'samples.dart';

class Offline extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      throw UnsupportedError('离线示例');
}

final class MemoryIO extends IOOverrides {
  final fs = MemoryFileSystem();
  @override
  File createFile(String path) => fs.file(path);
  @override
  Directory createDirectory(String path) => fs.directory(path);
  @override
  Link createLink(String path) => fs.link(path);
  @override
  Future<Socket> socketConnect(
    dynamic host,
    int port, {
    dynamic sourceAddress,
    int sourcePort = 0,
    Duration? timeout,
  }) async => throw const SocketException('离线示例');
  @override
  Future<ConnectionTask<Socket>> socketStartConnect(
    dynamic host,
    int port, {
    dynamic sourceAddress,
    int sourcePort = 0,
  }) async => throw const SocketException('离线示例');
}

Future<void> main() async {
  ReferenceBinding();
  HttpOverrides.global = Offline();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await RustLib.init();
  IOOverrides.global = MemoryIO();
  await seedProfiles();
  void start() => runApp(
    buildAppRoot(
      referenceContainer(
        floating:
            scenario != 'fixed' &&
            !WidgetsBinding.instance.platformDispatcher.defaultRouteName
                .contains('fixed'),
        empty: scenario == 'empty',
      ),
    ),
  );
  if (scenario == 'failure') {
    runApp(
      InitErrorApp(
        error: '模拟初始化失败',
        stack: StackTrace.empty,
        onClearData: () async => start(),
        onExit: () async => start(),
      ),
    );
  } else {
    start();
  }
}

Widget buildAppRoot(ProviderContainer container, {String scene = scenario}) {
  final view = WidgetsBinding.instance.platformDispatcher.views.firstOrNull;
  if (view != null && view.devicePixelRatio > 0 && !view.physicalSize.isEmpty) {
    container.read(viewSizeProvider.notifier).value =
        view.physicalSize / view.devicePixelRatio;
  }
  return UncontrolledProviderScope(
    container: container,
    child: _Startup(container, scene),
  );
}

class _Startup extends StatefulWidget {
  const _Startup(this.container, this.scene);
  final String scene;
  final ProviderContainer container;
  @override
  State<_Startup> createState() => _StartupState();
}

class _StartupState extends State<_Startup> with WidgetsBindingObserver {
  @override
  void didChangeMetrics() {
    final view = WidgetsBinding.instance.platformDispatcher.views.firstOrNull;
    if (view == null ||
        view.devicePixelRatio <= 0 ||
        view.physicalSize.isEmpty) {
      return;
    }
    widget.container.read(viewSizeProvider.notifier).value =
        view.physicalSize / view.devicePixelRatio;
  }

  Timer? timer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      timer = Timer(
        Duration(milliseconds: widget.scene == 'loading' ? 4500 : 350),
        () {
          if (!mounted) return;
          finishLoading(widget.container, scene: widget.scene);
          unawaited(showSampleEvent(widget.scene));
        },
      );
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    debouncer.cancel(FunctionTag.updateGroups);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const Application();
}

class ReferenceBinding extends WidgetsFlutterBinding {
  @override
  BinaryMessenger createBinaryMessenger() =>
      _Messenger(super.createBinaryMessenger());
}

class _Messenger implements BinaryMessenger {
  _Messenger(this.base);
  final BinaryMessenger base;
  String? clipboard;
  @override
  Future<ByteData?>? send(String channel, ByteData? message) {
    if (channel == 'flutter/platform' && message != null) {
      const codec = JSONMethodCodec();
      final call = codec.decodeMethodCall(message);
      if (call.method.startsWith('Clipboard.')) {
        if (call.method == 'Clipboard.setData') {
          clipboard = (call.arguments as Map)['text'] as String?;
        }
        return Future.value(
          codec.encodeSuccessEnvelope(switch (call.method) {
            'Clipboard.getData' =>
              clipboard == null ? null : {'text': clipboard},
            'Clipboard.hasStrings' => {'value': clipboard?.isNotEmpty ?? false},
            _ => null,
          }),
        );
      }
      if (call.method == 'SystemNavigator.pop') {
        return Future.value(codec.encodeSuccessEnvelope(null));
      }
    }
    if (!channel.startsWith('flutter/')) return Future.value();
    return base.send(channel, message);
  }

  @override
  void setMessageHandler(String channel, MessageHandler? handler) =>
      base.setMessageHandler(channel, handler);
  @override
  Future<void> handlePlatformMessage(
    String channel,
    ByteData? data,
    PlatformMessageResponseCallback? callback,
  ) async {
    ServicesBinding.instance.channelBuffers.push(
      channel,
      data,
      (result) => callback?.call(result),
    );
  }
}
