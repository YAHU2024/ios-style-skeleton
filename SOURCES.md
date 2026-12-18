# 来源与改动记录

本仓库是基于 FlClash 的独立修改版，整体按 [GNU GPL v3](LICENSE) 分发。保留文件头、插件许可与第三方声明。详见[改动声明](NOTICE.md)和[第三方清单](THIRD_PARTY_NOTICES.md)。

|来源|锁定版本与证据|用途|
|---|---|---|
|[FlClash](https://github.com/concord-net/FlClash/tree/dc3f620159197a3bfeb99f6d70185266d314de42)|dc3f620159197a3bfeb99f6d70185266d314de42 · [上游许可说明](https://github.com/concord-net/FlClash/blob/dc3f620159197a3bfeb99f6d70185266d314de42/README.md#license)|经离线参考宿主派生的页面、模型、测试、工具和插件|
|[Prism UI](https://github.com/chen08209/prism_ui/tree/be311026e8951345a39a9152559aa924fd9dc021)|be311026e8951345a39a9152559aa924fd9dc021 · 上游 gitlink · [GPL](plugins/prism_ui/LICENSE) · [NOTICE](plugins/prism_ui/NOTICE)|主题、控件、动效、着色器和页面容器|
|[code_forge](plugins/code_forge/LICENSE)|10.14.0 派生版 · MIT · [编辑器文件头](plugins/rust_api/rust/src/editor/mod.rs)|Dart 与 Rust 编辑器|
|[dynamic_color](plugins/dynamic_color/LICENSE)|随 FlClash 引入 · Apache 2.0|系统配色|
|[JetBrains Mono](OFL.txt)|Regular 2.304 · SIL OFL 1.1|编辑器等宽字体|

## 许可依据和边界

- [rust_api](plugins/rust_api/LICENSE)、[setup](plugins/setup) 与 setup_hooks 是 FlClash 源码树内的组件。上游 [rust_api 许可文件](https://github.com/concord-net/FlClash/blob/dc3f620159197a3bfeb99f6d70185266d314de42/plugins/rust_api/LICENSE) 仅有占位文字。此处依据 FlClash 根许可随整体分发，未确认独立授权。编辑器的 MIT 部分另行保留。独立抽发插件前需向上游核实。
- [组件许可汇编](licenses/Components.txt)收录 Dart QR、Flutter、Prism 所引代码及编辑器等文件的许可。另见 [Rust 依赖声明](licenses/Rust.txt)。[主应用锁文件](pubspec.lock)、[示例锁文件](example/pubspec.lock)和 [Cargo 锁文件](plugins/rust_api/rust/Cargo.lock)记录依赖。构建时禁用 setup 的内核构建。Concord 的历史接口名不代表 APK 集成了该内核。
- 代理、更新与桌面适配仍有上游协议名、服务标识和兼容常量。Dart 包名保留 fl_clash，服务检查沿用原始 id，在界面中以 Demo A 至 M 展示。离线入口使用样例后端，更新与外链为演示流程。
- 工程自制的三格面板图标、主应用与阅读示例启动图标和桌面托盘图随整体分发。图册使用离线样例的历史验收截图，见[图片来源与裁切说明](docs/design/images/README.md)。早期 MIT 试验工程及未裁切证据保存在独立的[本地历史档案](docs/history/README.md)。

## 2026-12-18 · 主应用

- [请求筛选行](lib/features/connection/connection_filter_row.dart)和[自定义颜色](lib/views/theme_color.dart)的添加按钮接入弹性按压。
- 从 [FlClash 代理分组栏](lib/views/proxies/group_tabs.dart)提取[共享标签栏](lib/widgets/overflow_tabs.dart)，在首次布局时判断菜单占位，绘制时按滚动位置处理边缘渐隐。

## 2026-12-17 至 2026-12-18 · Prism UI

- [sheet.dart](plugins/prism_ui/lib/sheet.dart) 统一移动端抽屉顶部圆角，保留底部圆角适配规则。
- [sheet_navigator.dart](plugins/prism_ui/lib/sheet_navigator.dart) 在抽屉开合时保护共享顶栏操作的淡变，保留仅切换高度档位时的快照判断。
- [navigation_dock.dart](plugins/prism_ui/lib/navigation_dock.dart) 和 [sheet_navigator.dart](plugins/prism_ui/lib/sheet_navigator.dart) 按路由记录尚未复位的弹性按压，随 TickerMode 暂停和恢复快照保护。[page_transition.dart](plugins/prism_ui/lib/page_transition.dart)、[open_container.dart](plugins/prism_ui/lib/open_container.dart) 和 [navigator.dart](plugins/prism_ui/lib/navigator.dart) 在预返回和表单转场时保留按钮反馈，复位后恢复快照判断。
- [popup.dart](plugins/prism_ui/lib/popup.dart) 修正浮动抽屉缩放后的菜单锚点，让按钮准确归位。彩色胶囊菜单开合时连续渐变，关闭玻璃时由同一轮廓绘制背景和阴影，消除叠层。

## 2026-12-17 · 初始版本

- H1 以离线参考宿主为基础，调整 Android 标识、名称、版本及启动参数。提取资源、配置行共用的 [StatusTrailing](packages/status_trailing/lib/status_trailing.dart)，加入独立阅读示例和回归测试。
- H2 调整用量、请求、主题、按需、网络、资源配置与测试。对 Prism 的 [popup.dart](plugins/prism_ui/lib/popup.dart) 做零时长直接展示文本的修改。
- H3 修改订阅、外部资源、脚本、配置预览、导入、模块和组网，沿用原生编辑器与 Prism 交互。
- H4 对备份、应用清单、外链、质量查询等使用离线样例，调整仪表盘、清除、工具入口与测试。移除扫码、选择文件和图片、URL 启动及 drift_flutter 插件。整理设计规范、文档和测试。
- 首次提交前替换旧图标、头像、服务图形与托盘资源，更新七种语言的产品文案和声明。关于页提供离线来源与许可入口。移除 Twemoji.Mozilla 和 Geo 数据库，改用平台表情字体与已有样例后端。保留五击开发者入口。
