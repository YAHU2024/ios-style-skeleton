# 动效与手势

[选组件](COMPONENTS.md) · [视觉基础](FOUNDATIONS.md) · [组合示例](RECIPES.md)


下表的毫秒数帮助定位源码。弹簧的参数描述响应特性，实际停稳时间还受拖动距离、速度和中断影响。复用整条交互，不把数字复制到页面计时器里。

|动作|原组件及默认参数|验收时观察|
|---|---|---|
|按下行或按钮|[PressSurface](../../plugins/prism_ui/lib/press_surface.dart) 有墨迹和着色分支，显现延迟常量 150，墨迹淡出 200，着色释放 250|快速轻点、移出、开始滚动、取消，反馈消退且只触发一次|
|行展开为页面|[OpenContainer](../../plugins/prism_ui/lib/open_container.dart) 开合弹簧参数各 340|起点与返回落点对应原行，侧滑中断恢复详情，完整返回保留列表位置|
|滑选子菜单|[PopupAnchor 与 PopupMenu](../../plugins/prism_ui/lib/popup.dart) 停留常量 400，展开弹簧 420、收回 340|按住进入子级、滑回上级、越界取消、快速重开，检查选中值刷新|
|弹窗和横幅|[Alert 路由](../../plugins/prism_ui/lib/dialog.dart) 404，内含 275 弹簧参数。[Banner](../../plugins/prism_ui/lib/banner.dart) 信息及成功 3 秒，警告 5 秒，错误 6 秒|弹窗区分取消和关闭，提示自动退场，关键信息在页面仍可找到|
|搜索与切换|[搜索](../../lib/ui/scaffold/scaffold_search_motion.dart) 有独立开合弹簧和 450 收稳参数，[标签淡变](../../plugins/prism_ui/lib/motion.dart) 220、easeInOut|连续开关、收键盘、清空词后恢复，切换不闪旧内容|
|底栏与成组按钮|[NavigationDock 与 ElasticPress](../../plugins/prism_ui/lib/navigation_dock.dart) 跟踪 120、抬起 250、移动 400、收稳 500 等多组弹簧|按住跨项、越界折返、快速松手再按，焦点和实际页面一致|

新增局部过渡优先沿用同类实现。简单过渡可选 context.motionDuration(midDuration) 或 commonDuration，默认 200 / 300 毫秒。减少动态效果时检查最终内容、焦点、点击和回调，避免等待动画完成才写入。现成控件外再包手势识别器可能抢走长按、滑选和侧滑。

## 独立按钮和表单弹出

[请求页添加条件](../../lib/features/connection/connection_filter_row.dart)和[添加自定义颜色](../../lib/views/theme_color.dart)用 [ElasticPress](../../plugins/prism_ui/lib/navigation_dock.dart) 处理轻点放大、按住拉伸和松手回弹。点击、取消和滚动仍由原控件处理。TonalButtonTheme 已关闭普通按压着色，自绘按钮用 PressLook.none 避免叠加墨迹。

[策略组](../../lib/views/profiles/custom/groups.dart)和[附加规则](../../lib/views/profiles/extend/added_rules.dart)沿用 ListHeader 的弹性。点击时立即打开表单。关闭玻璃时，[SheetCover](../../plugins/prism_ui/lib/sheet_navigator.dart) 在当前页仍有按钮回弹时保持底页实时绘制，最后一个按钮复位或移除后恢复快照判断。标准和超清玻璃沿用实时绘制。

## 抽屉覆盖时的顶栏操作

