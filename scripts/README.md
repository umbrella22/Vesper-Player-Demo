# scripts/ 总览

仓库的本地辅助脚本。包含 Bash 构建入口、Dart 打包工具和 Python 制品校验。

| 脚本 | 用途（一句话） | 谁调用它 | 用法 |
|---|---|---|---|
| `build_ios_no_codesign.sh` | 从 hosted Flutter/SwiftPM 依赖无签名构建 iOS 应用（debug/release），iOS 出包的统一入口 | 本机开发；CI `ios-release-ipa.yml` | `bash scripts/build_ios_no_codesign.sh [debug\|release]` |
| `prepare_macos_runtime.sh` | 把宿主的 libmpv 及其动态库依赖重定位到沙箱可加载的位置；只做本机 ad-hoc 签名 | macOS 原生预览构建前 | `bash scripts/prepare_macos_runtime.sh` |
| `embed_macos_runtime.sh` | 只把准备好的 dylib 嵌入 App，不覆盖 SwiftPM 的 SDK framework | macOS Runner 的 Xcode embed 阶段 | — |
| `test_macos_tv_guest.sh` | 单独的访客 bundle，从 TV 首页实际播放公开视频，验证首帧、时钟、浮层、音量与返回 | macOS 线上 SDK 联调 | `bash scripts/test_macos_tv_guest.sh <BV号>` |
| `prepare_flutter_workspace.sh` | 归档 stale 的 Swift package 链接并 `flutter pub get`，初始化/构建前必跑 | 本机初始化；`build_ios_no_codesign.sh`；Android CI `android-release-apk.yml` | `bash scripts/prepare_flutter_workspace.sh` |
| `sync_ios_swiftpm_platforms.sh` | 把 iOS 部署目标同步到 Flutter 生成的 SwiftPM manifest | Xcode scheme PreAction（每次 Xcode 构建）；`build_ios_no_codesign.sh` | `bash scripts/sync_ios_swiftpm_platforms.sh [仓库根目录]` |
| `sign_ios_flutter_native_asset_frameworks.sh` | Xcode 构建阶段钩子：给 Flutter native asset framework 补签名 | Xcode build phase（`project.pbxproj`），勿手动执行 | — |
| `verify_android_plugin_registry.py` | 核对 APK 内两个 FFmpeg 插件的 SHA-256 与 SDK 注册清单 | 本机验收和 Android Release CI | `python3 scripts/verify_android_plugin_registry.py <app.apk>` |
| `verify_performance_diagnostics_excluded.sh` | 校验 Release APK、IPA 或 `.app` 未携带可选性能诊断二进制、registry fragment 或 Flutter 注册器 | 本机发布验收；Android/iOS Release CI | `bash scripts/verify_performance_diagnostics_excluded.sh <artifact>` |
| `rewrite_playcover_native_assets.dart` | 把 PlayCover 版 App 的 native asset 路径改写为 `@executable_path` 相对路径 | CI `ios-release-ipa.yml`；配套单元测试 `test/rewrite_playcover_native_assets_test.dart` | `dart run scripts/rewrite_playcover_native_assets.dart <Runner.app 路径>` |
| `tag_release.sh` | 手动打 tag 的应急/备用发版脚本（从 `pubspec.yaml` 升版 → 提交 → 打 `v<x.y.z>`） | 仅本地手动应急；正常发版走 release-please | `bash scripts/tag_release.sh [--push] [patch\|minor\|major\|<x.y.z>]` |

## 桌面包与发布

从仓库根运行 `flutter pub get --enforce-lockfile` 和 `flutter build <windows|linux|macos> --release`。macOS 需先准备 HostRuntime。原生打包入口与依赖安装步骤见 [Desktop packages 工作流](../.github/workflows/desktop-packages.yml)。

| 平台 | 打包入口 | 制品验收 |
| --- | --- | --- |
| Linux | `bash scripts/desktop/linux.sh <版本> <x64或arm64> dist` | DEB、RPM 的包元数据；AppImage 独立解包、libmpv 解码及新窗口。CI 在相同架构的 Debian 和 Fedora 容器中实际安装系统包。 |
| Windows | `python scripts/desktop/windows.py <版本> <x64或arm64> dist` | MSYS2 对应架构的 `MPV_PREFIX`；校验 PE 和产品版本，从 ZIP 重新解压后加载播放库、解码并启动窗口。 |
| macOS | `bash scripts/desktop/macos.sh <版本> dist` | 核验 ARM64、依赖重定位、最低系统版本及签名；只读挂载 DMG 并验证内部 App。 |

Release Please 为合并后的版本提交创建 tag 和**草稿**。所有构建只写 Actions artifacts。`publish-app.yml` 检查 12 个安装包、12 个 SHA-256 文件以及 GitHub 回读的大小和摘要，全部匹配后才把草稿设为 Latest。失败时优先在该次运行重试失败的 jobs；也可从 main 手动运行 **Publish complete app release** 并指定仍处于草稿状态的 tag。单独运行平台工作流不会修改公开 release。

## 构建链路速览

```
本机 / CI 出 iOS 包
  build_ios_no_codesign.sh
    ├─ prepare_flutter_workspace.sh      # flutter pub get + 清理 stale 链接
    ├─ sync_ios_swiftpm_platforms.sh     # SwiftPM 部署目标同步
    ├─ flutter build ios --config-only
    └─ xcodebuild（无签名）

每次 Xcode 构建（scheme PreAction 自动）
  sync_ios_swiftpm_platforms.sh          # 只做轻量同步，不跑 pub get

PlayCover 打包（CI）
  rewrite_playcover_native_assets.dart   # 改写 native asset 路径

手动应急发版
  tag_release.sh                         # 升版 → 提交 → 打 tag
```

## 约定

- 所有脚本以仓库根目录为基准解析路径（`$(dirname "$0")/..`），从任意目录调用均可。
- 保持脚本自包含：`build_ios_no_codesign.sh` 内含全部 iOS 构建前置步骤，不依赖包装器。
- 被 Xcode 直接调用的钩子（`sync_ios_swiftpm_platforms.sh`、`sign_ios_flutter_native_asset_frameworks.sh`）必须保持独立文件，不能合并进其他脚本。
