# 按改动选择回归

先按[构建手册](BUILD.md)解析依赖。日常运行 ./tool/flutter.ps1 test --no-pub 后接测试文件路径。共享组件变化再覆盖另一个真实调用点。全量命令和独立示例见构建手册。

|改动|测试入口|重点检查|
|---|---|---|
|新设置、确认框、条件显隐|[阅读设置](../../test/design_system_test.dart)、[用量与设置](../../test/usage_requests_settings_test.dart)|隐藏保留、取消不写入、确认一次、文字缩放、减少动态效果|
|导航、菜单和返回|[父入口](../../test/parents_test.dart)、[路由](../../test/routes_test.dart)、[宿主与手势](../../test/reference_test.dart)|从原入口进入、短滑取消、滑出、重开、滚动位置及离线保护|
|彩色胶囊菜单|[菜单过渡](../../test/popup_tint_test.dart)|深浅主题、标准与超清玻璃、关闭玻璃、快速反向、普通图标对照。真机在自定义配置页点“导入”，检查褪色、回色和最后一帧交接。关闭玻璃时检查中途反向没有残留胶囊底色、第二层卡片或重复阴影|
|配置、导入与表单|[编辑与覆盖](../../test/profiles_import_overrides_test.dart)、[编辑器](../../test/pages/editor_test.dart)|草稿隔离、旧请求回写、保存、丢弃与继续编辑|
|资源、单行加载与重试|[资源](../../test/resource_demo_test.dart)、[独立示例](../../example/test)|异步结果归属、重复点击、读取进度|
|备份、访问列表、仪表盘|[离线操作](../../test/backup_access_dashboard_test.dart)|确认前后、失败、恢复与重开|

静态分析遵循[现有排除项](../../analysis_options.yaml)，示例单独验证。原生编辑器测试依赖 Rust 钩子。文档变更从根运行 python tool/check_docs.py，检查本地链接、图库和源码映射。测试迁移对应关系见[历史索引](../history/README.md)。

界面改动沿用[交付检查](../design/RECIPES.md)。先核对同类截图，再实际检查长按、滚动抢占、手势取消、焦点、字体放大和减少动态效果。报告中区分自动化、构建、实际观察与待验内容。历史 H4 验收只覆盖当时版本。
