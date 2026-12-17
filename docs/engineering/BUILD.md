# Windows 构建与运行

从仓库根目录使用 PowerShell 7。调用 [flutter.ps1](../../tool/flutter.ps1) 固定 SDK 并为当前进程设置 Rust 环境。工具目录依次取环境变量 IOS_UI_TOOLCHAIN、含 sdk 的项目 .local、同级 ios-ui-tools。本机已准备同级目录。移动仓库后可以指定绝对路径。

~~~powershell
$env:IOS_UI_TOOLCHAIN = 'D:\dev\ios-ui-tools'
./tool/flutter.ps1 --version
~~~

## 在新机器上准备

- 工具目录下 sdk 是 Flutter 3.50.2 的 Git 检出，提交 7ba05ddf9b7af365a5d690bd7c42718d74a17a75，Dart 3.14.2。使用 Git、JDK 21、Visual Studio MSVC C++、Android SDK 与 Flutter 所需 NDK，配置 Android 许可及 SDK 位置。
- 在同一目录下准备 rustup 和 cargo，分别作为 RUSTUP_HOME 和 CARGO_HOME。安装 [Rust 1.99.0 与两个目标](../../plugins/rust_api/rust/rust-toolchain.toml)。Windows 测试需要 x86_64-pc-windows-msvc，Android 需要 aarch64-linux-android。保留 Rust 构建钩子。
- Windows 构建 ARM64 时需有 llvm/clang/native/libclang.dll，可用 Python 3.11 执行下方安装命令。[原生钩子](../../plugins/rust_api/hook/build.dart)还读取 NDK 头文件。
- 首次联网获取依赖时去掉 pub get 的 --offline，保留 --enforce-lockfile。预热 Flutter、Pub、Cargo 和 Gradle 缓存后可用本机命令。--offline 只限制本次 Pub 解析。构建仍需要系统安装的工具及本机依赖缓存。
- 可选 maven 目录提供 [Gradle](../../android/build.gradle.kts) 需要的 Flutter 引擎缓存。脚本在本地副本缺失时将 llvm 和 maven 复制到被忽略的 .local。更换版本后刷新相应本地副本。可选 sqlite3/download-61c94505/sqlite3.dll 和 sqlite3/download-e4355d77/libsqlite3.so 只在根锁文件匹配 sqlite3 3.9.3 时按该包的 asset_hashes.dart 校验并填充钩子缓存。

~~~powershell
python -m pip install --target "$env:IOS_UI_TOOLCHAIN\llvm" libclang==18.1.1
~~~

## 主工程与独立示例

~~~powershell
./tool/flutter.ps1 pub get --offline --enforce-lockfile
./tool/flutter.ps1 analyze --no-pub
./tool/flutter.ps1 test --no-pub -r expanded
./tool/flutter.ps1 build apk --release --target-platform android-arm64 --no-tree-shake-icons --no-pub --target lib/main.dart --dart-define=SAFE_MODE=true --dart-define=SCENE=many
Push-Location example
../tool/flutter.ps1 pub get --offline --enforce-lockfile
../tool/flutter.ps1 test --no-pub
../tool/flutter.ps1 build apk --release --target-platform android-arm64 --no-tree-shake-icons --no-pub
Pop-Location
~~~

从根目录运行完整包可用 [README 命令](../../README.md)。主 APK 为 build/app/outputs/flutter-apk/app-release.apk，独立示例在 example 下同一相对位置。完整包使用 local.reference.capturec3，独立示例使用 local.reference.c3reader。release 配置沿用本地调试签名，限本地验证。many 用于完整展示，records 用于请求专项。

## 源码快照

从已初始化 Git 的根目录运行 python tool/snapshot.py ../ui-snapshot-01。目标必须是新目录。快照读取当前工作区受版本管理或未被忽略的源码文件，包含未提交修改。先检查 git status，工具链和构建产物单独准备。恢复到空目录后运行上面的依赖和验证命令。