[仪表盘](../../lib/views/dashboard/dashboard.dart#L96)的实时状态、编辑和[自定义页](../../lib/views/profiles/custom/custom.dart#L277)的导入都由[共享顶栏](../../lib/ui/scaffold/scaffold_actions.dart#L144)跟随抽屉进度淡出与淡入。新增同类操作放到 Scaffold 的 statusActions、iconActions 或 actions，沿用同一进度处理拖动、取消和反向。

关闭玻璃时，[SheetCover](../../plugins/prism_ui/lib/sheet_navigator.dart) 在抽屉开合期间为这些操作保持实时绘制。按压回弹和顶栏淡变各自生效。间距与暂停显示的标签页不登记，抽屉完全展开后仅切换高度档位时沿用原快照判断。标准和超清玻璃继续实时绘制。

标准与超清模式下，[顶栏淡变](../../lib/ui/scaffold/scaffold_actions.dart)复用 [LiquidGlassFade](../../plugins/prism_ui/lib/liquid_glass_capture.dart#L79)，让半透明按钮在淡变中仍能采样页面背景，完全隐藏时停止绘制。抽屉覆盖、[搜索](../../lib/ui/scaffold/scaffold_search.dart)和[排序时的返回按钮](../../lib/ui/scaffold/scaffold.dart)各自沿用已有进度。普通透明度图层在半透明时会截断玻璃采样范围，关闭玻璃时沿用普通淡变。

## 弹性按钮与预返回

从[工具](../../lib/views/tools.dart)进入请求或主题时，[ListItem.open](../../lib/ui/list_item.dart) 在手机上默认通过 OpenContainer 的 push 打开 [CardPageRoute](../../plugins/prism_ui/lib/page_transition.dart)。显式选用 [zoom](../../plugins/prism_ui/lib/open_container.dart) 还有内层展开快照。两者都沿用原有返回手势和弹簧。

三档玻璃共用按压状态。ElasticPress 从按下到回弹停稳期间，让当前路由和承载它的抽屉保持实时绘制。取消返回时按钮和页面各自复位，完整返回时一起离场。最后一个按钮复位或移除后恢复原快照规则。空白处发起返回仍可用快照。自绘按钮关闭默认着色时，在 PressSurface 的内容中复用 ElasticHover，保持鼠标悬停提示。

[底栏页面](../../lib/pages/home.dart)可以共用同一路由。切页时 TickerMode 暂停隐藏页的弹簧，[ElasticPress](../../plugins/prism_ui/lib/navigation_dock.dart) 同时释放该按钮的快照保护，避免影响当前页。重新显示时按实际按压和回弹状态恢复保护。

## 排查跳色、重影和叠层

沿着源控件、快照、变形轮廓、目标卡片逐帧查绘制顺序。跳色先核对真实材质、快照排除了什么、动画最后一帧与真实控件首帧是否一致。重影先查同一块背景或阴影是否重复绘制。玻璃层能从快照中排除，纯色填充可能已画入快照。

同一表面连续变形时，让一个绘制者负责背景和阴影，停稳后再交接。优先复用现有时间线、插值和裁剪。快速反向从当前画面继续，颜色需要单调变化时避免直接跟随弹簧超调。仅修材质时保留已验收的形变、手势和业务回调。

## 彩色胶囊展开菜单

沿用[自定义配置的导入入口](../../lib/views/profiles/custom/custom.dart#L278)，在工具栏的 PopupAnchor.targetBuilder 中返回 FilledButton，启用时把 open 传给 onPressed。标准和超清模式下，[共享菜单](../../plugins/prism_ui/lib/popup.dart)读取按钮的彩色玻璃样式，沿用菜单的动画进度和 [LiquidGlassStyle.lerp](../../plugins/prism_ui/lib/liquid_glass.dart#L417)。展开时随形变褪色，收起时在原有 500 毫秒的 20% 到 90% 之间恢复。中途关闭从当前颜色继续。

关闭玻璃时，工具栏菜单直接返回使用主题主色的 FilledButton 胶囊。共享菜单仅截取文字和图标，在形变轮廓上统一绘制纯色背景与阴影，按同一进度在主色和菜单底色之间过渡。菜单停稳后由卡片接管背景与阴影。普通图标、无底色标题和其他菜单沿用原有过渡。

用[菜单过渡测试](../../test/popup_tint_test.dart)检查深浅主题、三档玻璃、快速关闭和重开。真机上观察菜单文字出现时的可读性和最后一帧交接时的色差。

## 修改前先确定作用范围

1. “按钮弹一下”先核对按钮所在层级和反馈类型。检查普通按钮和行的着色或墨迹、底栏的弹性形变、菜单的长按接管。只改一处时先用现有组件参数，改共用曲线时列出受影响入口。
2. “弹出来改内容”由承载容器管理进入、退出与焦点。单项输入查 [InputDialog 调用](../../lib/views/config/user_agents.dart)，多字段查[端口表单](../../lib/views/config/general/port_form.dart)。保存失败保留编辑状态，返回和点外部按原有草稿约定处理。
3. “动效慢一点”先辨明按住等待、路由运动、业务加载和横幅停留。分别检查短按、连续操作、反向中断、减少动态效果和最终状态。通过[回归手册](../engineering/TESTING.md)选择测试。截图无法证明手势时序。
