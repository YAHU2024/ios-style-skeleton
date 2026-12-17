# 按任务查文档

|用途|入口|使用方式|
|---|---|---|
|现行规范|[Agent 流程](design/AGENT_GUIDE.md) → [白话索引](design/README.md) → [组件](design/COMPONENTS.md)、[视觉](design/FOUNDATIONS.md)、[动效](design/MOTION.md)|明确需求、复用模式、核对状态和反馈|
|日常开发|[页面组合](design/RECIPES.md)、[工程结构](engineering/ARCHITECTURE.md)、[构建](engineering/BUILD.md)、[回归](engineering/TESTING.md)|定位实现和验证路径|
|参考资料|[场景检索](design/catalog.txt)、[真机图册](design/index.html)、[阅读设置](../test/design_system_test.dart)、[最小宿主](../example/lib/main.dart)|核对同类画面、交互与接入边界|
|公开分发|[发布检查](engineering/RELEASE.md)、[第三方清单](../THIRD_PARTY_NOTICES.md)|核对署名、许可文本和打包资源|
|历史档案|[历史索引](history/README.md)、[来源](../SOURCES.md)|仅在追溯决策、授权、原图或旧测试时使用|

同一规则只维护一个权威位置。变更公共组件时检查上述入口、示例与引用是否仍适用。用 [check_docs.py](../tool/check_docs.py) 检查文档路径和图册数据。
