# 先选交互，再选组件

[工作流程](AGENT_GUIDE.md) · [视觉与按钮规格](FOUNDATIONS.md) · [动效](MOTION.md) · [页面范式](RECIPES.md)


|你可能会说|设计术语与用途|项目中直接用|从哪里照着改|
|---|---|---|---|
|像工具那样一组一组，下面有小字|内嵌式分组列表，组头命名，组脚解释共同影响|BaseScaffold、generateSection、footer|[常规设置](../../lib/views/config/general.dart)|
|点一行进去还有一层，滑回来|层级导航，整行可点，尾部向前箭头|ListItem.open，widget 和 builder 二选一|[进阶配置](../../lib/views/config/advanced.dart)|
|按住三个点，滑到排序再选|锚定式级联菜单，子项沿用原触摸序列|Scaffold.menuItems、PopupMenuItem.subItems|[代理排序](../../lib/views/proxies/proxies.dart#L207)|
|长按某条记录显示能做的事|上下文菜单，操作只作用于这条记录|ContextMenuRegion、PopupMenuItem|[订阅](../../lib/views/profiles/profiles.dart)|
|点一行在原地选一个值|单选菜单，行尾展示当前值，弹出后标出选中项|ListItem<T>.options、ConfigOptionsItem<T>|[语言](../../lib/views/tools.dart)、[超时](../../lib/views/config/general.dart)|
|勾几项一起处理|多选列表，选择集与执行动作分开|ListItem.checkbox、selectionActions|[访问控制](../../lib/views/access.dart)|
|开关打开才看到下面那行|条件显隐与即时设置，保留隐藏值的语义|ListItem.toggle、ConfigToggleItem、条件构建|[自动更新](../../lib/views/resources.dart)|
|点一下改个名字|单字段输入对话框，校验后回显|ListItem.input、ConfigTextItem、InputDialog|[自定义名称与校验参考](../../lib/views/config/user_agents.dart)|
|从下方弹起来，填完几个字段点勾|模态表单，先编辑草稿，再统一提交|showFormSheet、FormPage、FormRowTextField|[端口](../../lib/views/config/general/port_form.dart)|
|在当前页先看一眼详情|上下文详情面板，关闭后回到原位置|showNestedSheet、sheetScrollController|[IP 详情](../../lib/features/ip_quality/ip_quality_sheet.dart)|
|只提醒一下，别打断我|非模态横幅，可自动消失|dialogs.showBanner、BannerLevel|[反馈](../../lib/common/dialog.dart)|
|必须看完点知道了|单操作提示框|dialogs.showAlert|[备份完成](../../lib/views/backup_and_restore.dart)|
|清空前问一下，取消别动数据|破坏性确认框，明确对象与后果|dialogs.showMessage、destructive、confirmText|[清除](../../lib/views/developer.dart)|
|改过内容退出时给我选择|未保存变更保护，保存、放弃、继续编辑|dialogs.showSaveChanges|[三态语义](../../lib/common/dialog.dart)|
|点搜索后标题让位，返回收起来|可展开搜索与筛选条件|Scaffold.searchState、AppBarSearchState、keywords|[搜索外壳](../../lib/ui/scaffold/scaffold.dart)|
|一行在转圈，其他行还能点|局部异步反馈，按稳定 ID 标记忙碌|StatusTrailing、IconButtonData.isLoading|[资源](../../lib/views/resources.dart#L271)、[订阅](../../lib/views/profiles/profiles.dart#L338)|
|页面里切换不同内容，保留当前页面|分段选择器，切换同级视图|SegmentedControl、viewSwitcherHeight|[请求](../../lib/views/connection/requests.dart)|
|标签太多时横滑，也能展开选一个|横向标签栏，放不下时在末端显示菜单|[OverflowTabs](../../lib/widgets/overflow_tabs.dart)、TabController|[代理分组](../../lib/views/proxies/group_tabs.dart)|
|长按卡片抬起来，松开才换位|拖放重排，区分预览顺序和提交顺序|复用所在页的编辑容器和排序实现|[仪表盘](../../lib/views/dashboard/flow.dart)、[重排测试](../../test/parents_test.dart#L197)|

**相似需求的分界**　点开后要浏览、搜索、再进一层，用下级页。只有几项且当场选完，用单选菜单。要执行不同命令，用操作菜单。几个字段必须一起提交，用表单。丢弃数据要做明确决策，用确认框。操作已经完成，优先在原位更新，必要时用横幅。


## 按钮如何落位

|需求|组件与承载位置|交互约定|
|---|---|---|
|页面底部加一个主要操作|[Scaffold](../../lib/ui/scaffold/scaffold.dart) 的 primaryAction 或正文 FilledButton|区分忙碌和禁用，提交期间防重复写入|
|右上角用勾提交|[表单实例](../../lib/views/config/general/port_form.dart) 的 FormPage|校验与提交同一份草稿，失败留在原处|
|独立圆形添加按钮|[请求筛选行](../../lib/features/connection/connection_filter_row.dart) 用 TonalButtonTheme 配 ElasticPress 和 AppBarActionButton，自绘色点参考[自定义颜色](../../lib/views/theme_color.dart)|保留原命中范围与提示。ListHeader、工具栏和 TonalButtonGroup 已提供弹性，避免重复包裹|
|一行右侧放刷新按钮|[资源页](../../lib/views/resources.dart) 的 IconButtonData 和 StatusTrailing|用稳定标识关联加载中状态，保留 tooltip，检查点行与点按钮的分工|
|删除前确认|[对话框](../../lib/common/dialog.dart) 与 [清除示例](../../lib/views/developer.dart)|destructive 仅用于风险动作，确认结果单独处理，取消和外部关闭均不执行|

检查[按下、拖离与释放反馈](MOTION.md)。组件名变化时同步维护调用点、[图册](index.html)和[场景索引](catalog.txt)。
