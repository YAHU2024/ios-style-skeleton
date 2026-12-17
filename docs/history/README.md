# 历史基线与恢复

2026-12-17，H1 至 H4 均获人工通过，随后转入设计系统复用与业务扩展。H4 的 65 项场景核对包含差异和缺口，保留原记录。正式工程从包含后续设计指南和阅读设置测试的 C3 工作目录迁入。H4 原包为 local.reference.capturec3 0.4.0+5，SHA-256 为 aa87c3d4508a31c1de761782f4bf8937b62d666b2b88f7a33557cb109fb78acf。

## 归档索引

本机同级 ios-style-skeleton-archive 的 README.md 记录恢复方法，MANIFEST.sha256 校验档案。下表是档案内部路径。上游 FlClash 保留独立 Git 检出。历史工程的 AGENTS、任务顺序和验收门槛只在还原旧环境时查阅。

|档案目录|保留内容|
|---|---|
|01-original-reference|B 的 REVIEW.md、phase1～5、离线参考源码和本地资料|
|02-skeleton-c|旧 MIT 实现、旧测试、FLCLASH_UI_ROADMAP.md 与 C3_EXTRACTION.md|
|03-skeleton-c2|拆解试点及测试、SCENE_QUEUE.md、BATCH_04.md、旧安装包|
|04-c3-extraction|迁移前的现行源码与文档、原构建及快照工具、本地过程记录|
|05-acceptance|C3 的 dist、evidence，含 evidence/04/baseline/B.sha256、H1～H4 记录和 evidence/H4/SCENES.md|
|06-legacy-tools|phone、h2～h4、compare、review 等取证及比图脚本与动作表|

## 断言与工具去向

|原文件或检查|现行位置|理由|
|---|---|---|
|h2_test.dart，10 项|[用量、请求、设置](../../test/usage_requests_settings_test.dart)|保留筛选、返回、校验、主题和可访问性|
|h3_test.dart，9 项|[配置、导入、覆盖](../../test/profiles_import_overrides_test.dart)|保留取消、草稿隔离、默认值和会话状态|
|h4_test.dart，8 项|[备份、访问、首页](../../test/backup_access_dashboard_test.dart)|保留模拟失败、恢复、取消和重开|
|其余 11 个测试文件及辅助代码|[现行测试](../../test)|保留真实入口、示例、编辑器和离线约束，场景号可追溯历史|
|旧 C、C2 与 B 的断言和脚本|各自 source.zip|针对旧宿主和旧版本的路径与行为|
|旧包哈希、逐图差异、批次动作表|05、06 档案|绑定历史包和设备，仅供追溯，日常用[回归手册](../engineering/TESTING.md)|

新快照入口为 [snapshot.py](../../tool/snapshot.py)。[来源记录](../../SOURCES.md)保留上游版本与许可。
