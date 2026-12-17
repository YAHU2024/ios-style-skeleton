# 从页面找到实现

完整宿主保留 fl_clash 包名。[入口](../../lib/main.dart)初始化 Rust 编辑器并限制示例网络和文件操作，[启动](../../lib/bootstrap.dart)、[样例数据](../../lib/samples.dart)、[本地后端](../../lib/core/sample_backend.dart)负责演示状态。保持离线样例的边界。接入真实业务前确认数据来源、持久化、错误和恢复约定。

|从哪里找|职责与复用方式|
|---|---|
|[本地化](../../arb) → [工具页](../../lib/views/tools.dart) → [进阶配置](../../lib/views/config/advanced.dart)|查可见文案对应的键，沿父入口找到目标页面和路由。多级设置沿用整行进入和原位返回|
|[业务状态](../../lib/providers) 与 [模型](../../lib/models) → [设置适配](../../lib/widgets/config_item.dart)|定位旧值、默认值、校验及回调。显示文案与存储值分开|
|[页面容器](../../lib/ui/scaffold/scaffold.dart)、[列表行](../../lib/ui/list_item.dart)、[弹层](../../lib/common/dialog.dart)|在页面组合现有标题、分组、按钮和路由，复用父容器对安全区、导航及手势的处理|
|[Prism](../../plugins/prism_ui/lib) 与 [主题装配](../../lib/application.dart)|视觉令牌、弹簧、手势及材质在共享层维护。只改一个页面时先检查现有参数|
|[状态尾件](../../packages/status_trailing/lib/status_trailing.dart) → [阅读示例](../../example/lib/main.dart)|跨宿主复用范例。保留 packages/status_trailing 和 plugins/prism_ui 的相对路径、来源及许可|

## 接新业务的顺序

1. 确认真实入口和返回位置。用[组合手册](../design/RECIPES.md)匹配浏览、编辑、选择或批处理。
2. 从业务层传展示值与回调，先处理成功、空态、失败重试和中断。保留原设置键及返回语义。测试中的 launch 与样例初始化只供测试使用。
3. 先在宿主组合。多个调用点确有相同交互时再抽取，检查另一个调用点。完整宿主仍依赖 Riverpod、本地化、原生编辑器等，独立阅读示例只覆盖已抽出的部件。
4. 运行[相应回归](TESTING.md)，同步规范。插件与字体的复用边界见[来源记录](../../SOURCES.md)。
