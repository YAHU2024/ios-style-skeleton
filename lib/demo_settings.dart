import 'package:prism_ui/prism_ui.dart' show ThemeMode;
import 'enum/enum.dart';
import 'models/models.dart';

Config demoSettings(
  String scene, {
  required bool floating,
  required bool isEmpty,
}) => Config(
  patchClashConfig: scene == 'records'
      ? defaultClashConfig.copyWith(
          mitm: const Mitm(
            enable: true,
            capture: true,
            hostname: ['example.test'],
          ),
        )
      : defaultClashConfig,
  tailscale: Tailscale(enable: scene == 'devices'),
  currentProfileId: isEmpty ? null : 1,
  appSettingProps: AppSettingProps(
    locale: 'zh',
    openLogs: true,
    developerMode: scene == 'developer',
    floatingNavigationBar: floating,
  ),
  themeProps: const ThemeProps(
    themeMode: ThemeMode.light,
    liquidGlass: LiquidGlassMode.standard,
  ),
  proxiesStyleProps: ProxiesStyleProps(
    type: scene == 'many' ? ProxiesType.tab : ProxiesType.list,
  ),
);
