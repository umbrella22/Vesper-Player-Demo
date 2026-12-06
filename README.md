# Vesper

Vesper 是一个由
[`vesper-player-sdk`](https://github.com/umbrella22/Vesper) 驱动的 Flutter 媒体客户端，
覆盖手机与 Android TV，并提供原生桌面预览（与 PlayCover 版分开）。应用以中性的银雾视觉系统承载浏览、账号、搜索、播放和
离线媒体流程，同时验证 Vesper Player 在 Android 原生 DASH、iOS DASH-to-HLS
bridge、progressive 后备、本地会话和发布构建等链路里的表现。

**本项目不是任何平台的官方客户端，也不是完整产品。它只用于技术验证、学习和
兼容性测试，不隶属于、代表或关联任何视频平台。使用本项目时请遵守目标服务的
用户协议、版权规则和当地法律法规。**

**本项目没有任何授权的 TestFlight 发放以及任何收费版本，请注意辨别和考虑安全性问题。
Vesper 从未在任何平台上架和收费（包括 App Store、TestFlight 与 Google Play 等）。**

**如果您在任何平台上看到有人以收费方式提供本项目的服务或应用，请注意这是未经授权的行为，并且与我们的原始意图不符。我们强烈谴责将本项目用于商业盈利的行为，由此引发的任何安全风险与此项目无关。**

## 下载

从 [GitHub Releases](https://github.com/umbrella22/Vesper-Player-Demo/releases/latest) 选择与系统和处理器匹配的文件。每个文件都有同名的 `.sha256`；桌面版不使用 Android / PlayCover 应用内更新器。

| 系统 | 架构 | 下载与安装 |
| --- | --- | --- |
| Windows | x64（Intel/AMD）、ARM64 | 解压整个 `.zip`，运行 `vesper_media.exe`。包内含 libmpv；全新系统如果缺少运行库，请安装微软官方对应架构的 [Visual C++ v14 Redistributable](https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist)。 |
| Linux | x64、ARM64 | Debian/Ubuntu 系用 `sudo apt install ./文件.deb`，Fedora 用 `sudo dnf install ./文件.rpm`，由包管理器安装 libmpv。无需安装时可选自带播放库的 `.AppImage`，先 `chmod +x 文件.AppImage` 再运行。 |
| macOS | Apple Silicon（ARM64） | 打开 `.dmg`，将 Vesper 拖入 Applications。已内置 libmpv，仅 ad-hoc 签名，未经 Apple 公证。 |
| Android / Android TV | ARM64 | `*-android-arm64-release.apk`，沿用发布签名。 |
| iOS / PlayCover | ARM64 | iPhone、iPad 自行重签 `*-ios-unsigned.ipa`；PlayCover 选择 `*-ios-playcover.ipa`。 |

Linux 构建基线为 Ubuntu 26.04；原生包依赖 glibc ≥ 2.39、GTK 3 和 libmpv（客户端 API 2.5 或更高的 2.x 版本）。桌面会话需提供 Secret Service（如 GNOME Keyring）用于账号安全存储。AppImage 仍需兼容的 glibc 和系统图形驱动；Linux x64 AppImage 内的 Ubuntu 运行库使用 x86-64-v3，旧款 Intel/AMD 机器优先尝试原生包，并非所有旧发行版均可运行。原生包可用的编解码器取决于发行版；若 Fedora 的系统库不支持某种视频格式，可选内置播放库的 AppImage。其他发行版可按下文从源码构建；没有 32 位 x86、32 位 ARM 或 Intel Mac 二进制包。

## 当前项目已有功能

- App 模式：面向手机触控场景，提供主题自适应的首页、搜索、分区、账号、媒体库、
  播放和离线缓存入口。
- TV 模式：面向大屏和遥控器操作场景，提供沉浸式 Hero、媒体 Shelf、可折叠导航
  和四向焦点体验。
- 通过 pub.dev 上发布的 Vesper Flutter packages 接入
  [`vesper-player-sdk`](https://github.com/umbrella22/Vesper)，用于验证 Vesper
  Player 在 Flutter 移动应用中的真实集成效果。
- 已实现登录态、搜索、播放历史、分 P 播放、番剧分区、播放页评论区、投屏
  （Android DLNA / iOS AirPlay）、离线缓存与 SDK 调试信息展示等接近真实
  客户端的功能链路。

### 功能预览

以下截图均来自当前仓库已经实现的界面，用于快速预览移动端和 TV 端效果。

| 移动端首页                        | 移动端番剧分区                        |
| --------------------------------- | ------------------------------------- |
| ![移动端首页预览](asset/首页.jpg) | ![移动端番剧分区预览](asset/番剧.jpg) |

| TV 首页                          | TV 分区                          |
| -------------------------------- | -------------------------------- |
| ![TV 首页预览](asset/tv首页.jpg) | ![TV 分区预览](asset/tv分区.jpg) |

## 功能介绍

### 浏览与账号

- Vesper 自有的银雾浅色、石墨深色与 Apple TV 风格大屏界面。
- 通过目标视频平台 Web 登录接口实现二维码登录。
- 登录 cookie 本地持久化，并在下次启动时恢复登录状态。
- 首页 feed、关键词搜索、BV 号直达和视频链接粘贴打开。
- 搜索结果和视频卡片可直接进入播放页。
- 播放历史本地持久化，并展示在首页。
- 番剧/分区入口与分区视频列表，登录后可浏览。
- “我的”页面聚合账号信息、历史记录，以及关注列表与稍后再看（媒体库）入口。
- 设置页提供外观主题、强制 TV 模式、账号与离线数据管理。
- Android 与 PlayCover 支持从 GitHub Release 检查更新，确认后下载安装包并打开
  安装程序；设置页也提供手动检查入口。

### 播放验证

- 支持视频多分 P 选择、番剧分集选择。
- 播放页提供简介/评论双 Tab：热门评论分页浏览、楼中楼回复、时间戳跳转、
  图片评论与评论发布。弹幕暂只展示数量信息，弹幕 overlay 仍保留在
  `lib/danmaku/` 作为实验模块。
- 播放页支持投屏：Android 通过 DLNA 发现并投放到局域网设备，iOS 提供
  AirPlay 入口。
- 播放页下方展示视频元数据和 Vesper SDK session 信息，方便调试当前流。

### 本地数据

- 播放历史存储在 app support 目录下的项目数据文件中。
- 登录 cookie 优先存储在系统安全存储（iOS Keychain / Android Keystore）中，
  以项目数据文件为降级路径。
- 旧版临时目录数据会在下次加载时自动迁移到 app support 目录或安全存储。

### 离线媒体

- 登录后可创建视频离线缓存任务，支持暂停、恢复与删除。
- 离线缓存页面可查看任务列表与存储占用，并支持导出内容。
- 已缓存的媒体可解析为本地播放路径，在无网络时继续播放。

## 当前范围

- Android：`minSdk 26`，当前 release 目标为 `arm64-v8a`，仅提供ARM64。
- iOS：支持客户端、登录、搜索、feed、DASH-to-HLS bridge
- Flutter desktop：macOS、Linux 和 Windows 提供普通窗口 TV 模式预览，见下方「原生桌面预览」。
- 目标视频平台流程主要面向 guest Web API 能解析的公开视频。需要登录、地区受限
  或受保护的视频可能无法解析或播放。

## 工作区结构

- App 根目录：当前 Flutter 仓库。
- Flutter 业务代码：`lib/`。
- 所有平台的 Vesper Flutter 包均从 pub.dev 获取。运行 `flutter pub get --enforce-lockfile` 可验证提交的依赖锁。Android 的原生依赖由 Maven 解析，iOS 由 SwiftPM 解析。
- 原生辅助脚本：`scripts/`，详见 [`scripts/README.md`](scripts/README.md)。

```text
lib/
  app/        App shell 和导航
  bili/       目标视频平台 API、WBI、搜索、详情、播放和历史
  media/      平台无关媒体能力、播放编排和 Player SDK 参数辅助逻辑
  danmaku/    为 SDK 实验和测试保留的弹幕解析工具
  download/   离线缓存任务规划、存储、导出与本地播放
scripts/
  README.md                                # 脚本总览（用途/调用方/用法）
  build_ios_no_codesign.sh                 # 无签名构建 iOS（统一入口）
  prepare_flutter_workspace.sh             # flutter pub get + 清理 stale 链接
  sync_ios_swiftpm_platforms.sh            # SwiftPM 部署目标同步（Xcode 钩子）
  sign_ios_flutter_native_asset_frameworks.sh  # native asset framework 补签名（Xcode 钩子）
  rewrite_playcover_native_assets.dart     # PlayCover 产物 native asset 路径改写
  tag_release.sh                           # 手动打 tag 的应急发版脚本
```

## 初始化

```sh
bash scripts/prepare_flutter_workspace.sh
flutter analyze
flutter test
flutter run
```

## 原生桌面预览

macOS、Linux 和 Windows 共用应用的 TV 首页、搜索和播放页，默认在**普通窗口**打开。浏览时可拖动标题栏；播放时画面延伸到窗口顶部，鼠标移出控件约 3 秒后标题和播放浮层收起。移动鼠标或按上下方向键可唤回；暂停或打开面板时不会自动隐藏。静音和音量条只控制当前视频，不改系统音量。

从 Vesper 0.15.0 起，`vesper_player_macos` 的 pub.dev 包自带 **Apple Silicon（arm64）** SwiftPM 桥接，不含 Intel 切片，也无需另下桥接库。

Linux 和 Windows 使用 pub.dev 的 `vesper_player_desktop`。CMake 会按目标系统和架构（x64 或 arm64）选择包内的预编译桥接库，Windows 包也包含配套的 MSVC 导入库。不需要另下 ZIP 或安装 Rust。桥接包不含 **libmpv**：宿主须提供同架构、客户端 API 为 2.5 或更高 2.x 版本的运行库。

| 平台 | 运行条件 |
| --- | --- |
| macOS | 默认构建 Apple Silicon 本机预览。App Sandbox 需要内嵌可重定位的 libmpv 及依赖；仅安装 Homebrew mpv 不够。此预览不是已公证的分发包。 |
| Linux | 安装 Flutter Linux 构建工具及兼容的 `libmpv.so.2`。使用 `flutter build linux --release`，保留整个 bundle。 |
| Windows | 在 Windows 上使用 Flutter 和 Visual Studio C++ 工具链构建；将 `libmpv-2.dll` 及其依赖放到可执行文件旁。不能用 Wine 结果替代原生 Windows 验收。 |

macOS 本机构建（先安装 Homebrew mpv）：

```sh
flutter pub get --enforce-lockfile
python3 -m venv .build/mpv-tools
.build/mpv-tools/bin/python -m pip install 'delocate==0.13.0'
PATH="$PWD/.build/mpv-tools/bin:$PATH" bash scripts/prepare_macos_runtime.sh
flutter build macos --release
```

准备脚本将 libmpv 的依赖复制到已忽略的 `macos/HostRuntime/`，只给这些本机库做 ad-hoc 签名；如需换库，先移走旧目录。桌面打包脚本会从已解析的 SDK 和实际运行库收集许可证，并对封装后的制品做独立检查。现有 Android/iOS 更新器不会把 PlayCover IPA 当作原生 Mac 更新。

用 `bash scripts/test_macos_tv_guest.sh BV1xx411c7mD` 可从 TV 首页验证公开视频的首帧、暂停/继续、音量和返回。该测试用单独的沙箱和临时会话，不访问日常登录状态；可替换成其他访客可播的 BV 号。桌面 SDK 预览不等于所有移动能力都有桌面实现，特别是 Linux/Windows 的离线下载。

## 构建

Android Release 构建需要固定发布签名，通过 `VESPER_ANDROID_KEYSTORE_PATH`、
`VESPER_ANDROID_STORE_PASSWORD`、`VESPER_ANDROID_KEY_ALIAS` 和
`VESPER_ANDROID_KEY_PASSWORD` 环境变量提供。CI 使用对应的 GitHub Secrets；
配置缺失时会停止构建。签名迁移与更新契约见
[`doc/app-update-notes.md`](doc/app-update-notes.md)。

```sh
flutter build apk --release --target-platform android-arm64
bash scripts/build_ios_no_codesign.sh
```

Android 默认只构建 `arm64-v8a`。如果修改 Android release 配置，请保持
`android/gradle.properties` 中的 ABI 设置和 `android/app/build.gradle.kts` 的
打包排除规则一致，避免 transitive native plugin 把非 arm64 `.so` 文件带进
最终 APK。

iOS 推荐使用 `bash scripts/build_ios_no_codesign.sh`。如果直接运行 raw
`xcodebuild`，之后需要重新执行 `bash scripts/prepare_flutter_workspace.sh`，
再回到 `flutter analyze`、`flutter test` 或 `flutter run`。

版本发布流水线会同时生成 `*-ios-unsigned.ipa` 和
`*-ios-playcover.ipa`。前者保留未签名应用，供后续使用开发者证书重签；后者使用
macOS ad-hoc 签名，可直接导入 PlayCover，但不能用于 iPhone、iPad 或 Apple TV
真机侧载。PlayCover 产物还会将 Flutter native asset 路径转换为
`@executable_path/Frameworks/...`，避免 Dart FFI framework 在 PlayCover 中解析到
错误的相对路径。

## 验证记录

当前仓库阶段建议至少跑：

```sh
flutter analyze
flutter test
flutter build apk --release --target-platform android-arm64
bash scripts/build_ios_no_codesign.sh
```

涉及目标视频平台 API、播放地址解析或真实播放链路的改动，仍然建议在真机上做一次
端到端 smoke test。公开视频可用性、guest API 返回结构和流媒体可用性都可能在
服务端独立变化。

## 协议

本仓库根目录代码使用 Apache License 2.0 开源，见 [LICENSE](LICENSE)。

Vesper Player packages 是独立的上游依赖，保留各自的许可证、版权声明和项目
边界。使用或分发这些 packages 时，请同时遵守其随包发布的 license 文件。

## 致谢

开发过程中参考了以下开源项目和作者公开资料，用于理解公开视频 API 行为、
登录流程、搜索流程、播放工作流和客户端交互设计：

- [Nemo2011 的公开视频 API 相关项目](https://github.com/Nemo2011/bilibili-api)
- [nICEnnnnnnnLee 的视频下载工具项目](https://github.com/nICEnnnnnnnLee/BilibiliDown)
- [zhw2590582/ArtPlayer](https://github.com/zhw2590582/ArtPlayer)
- [yichengchen 的 tvOS 客户端 demo](https://github.com/yichengchen/ATV-Bilibili-demo)

**本项目没有复制这些项目的源码；相关项目的许可证和版权归原作者所有。**
