# 从需求到页面

[选组件](COMPONENTS.md) · [查尺寸](FOUNDATIONS.md) · [查动效](MOTION.md) · [看原图](index.html)

## 把白话变成可开发的约定

Agent 先按[设计工作流程](AGENT_GUIDE.md)查页面和组件。用户说“把下载那个开关改成能选三种”就足以开始定位。例二展示怎样核对旧值语义。只在查完仍有不同业务解释时提出具体问题。

开发时先确定入口与层级，再写清“触发 → 临时状态 → 提交点 → 返回结果”。优先解决会影响数据的歧义，如“关闭”是暂停还是清除、“返回”是否保存草稿。其余外观默认对齐最近的现有页面。页面调整时保留旧设置键、原值、默认值和事件语义，调整文案时将显示名与存储值分开。

## 例一　新增阅读设置

[阅读设置及交互测试](../../test/design_system_test.dart) 可作为工程内页面模板。只使用展示值和回调，交互示范用本地变量代替实际业务。正式接入时从父层读取状态，文案走应用本地化。

|操作|组件|预期结果|
|---|---|---|
|工具增加入口|在 [ToolsView](../../lib/views/tools.dart) 对应业务分组放 ListItem.open|已有下级导航容器接管返回与动效|
|进入阅读设置|BaseScaffold、ListView、generateSection|页面标题、分组标题与页边距随宿主|
|打开摘要|ListItem.toggle|出现频率行，关闭只隐藏该行|
|选择每周|ListItem<DigestPeriod>.options|单选值为枚举，textBuilder 显示中文，关闭再开仍选每周|
|查看摘要说明|ListItem.open|进入下一级，返回后保留原选择|
|恢复默认|dialogs.showMessage|确认重置为关闭和每天，取消或返回保持原值，回调只执行一次|

从仓库根目录按[工具链说明](../engineering/BUILD.md)运行。示例中的 ReadingSettings 与 DigestInfo 可提取到业务目录。测试的 launch、seedProfiles、StatefulBuilder 仅是示范宿主。

~~~powershell
./tool/flutter.ps1 test --no-pub test/design_system_test.dart
~~~

## 例二　把一个开关改成三种选择

“只在无线网络下载”现在要支持“从不、仅无线网络、始终”。先查原开关为 false 究竟表示从不下载还是允许所有网络。确认后再映射旧值。业务层保存枚举或稳定键，显示层按语言生成标签。在原分组内替换一行，保留原页状态、组脚和导航。

~~~dart
ListItem<DownloadPolicy>.options(
  title: Text(labels.downloadPolicy),
  options: DownloadPolicy.values,
  value: policy,
  textBuilder: labelForPolicy,
  onChanged: onPolicyChanged,
)
~~~

