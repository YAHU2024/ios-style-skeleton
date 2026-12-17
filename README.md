# iOS 风格 Flutter UI 骨架

UI Skeleton 是一个离线 Flutter 界面骨架。主应用演示列表、弹窗、导航和动效，独立阅读示例演示如何跨宿主复用组件。当前版本为 0.4.0+5。

本项目基于 [FlClash](https://github.com/concord-net/FlClash) 修改，复用 [Prism UI](https://github.com/chen08209/prism_ui)，由本项目独立维护。感谢上游作者和贡献者。整体按 [GNU GPL v3](LICENSE) 分发。2026-12-17 完成离线改造、交互拆解与品牌替换。详见[改动声明](NOTICE.md)、[上游版本与改动](SOURCES.md)和[第三方许可](THIRD_PARTY_NOTICES.md)。

[Agent 入口](AGENTS.md) · [文档目录](docs/README.md) · [白话需求索引](docs/design/README.md) · [真机图册](docs/design/index.html) · [构建与运行](docs/engineering/BUILD.md)

## 增加或修改页面

可以直接说“工具里加阅读设置，开了摘要才能选频率，重置之前问一下”。Agent 从[需求指南](docs/design/AGENT_GUIDE.md)定位父入口、选择组件、核对视觉与动效，按[阅读设置示例](test/design_system_test.dart)验证选项保留、取消和重置。新增业务需要明确真实数据来源和写入点。

## 本机快速开始

在已配置[工具链](docs/engineering/BUILD.md)的 PowerShell 中执行。

~~~powershell
./tool/flutter.ps1 pub get --offline --enforce-lockfile
./tool/flutter.ps1 test --no-pub test/design_system_test.dart
./tool/flutter.ps1 run --release --no-tree-shake-icons --no-pub --dart-define=SAFE_MODE=true --dart-define=SCENE=many
~~~

完整包使用虚构输入。工具 → 关于 → 来源与许可可离线查看署名。进入配置页长按示例订阅 → 编辑 → 配置，编辑器的勾保存草稿，父页的勾提交。工具 → 关于连续点五次徽标可打开开发者入口。请求列表从工具进入。备份、导入与清除都是样例行为，结束进程后重开恢复初始样例。

[发布前核对](docs/engineering/RELEASE.md) · [字体许可](OFL.txt) · [历史与恢复](docs/history/README.md)
