# 视觉基础与按钮

[返回使用手册](README.md) · [动效与手势](MOTION.md) · [真机图册](index.html) · [开发示例](RECIPES.md)

Agent 按[工作流程](AGENT_GUIDE.md)选择对应章节，实施前核对组件源码和同类页面。设计令牌是组件共享的样式值。这里列 H4 源码中的默认值，单位为 Flutter 逻辑像素。开发直接使用名称和上下文计算结果。截图中的设备像素、特定主题颜色、字形边界不能直接当作布局参数。

## 标题与阅读顺序

|层级|默认字号 / 行高|使用位置|
|---|---|---|
|display|40 / 44|仪表盘核心数字，数据需要单位和含义|
|pageTitle|24 / 30，600|普通页面标题，由 Scaffold 生成|
|headline|17 / 22，600|手机推入页及紧凑面板标题、常规列表组头|
|body|17 / 22|常规行标题和尾值，分别用 listTitleStyle、listValueStyle|
|subheadline|15 / 20|常规副标题、紧凑行标题|
|footnote|13 / 18|补充说明、紧凑行副标题|
|caption1、caption2|12 / 16、11 / 13|短辅助标签，关键操作保留可读文字|

页面标题说明“我在哪”，组头概括一组，行标题命名对象，副标题显示当前值或影响，组脚解释整组。相同文字避免在三层复述。紧凑模式用 ListTextScope 和 ListTextScale.compact 整组切换，组头随之转为 subheadline。多行内容让行高自然伸展。例子是“阅读设置 → 摘要 → 发送频率 → 每周”。

[字号和字重](../../plugins/prism_ui/lib/typography.dart) · [密度映射](../../plugins/prism_ui/lib/list_text.dart) · [标题选择](../../lib/ui/scaffold/scaffold.dart#L627) · [语义文字色](../../plugins/prism_ui/lib/context.dart)

## 布局节奏

|视图宽度|页左右外边距|行起始内边距|行末基准内边距|
|---|---:|---:|---:|
|小于 400|16|16|16|
|400 至 402，含边界|20|16|20|
|大于 402|20|20|20|

取 context.listInsets.page()，优先使用 ViewScope 提供的视图信息。390 宽的普通无图标行，文字基准离左边 32。图标、箭头与分隔线有光学对齐补偿。不要用当前卡片宽度重算，也不用手动挪箭头。

|对象|源码默认值|组合方式|
|---|---|---|
|首组位置|普通页工具栏 72，内容间隙 12。紧凑面板工具栏 48，头部 68|首项是自带上间距的分组时用 sectionsTopPadding。普通内容或外层已经留白的 atTop 组用 contentTopPadding。前者扣除了组头上间距|
|分组列表|listSectionGap 35，listHeaderGap 6|generateSection 自带组间距。组头有操作时会补偿高度。无标题组同样有上间距|
|独立信息区|infoSectionSpacing 16，infoSectionContentGap 8，figureCardPadding 水平 16、垂直 12|适用于详情信息和数据卡，避免叠加列表分组的间距|
|列表行|listRowMinHeight 44，单行上下各 15.5，双行各 10|默认高度取下限与实测文字高度加内边距的较大值。44 是下限。额外图标与控件也可能撑高|
|页底|常规设置 16，工具和 FormPage 20，另加 context.bottomInset|沿用同类父页。浮动底栏、停靠搜索和系统安全区由框架计入|
|图标|普通前导槽 24，默认标题间距 16。填色底板 30、图形 20、标题间距 12|GlyphIcon 配 AppGlyphs，前缀风格跟随 ListLeadingStyle。图标按钮提供 tooltip|
|形状|AppCorner 的 xs/sm/md/lg/xl/xxl 分别为 4/8/16/20/24/28，listGroup 26，alert 34|沿用 AppShape 连续圆角、AppRadius 和分组首中末位置。单行成组时四角完整|

[尺寸表](../../plugins/prism_ui/lib/metrics.dart) · [边界计算](../../plugins/prism_ui/lib/context.dart) · [分组](../../plugins/prism_ui/lib/list.dart#L258) · [形状](../../plugins/prism_ui/lib/shape.dart) · [图标](../../lib/ui/icons/app_glyphs.dart)

## 颜色、材质与按钮

从 context.colorScheme 取语义色。surface 系列承载内容，onSurface 用于主文字，onSurfaceVariant 用于说明与尾值，primary 与 onPrimary 用于强调操作，error 表达错误和高风险。状态还要配文字或图形。分组表面、分隔线、遮罩与玻璃交给原组件。应用层将 none、standard、ultra 映射至材质配置。关闭玻璃时仍要能辨认导航、选中和浮层边界。[主题入口](../../lib/application.dart) · [颜色角色](../../plugins/prism_ui/lib/color_scheme.dart)

|动作优先级|使用组件|行为|
|---|---|---|
|页面主操作|Scaffold.primaryAction 或正文 FilledButton|一个任务突出一个主动作，提交中防连点|
|表单确认|FormPage.onSave 和 saving，底层 confirmationAction|保留勾、取消和平台自适应，校验失败留在原页|
|次级或轻量|OutlinedButton、TextButton|按钮文案使用动作词，弹窗内沿用系统一组操作|
|图标命令|IconButtonData 放进 iconActions 或组头 actions|TonalButtonSize 的按钮/图标为 bar 44/24、section 36/20、compact 32/20。视觉尺寸和实际命中范围分别检查|
|危险操作|菜单 danger、确认框 destructive|“删除记录”说明对象，确认前不执行，取消不产生成功提示|

折叠到更多菜单的动作放在 iconActions、primaryAction、menuItems。actions 和 statusActions 为固定空间，慎用。禁用按钮传空回调，长文案和大字号下检查可达性。[按钮](../../plugins/prism_ui/lib/common_button.dart) · [工具栏](../../plugins/prism_ui/lib/button.dart) · [动作槽位](../../lib/ui/scaffold/scaffold.dart#L44)


另见[按压、转场与反馈](MOTION.md)。
