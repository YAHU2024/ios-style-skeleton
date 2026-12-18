# 源码与 APK 发布

## 公开源码

Git 保留完整变更历史。上游源码的连续修改可按阶段合并，在[改动声明](../../NOTICE.md)概述内容和日期范围，在[来源记录](../../SOURCES.md)按组件列出涉及的文件。

第三方依赖、字体、图片或源码变动时，同步更新来源、版本和许可，按相应条款调整[第三方声明](../../THIRD_PARTY_NOTICES.md)及随包材料。保留原有版权头、[GPL 原文](../../LICENSE)、[字体许可](../../OFL.txt)、插件许可和 licenses 目录。

对外发布前，对照上次发布以来的 Git 变更核对[项目说明](../../README.md)、来源和声明，补齐遗漏。原始档案、构建目录、本机工具、凭据与签名材料留在仓库外。

在仓库根目录检查 Git 跟踪的文件和未忽略的新文件。暂存后可用 git diff --cached --stat 核对提交范围。

~~~powershell
python tool/check_docs.py
python tool/check_distribution.py
~~~

## 依赖或许可更新时

在 [构建环境](BUILD.md)中完成主应用 pub get，准备 Python 3.11+ 和锁定的 Rust 工具链。在 PowerShell 7 下生成 ARM64 依赖元数据。构建目录为临时文件位置。若自定义了工具目录，按实际位置设置 IOS_UI_TOOLCHAIN。

~~~powershell
$toolsDir = if ($env:IOS_UI_TOOLCHAIN) { $env:IOS_UI_TOOLCHAIN } else { (Resolve-Path ../ios-ui-tools).Path }
$env:CARGO_HOME = Join-Path $toolsDir cargo
$env:RUSTUP_HOME = Join-Path $toolsDir rustup
$env:RUSTUP_TOOLCHAIN = '1.99.0-x86_64-pc-windows-msvc'
New-Item -ItemType Directory -Force -Path build | Out-Null
& "$env:CARGO_HOME/bin/cargo.exe" metadata --locked --manifest-path plugins/rust_api/rust/Cargo.toml --format-version 1 --filter-platform aarch64-linux-android > build/android-cargo.json
if ($LASTEXITCODE -eq 0) { python tool/collect_notices.py build/android-cargo.json }
~~~

[汇编脚本](../../tool/collect_notices.py)提取源码文件头和许可证，合并重复正文。Rust 范围为 Android ARM64 的普通依赖树，含宏。flutter_rust_bridge 使用同版本 Dart 包的 MIT 文本，rquickjs 子包沿用同版本主包的 MIT，单列 QuickJS 和 Dart SDK。检查输出差异，新增依赖时确认作者、许可选项、额外 NOTICE 和内嵌资源。

## 发布 APK

1. 参照 [GPL 第 4 至 6 节](../../LICENSE)核对署名、改动和分发方式。若在 GitHub Releases 提供下载，在同一发布页提供该二进制对应的完整源码、必要的构建脚本和依赖说明。验证从该版本可构建，逐项确认需要一并提供的依赖源码。开发快照不自动满足完整对应源码的要求。
2. 按[验证说明](TESTING.md)测试并构建两个应用后运行 python tool/check_distribution.py --apk。检查每个 APK 的 Flutter 许可汇编、原生库、插件附加条款和随包资源。主包的旗帜图形来自 circle_flags 与 HatScripts，两个 MIT 声明均收录在组件许可中。[旗帜原图许可](../../licenses/HatScripts.txt)取自[上游](https://github.com/HatScripts/circle-flags/blob/gh-pages/LICENSE.md)。[独立示例随附声明](../../example/NOTICE.txt)含 Prism 的 NOTICE 和相应许可。
3. 两个 Android 工程默认使用本地调试签名。正式分发前配置发布签名，检查最终产物，并在真机复核图标、关于页、五击入口、服务状态标记、国旗及编辑器中的表情回退。
