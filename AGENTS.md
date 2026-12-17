# 骨架开发约定

以本仓库为唯一开发入口。处理 UI 新增、改动或评审，包括业务接入、页面、设置、布局、弹层与动效，即使用户只说一句日常用语，也主动执行下面的流程。

1. 先读[需求处理指南](docs/design/AGENT_GUIDE.md)与[白话索引](docs/design/README.md)。将用户意图转为页面层级、组件、状态和交互，按任务查[组件选型](docs/design/COMPONENTS.md)、[视觉](docs/design/FOUNDATIONS.md)、[动效](docs/design/MOTION.md)、[页面组合](docs/design/RECIPES.md)。需要参照时查[本地图册](docs/design/index.html)。
2. 从[工程结构](docs/engineering/ARCHITECTURE.md)定位真实父入口、同类实现及测试，核实写入、取消、失败和返回。优先复用现有容器、组件、主题和反馈。保留既有设置语义。只在查证后仍有影响业务结果的歧义时询问用户。
3. 用户明确要求的设计优先。其余沿用 H4 与后续采纳的变更。历史计划、场景差异、旧工程指令只用于追溯。日常开发无需访问相邻工程或恢复复刻流程。
4. 新增共享模式时同步更新对应规范、调用示例与回归测试。按[构建](docs/engineering/BUILD.md)和[验证](docs/engineering/TESTING.md)执行相关检查。用中文说明用户能看到的效果、复用位置、自动化结果和未实测项。纯后台任务按实际范围处理。

保留[来源及许可](SOURCES.md)。引入图片、字体、插件或第三方源码时，按[发布检查](docs/engineering/RELEASE.md)同步记录来源、版本、许可和改动。工程中的离线样例只使用虚构输入。