这是接线片段，枚举、文案和回调由业务提供。已在用 Riverpod 的配置页可直接选 [ConfigOptionsItem](../../lib/widgets/config_item.dart#L149)，将 selector 限定到单个字段，写入走现有 notifier。试旧值回显、取消、提交后重进、快速重开、切语言及依赖项显隐。单纯调整顺序时只移动分组中的行，保留条件判断和状态所有者。

## 例三　给记录页加筛选、排序和编辑

1. 同页切“收藏 / 全部”参照[请求页](../../lib/views/connection/requests.dart#L522)，稳定标识对应每段的筛选和滚动位置。列表很长时用 [generateSliverSection](../../plugins/prism_ui/lib/list.dart) 或 PrismListView。
2. 排序放进 Scaffold.menuItems。照[代理排序](../../lib/views/proxies/proxies.dart#L207)构造 PopupMenuItem.subItems，checked 来源为当前值，命令在叶子节点执行。锚点或点击外部关闭后，重新打开要反映最新选择。多选才考虑 keepsOpen。
3. 单字段用 ListItem.input。它会把关闭结果传给 onChanged，先判 null，再按业务决定能否为空。多字段参照[端口表单](../../lib/views/config/general/port_form.dart)，用 showFormSheet、[FormPage](../../lib/features/form/form_page.dart)、FormRow 和 FormRowTextField。初始值只读一次，提交时统一校验，saving 防重复。保存失败保留原草稿和字段提示。
4. 退出编辑时 showSaveChanges 的 true 表示尝试保存，成功后才退出。false 明确放弃，null 继续编辑。普通删除确认则仅 true 执行。跨 await 使用 context 前检查 mounted。
5. 刷新时保留可用内容。首次等待可用 NullStatusSwitcher 或 SkeletonText，已空和筛选无结果使用不同提示。按条目标识记录忙碌，使用 [StatusTrailing](../../packages/status_trailing/lib/status_trailing.dart) 替换行尾内容。失败后保留可重试入口。已退出或已切换对象时丢弃过期响应。

## 横向标签和首帧布局

标签可能放不下一行时，参照[代理分组](../../lib/views/proxies/group_tabs.dart)使用 [OverflowTabs](../../lib/widgets/overflow_tabs.dart)。传入和内容页共用的 TabController、按页面顺序排列的 labels 和本地化的 menuTooltip。选中项的保存与恢复留在[父页](../../lib/views/proxies/tab.dart)。

新页面中，能由内容和容器约束确定的按钮显隐与占位，在首次布局时一起决定。用 [WidthBuilder](../../plugins/prism_ui/lib/builder.dart) 取得所在容器的宽度，按未放按钮时的完整宽度判断。标签文字、间距和两端留白刚好放下时隐藏按钮。滚动位置只影响边缘渐隐和选中项定位。用[逐帧测试](../../test/group_tabs_test.dart)对照内容首次出现和稳定后的布局。

## 复用边界

|层|职责|使用方式|
|---|---|---|
|[Prism](../../plugins/prism_ui/lib/prism_ui.dart)|布局、绘制、手势、路由与材质|由 [PrismApp](../../lib/application.dart) 提供主题、语言、导航和尺寸。优先使用其公开导出|
|[宿主页面基础](../../lib/ui/ui.dart)|Scaffold、BaseScaffold、ListItem 等应用级约定|沿用 flutter/widgets.dart 与 [widgets.dart](../../lib/widgets/widgets.dart) 的导入方式，避免同名 Material 控件混用|
|[业务适配](../../lib/widgets/config_item.dart)|读取设置、校验、写入、调用弹层|已有业务接原 Provider。可跨页的部分只收展示值、状态和回调|
|[独立组件](../../packages/status_trailing/lib/status_trailing.dart)|已经脱离完整示例的组件|[最小宿主](../../example/lib/main.dart) 演示跨工程使用。保留 Flutter、Prism 和许可。其余页面仍有宿主依赖|

出现新需求时先对照相邻页面。能通过已有参数完成就留在页面组合层。多个入口确有同一行为时，再考虑抽成共享组件，回归原入口。修改公共控件的动效要同时检查同类菜单、表单和导航。[来源与许可](../../SOURCES.md)

## 交付前怎么检查

- **外观**　对照图册里的同类父页，检查首组起点、图标与标题基线、中间分隔线、末行和底部安全区。核对浅色、深色、玻璃关闭、长文案、窄屏及放大字体。对 2 倍文字单独记录宿主实际缩放上限。
- **操作**　按下后移出、滚动抢占、快速连点、子菜单越界、弹窗点外部、短滑取消、完整返回。检查顶部按钮 tooltip、读屏名称与状态、键盘焦点、减少动态效果。
- **数据**　首次加载、空、长列表、局部失败和重试。取消不写入，成功重进有回显，失败能继续编辑。列表变动后核对稳定标识和滚动位置。
- **报告**　列出复用的原页面、变动范围、自动测试、实际看过的画面、尚需体验的手势。只对本次改动和共享入口验收。
