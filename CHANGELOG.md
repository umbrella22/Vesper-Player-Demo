# Changelog

## [1.19.1](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.19.0...vesper_media-v1.19.1) (2026-12-30)


### Bug Fixes

* **app:** 避免历史或设置读取失败阻塞首页，忽略页面关闭后的异步结果 ([c514894](https://github.com/umbrella22/Vesper-Player-Demo/commit/c51489488e4b0a611cb63df97a5d111aaa8f1379))
* **playback:** 处理画中画配置失败，查询异常时重试一次 ([39a0fbe](https://github.com/umbrella22/Vesper-Player-Demo/commit/39a0fbe91083d4fb663684beda5a71481014117d))
* **ui:** 消除首页玻璃导航的重复渐隐并同步弹层主题 ([3b3b5ed](https://github.com/umbrella22/Vesper-Player-Demo/commit/3b3b5eda347b92e2518c3b70b46f19e9395f21f6))


### Dependencies

* **app:** 升级 Vesper 0.16.0 和 Liquid Glass 1.35.0 并迁移底部弹层 ([c3a3e32](https://github.com/umbrella22/Vesper-Player-Demo/commit/c3a3e3237e1ad69fb8618bb234433eb60a4199e8))

## [1.19.0](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.18.4...vesper_media-v1.19.0) (2026-12-06)


### Features

* **desktop:** 接入线上 Vesper 候选并提供普通窗口 TV 客户端 ([9c08b68](https://github.com/umbrella22/Vesper-Player-Demo/commit/9c08b68c611a90dd403ba8189605bc047b6beb8f))
* **release:** 为五个桌面目标打包并在所有制品验证后发布 ([#23](https://github.com/umbrella22/Vesper-Player-Demo/issues/23)) ([bfe5dee](https://github.com/umbrella22/Vesper-Player-Demo/commit/bfe5deedbfe1e1d26c568d480abbee8a7904442e))

## [1.18.4](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.18.3...vesper_media-v1.18.4) (2026-11-24)


### Bug Fixes

* **offline:** 修复 MP4 缓存任务重试并改善缓存空间不足时的提示 ([27291ff](https://github.com/umbrella22/Vesper-Player-Demo/commit/27291ffa34590bac47c35e26724c7d08c518f02d))
* **ui:** 统一分区卡片与收藏夹排版，优化分区抽屉转场 ([320e5ed](https://github.com/umbrella22/Vesper-Player-Demo/commit/320e5ed55c1067595efef5e989ee640c6c5b4c10))


### Dependencies

* **player:** 接入 Vesper 0.11.0 并升级 Flutter 依赖 ([a5a1eb7](https://github.com/umbrella22/Vesper-Player-Demo/commit/a5a1eb7e840c0b232243f196bd9c36e6ab001c03))

## [1.18.3](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.18.2...vesper_media-v1.18.3) (2026-11-19)


### Dependencies

* 升级直连依赖到 pub.dev 最新版本 ([d0cdf11](https://github.com/umbrella22/Vesper-Player-Demo/commit/d0cdf1125930f7f42525bb4a8b94aa78f6b09fbe))


### Documentation

* **readme:** 更新应用截图 ([1ae1b58](https://github.com/umbrella22/Vesper-Player-Demo/commit/1ae1b583bae0031d718d47622557cb6f38b8054a))

## [1.18.2](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.18.1...vesper_media-v1.18.2) (2026-11-10)


### Dependencies

* **qr:** 用 qr 4.x 替换不再维护的 qr_flutter ([d308e4a](https://github.com/umbrella22/Vesper-Player-Demo/commit/d308e4a3eaec5b38c3a3ab1eb07a042a38d18bcf))

## [1.18.1](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.18.0...vesper_media-v1.18.1) (2026-11-10)


### Dependencies

* 升级直连依赖到 pub.dev 最新版本 ([bfb356f](https://github.com/umbrella22/Vesper-Player-Demo/commit/bfb356fb2273682a67c78e8911080a2af758baae))

## [1.18.0](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.17.0...vesper_media-v1.18.0) (2026-10-29)


### Features

* **playback:** 添加舞台控制器和优化布局对齐 ([ba84ae0](https://github.com/umbrella22/Vesper-Player-Demo/commit/ba84ae0f0669f3fde01d1cacbb92674e6d439018))

## [1.17.0](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.16.3...vesper_media-v1.17.0) (2026-10-12)

### Features

* Support awaited Vesper source activation in the player-controller adapter, configure bounded preload budgets, and preserve playback intent and history resume ordering.
* Add Android Dolby audio policy overrides and one recovery attempt per session when a replaceable DASH audio source stalls.
* Show startup timing, native first frame observations, audio capability evidence, and recent playback failures in advanced playback settings.

### Performance Improvements

* Open the playback route immediately while resolving video details, with retryable loading states on phone and TV.
* Warm Bilibili session and transport state and prefetch feed playback responses with bounded concurrency, capacity, and expiry.
* Resolve optional subtitles alongside playback requests with a bounded deadline so slow subtitle requests do not delay playback indefinitely.

### Bug Fixes

* Fence playback resolution and prefetched responses against changes to the login session.
* Refresh generated local DASH manifests during source recovery and use unique manifest paths for overlapping playback requests.
* Preserve manual seek and play/pause intent across source activation and recovery, and reject stale recovery callbacks.
* Use shared responsive typography for mobile video card and playback titles.

### Dependencies

* Upgrade all Vesper Flutter packages, Android performance diagnostics, and iOS VesperPlayerKit pins to 0.9.1.
* Update Material, Cupertino, liquid_glass_widgets, package_info_plus, cached_network_image, flutter_cache_manager, and compatible transitive dependencies; align the minimum Dart version with Dart 3.13.
* Update Gradle to 9.8.1 and Kotlin to 2.4.21, with AGP 9.4.1 and AndroidX Core KTX 1.19.1.
* Update CI to Flutter 3.47.7 and current stable GitHub Actions, preserving basic Gradle caching.

### Validation

* Local Flutter 3.47.6 / Dart 3.13.5 analysis and all 844 tests passed. iOS Debug and Release unsigned device builds passed, including Release performance-diagnostics exclusion.
* Local Android APK validation remains blocked by distribution and dependency-cache availability. Flutter 3.47.7 CI and device playback, download, and DLNA acceptance are pending at tag creation.

## [1.16.3](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.16.2...vesper_media-v1.16.3) (2026-09-24)

### Bug Fixes

* Open fullscreen quality and danmaku settings from the right, with fixed headers and theme-blue controls.
* Match library tabs to the home page's liquid-glass appearance through shared tab styling.
* Refresh portrait playback selections immediately when quality or codec settings change while playback is paused.
* Continue history pagination when cloud records overlap with local history, using shared identity and merge rules on mobile and TV.
* Restore the last successfully saved theme and danmaku settings after failed writes without overwriting newer edits or notifying disposed controllers.
* Respect reduced-motion preferences in all cache drawers through a shared readable drawer container.

## [1.16.2](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.16.1...vesper_media-v1.16.2) (2026-09-21)

### Bug Fixes

* Let phone inline video fill its safe area and remove the extra black padding around the player.
* Keep engagement action backgrounds transparent and highlight only selected icons, labels, and counts.

## [1.16.1](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.16.0...vesper_media-v1.16.1) (2026-09-21)

### Bug Fixes

* Restore the bottom search bar's expand and collapse animations by preserving the glass tab bar's animation state when switching modes.
* Fix iOS release builds by aligning the performance diagnostics host's VesperPlayerKit dependency and SwiftPM locks with the resolved 0.6.4 player packages.

## [1.16.0](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.15.0...vesper_media-v1.16.0) (2026-09-21)

### Features

* Use a shared Remix Icon set across mobile, TV, and playback controls, including a custom Vesper Stage skin.
* Add a shared disk image cache for covers and avatars.
* Persist favorite-folder cover selections per account, reuse preview requests, and refresh covers when their source becomes unavailable or is removed.

### Bug Fixes

* Keep inline playback at its intended width on Android devices with large display corner radii, including the layout issue reported on Xiaomi 15.
* Keep sheets and playback drawers above the keyboard so focused inputs remain visible and scrollable.
* Improve the readability and keyboard layout of the favorite-folder creation sheet.

### Dependencies

* Upgrade the resolved Vesper Flutter packages to 0.6.4 and require vesper_player_ui 0.6.4 for Stage skin support.
* Add cached_network_image and flutter_cache_manager for shared image caching.

## [1.15.0](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.14.0...vesper_media-v1.15.0) (2026-09-20)


### Features

* **updates:** add GitHub release updates for Android and PlayCover ([f9c51a4](https://github.com/umbrella22/Vesper-Player-Demo/commit/f9c51a45a91a36b557d0045dbef40c1defd8c93a))

### Android signing migration

Android releases now use a dedicated, fixed release signing key. Older APKs were
signed with temporary debug keys, so Android cannot install 1.15.0 over those
versions. The first migration requires a manual reinstall, which removes local
app data, including account state, settings, and cached videos. Subsequent
releases will use the same release key and support updates in place.

## [1.14.0](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.13.1...vesper_media-v1.14.0) (2026-09-20)

### Features

* Add portrait-aware playback layouts, content-based fullscreen orientation, and video-only Android picture-in-picture presentation.
* Add mobile favorite-folder cards using each folder's first video cover, folder selection, and single-item and batch favorite management.
* Add a compact danmaku entry with a keyboard input sheet, danmaku selection and local blocking, and shared comment-like state.
* Display HDR and Dolby Vision source metadata, playback capability, and output confirmation separately.

### Bug Fixes

* Return from nested comment threads to the comment list before leaving playback.
* Align danmaku rendering, clipping, and hit testing with the SDK's actual video content rectangle.
* Add vertical spacing around the danmaku entry and remove exposed gray backgrounds behind the playback panel's rounded corners.

### Dependencies

* Upgrade Vesper Flutter packages and native dependency pins to 0.6.2.
* Update flutter_secure_storage to 11.2.0, liquid_glass_widgets to 1.6.2, and resolved transitive dependencies.

### Documentation

* Document Bilibili interaction contracts, favorites and HDR behavior, and portrait playback integration with Vesper 0.6.2.

## [1.12.2](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.12.1...vesper_media-v1.12.2) (2026-09-04)


### Bug Fixes

* **performance:** reduce high-density danmaku jank ([8facbea](https://github.com/umbrella22/Vesper-Player-Demo/commit/8facbea446a26f524cd1781e97dd546b1ac0f4cf))

## [1.12.1](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.12.0...vesper_media-v1.12.1) (2026-09-04)


### Bug Fixes

* **performance:** integrate optional diagnostics tooling ([34af094](https://github.com/umbrella22/Vesper-Player-Demo/commit/34af0942db22f494213b342d608465a75c00e9fa))


### Performance Improvements

* **danmaku:** bound overlay rendering work ([b67b33b](https://github.com/umbrella22/Vesper-Player-Demo/commit/b67b33ba525361ca0a262b433a22ab36baf51822))

## [1.12.0](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.11.0...vesper_media-v1.12.0) (2026-09-02)


### Features

* add resilient startup and persistent player settings ([e4319a6](https://github.com/umbrella22/Vesper-Player-Demo/commit/e4319a6a6393ee95c486bb42192fc4cce33d06a8))
* add segmented advanced danmaku support ([9deb270](https://github.com/umbrella22/Vesper-Player-Demo/commit/9deb270ed44be3a3b1f8f1f23c44b278bd64f37f))
* integrate danmaku with player controls ([6b57d42](https://github.com/umbrella22/Vesper-Player-Demo/commit/6b57d4236da709bef651a0bc802309326c61a51b))


### Documentation

* describe danmaku runtime and safety boundaries ([8a09400](https://github.com/umbrella22/Vesper-Player-Demo/commit/8a09400edfb8a9ece3b688451df6a0b609014a89))

## [1.11.0](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.10.2...vesper_media-v1.11.0) (2026-08-31)


### Features

* Add support for optional audio-only sources in media playback ([2157da5](https://github.com/umbrella22/Vesper-Player-Demo/commit/2157da5a746f049334b9886b5e1a60608576edcf))
* enhance BiliServices tests with new probe timeout and abort scenarios ([78198a8](https://github.com/umbrella22/Vesper-Player-Demo/commit/78198a877c9acd74c7fd58c14c0f1ea54edce372))
* enhance media glass sheets with readable surfaces ([1cfa4d9](https://github.com/umbrella22/Vesper-Player-Demo/commit/1cfa4d9593b18be55421591095408566bc279a27))
* Enhance offline cache management and playback features ([f9e3542](https://github.com/umbrella22/Vesper-Player-Demo/commit/f9e3542d026bf4b5c0d2c79fbb9b92c56a0f35e5))
* enhance playback view model with comments and related videos functionality ([cda514d](https://github.com/umbrella22/Vesper-Player-Demo/commit/cda514da417c0ecfbf6910a585ccbbe46d6f8aad))
* Enhance TuningOptionButton with supporting text and accessibility features ([ef1641a](https://github.com/umbrella22/Vesper-Player-Demo/commit/ef1641a55a0f610aadadb81990e3db92424fce51))
* Enhance TV mode functionality and UI responsiveness ([d9088aa](https://github.com/umbrella22/Vesper-Player-Demo/commit/d9088aa747912e9b1ac43b2b77198e8b0d050f60))
* Implement playback recovery mechanism and comment replies loading ([c4d0f1f](https://github.com/umbrella22/Vesper-Player-Demo/commit/c4d0f1f314c807ab4b50b2a7e58bf32c243504fc))
* integrate liquid glass widgets for enhanced UI effects ([559295d](https://github.com/umbrella22/Vesper-Player-Demo/commit/559295d32b66261360ac8db13378b6b78ea6ea03))
* media playback architecture and enhance engagement capabilities ([dd0cb9a](https://github.com/umbrella22/Vesper-Player-Demo/commit/dd0cb9a8ac7f6f9a16cd929e47dbdad97e794b73))
* Refactor Bili UI mode handling and add offline download capabilities ([40e5634](https://github.com/umbrella22/Vesper-Player-Demo/commit/40e563412cbd32fe96fc5ea11abe8ae1dfea68c8))
* sdk修正 ([ddf9583](https://github.com/umbrella22/Vesper-Player-Demo/commit/ddf958391092f09538e62fdc23e6748f84bb92db))
* **tv:** enhance layout and caching for TV home page ([b363141](https://github.com/umbrella22/Vesper-Player-Demo/commit/b363141c4f10eac5cbf0c4339ccecff3df7db543))
* 优化 HTTP 请求头的可变性管理 ([3a1005d](https://github.com/umbrella22/Vesper-Player-Demo/commit/3a1005d264e1782742b9ea899014788fbf58680a))
* 优化播放上下文标签的布局和间距，增加测试用例 ([f4e1de6](https://github.com/umbrella22/Vesper-Player-Demo/commit/f4e1de6399433fb52964588df6b81068c421faa4))
* 引入 AppGlassScaffold 以替代 GlassScaffold，增强组件一致性并更新相关测试 ([fadee32](https://github.com/umbrella22/Vesper-Player-Demo/commit/fadee329e8b1a3bf6304e5d5e7cd7dcce3dbd482))
* 更新 Gradle 版本至 9.6.0，并调整 SDK 包装器分发管理 ([c54ed24](https://github.com/umbrella22/Vesper-Player-Demo/commit/c54ed240acae59eced1f2157dc5a37c12702b8e1))
* 更新 TV 页面逻辑，优化返回键处理和搜索框聚焦功能 ([762cc07](https://github.com/umbrella22/Vesper-Player-Demo/commit/762cc072a941cf66f488120acc84dd17d4e3fc52))
* 更新子模块 ([2cd5bc4](https://github.com/umbrella22/Vesper-Player-Demo/commit/2cd5bc4b361cb4a99664c25550e9661b407a3b59))
* 更新系统 UI 模式，支持边缘到边缘的覆盖恢复 ([17976a9](https://github.com/umbrella22/Vesper-Player-Demo/commit/17976a979a0f19d33426fa90471c932faf644a89))
* 添加 iOS 发布 IPA 工作流并更新 Android APK 构建逻辑 ([62eff7e](https://github.com/umbrella22/Vesper-Player-Demo/commit/62eff7e4a673707a10e875ba1bd1d7435b7cffac))
* 添加对 HCPP 平台支持的检测，更新相关逻辑和测试用例 ([10cb2a7](https://github.com/umbrella22/Vesper-Player-Demo/commit/10cb2a7c5459f32c0a257427f993a3cfdfc16edd))
* 添加对 TextureView 播放的支持，优化 Android 设备的播放兼容性 ([0356811](https://github.com/umbrella22/Vesper-Player-Demo/commit/0356811256b725322af0b8a42646aadd2b30c7f9))
* 添加对未知下载状态的支持 ([c628171](https://github.com/umbrella22/Vesper-Player-Demo/commit/c628171b0838eecccdb2f92db0c018b826419cec))
* 添加应用版本号读取功能，更新设置和 TV 页面以显示版本信息 ([0f6a386](https://github.com/umbrella22/Vesper-Player-Demo/commit/0f6a3862ab5ca8d705e947ffc92b358bd4f063ef))
* 添加源归一化插件支持，更新相关配置和依赖 ([927118e](https://github.com/umbrella22/Vesper-Player-Demo/commit/927118e34e34f37f070da9484db20a1401f16f32))
* 添加系统展示相关功能，更新 UI 样式和方向设置 ([24c657d](https://github.com/umbrella22/Vesper-Player-Demo/commit/24c657d2f7e880ac765fa20b561625b57baa8f76))
* 重构代码 ([e0b565f](https://github.com/umbrella22/Vesper-Player-Demo/commit/e0b565f74ed6f870c8595cd4ae90ec6d4ee9246c))


### Bug Fixes

* dep upgrade ([2c7386d](https://github.com/umbrella22/Vesper-Player-Demo/commit/2c7386d288918eb8aea1b7314b08b1fae95598dd))
* unify TV video selection and shared services ([7f983d1](https://github.com/umbrella22/Vesper-Player-Demo/commit/7f983d14e0d2e9626610cd7dac4a703fd7fe2332))
* update BiliQrLoginController tests to use value property for pollResult and errorMessage ([78198a8](https://github.com/umbrella22/Vesper-Player-Demo/commit/78198a877c9acd74c7fd58c14c0f1ea54edce372))
* upgrade Vesper SDK and dependencies ([1c75e80](https://github.com/umbrella22/Vesper-Player-Demo/commit/1c75e80e553aff20de761beba531f3b8d62b427c))
* 修复构建顺序问题 ([90fa00a](https://github.com/umbrella22/Vesper-Player-Demo/commit/90fa00afe293922e36e5a078af7ba4305dbdfb63))
* 修复样式错误 ([aec64a6](https://github.com/umbrella22/Vesper-Player-Demo/commit/aec64a63ce9f6db6550a1ec0c43968c0e25c7ef9))
* 更新 SDK 并修复 Android FFmpeg 构建 ([c95a4ed](https://github.com/umbrella22/Vesper-Player-Demo/commit/c95a4ed1a448bc559a8fcb669a5194e5297ed83b))
* 更新依赖 ([f9b5eb8](https://github.com/umbrella22/Vesper-Player-Demo/commit/f9b5eb871496070e90da1d60706ccd371a89279a))
* 更新工作流以支持通过 Release Please 创建的标签构建 Android 发布 APK ([58b7e85](https://github.com/umbrella22/Vesper-Player-Demo/commit/58b7e851fdbd2d1d086afa346507985448af7447))

## [1.10.2](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.10.1...vesper_media-v1.10.2) (2026-08-31)


### Bug Fixes

* unify TV video selection and shared services ([7f983d1](https://github.com/umbrella22/Vesper-Player-Demo/commit/7f983d14e0d2e9626610cd7dac4a703fd7fe2332))

## [1.10.1](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.10.0...vesper_media-v1.10.1) (2026-08-31)


### Bug Fixes

* upgrade Vesper SDK and dependencies ([1c75e80](https://github.com/umbrella22/Vesper-Player-Demo/commit/1c75e80e553aff20de761beba531f3b8d62b427c))

## [1.10.0](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.9.1...vesper_media-v1.10.0) (2026-08-19)


### Features

* Add support for optional audio-only sources in media playback ([2157da5](https://github.com/umbrella22/Vesper-Player-Demo/commit/2157da5a746f049334b9886b5e1a60608576edcf))
* enhance media glass sheets with readable surfaces ([1cfa4d9](https://github.com/umbrella22/Vesper-Player-Demo/commit/1cfa4d9593b18be55421591095408566bc279a27))


### Bug Fixes

* dep upgrade ([2c7386d](https://github.com/umbrella22/Vesper-Player-Demo/commit/2c7386d288918eb8aea1b7314b08b1fae95598dd))

## [1.9.1](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.9.0...vesper_media-v1.9.1) (2026-08-12)


### Bug Fixes

* 修复样式错误 ([aec64a6](https://github.com/umbrella22/Vesper-Player-Demo/commit/aec64a63ce9f6db6550a1ec0c43968c0e25c7ef9))

## [1.9.0](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.8.0...vesper_media-v1.9.0) (2026-08-11)


### Features

* Enhance TuningOptionButton with supporting text and accessibility features ([ef1641a](https://github.com/umbrella22/Vesper-Player-Demo/commit/ef1641a55a0f610aadadb81990e3db92424fce51))
* media playback architecture and enhance engagement capabilities ([dd0cb9a](https://github.com/umbrella22/Vesper-Player-Demo/commit/dd0cb9a8ac7f6f9a16cd929e47dbdad97e794b73))


### Bug Fixes

* 更新依赖 ([f9b5eb8](https://github.com/umbrella22/Vesper-Player-Demo/commit/f9b5eb871496070e90da1d60706ccd371a89279a))

## [1.8.0](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.7.0...vesper_media-v1.8.0) (2026-08-11)


### Features

* sdk修正 ([ddf9583](https://github.com/umbrella22/Vesper-Player-Demo/commit/ddf958391092f09538e62fdc23e6748f84bb92db))
* 重构代码 ([e0b565f](https://github.com/umbrella22/Vesper-Player-Demo/commit/e0b565f74ed6f870c8595cd4ae90ec6d4ee9246c))

## [1.7.0](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.6.0...vesper_media-v1.7.0) (2026-08-04)


### Features

* Enhance TV mode functionality and UI responsiveness ([d9088aa](https://github.com/umbrella22/Vesper-Player-Demo/commit/d9088aa747912e9b1ac43b2b77198e8b0d050f60))

## [1.6.0](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.5.1...vesper_media-v1.6.0) (2026-08-03)


### Features

* enhance BiliServices tests with new probe timeout and abort scenarios ([78198a8](https://github.com/umbrella22/Vesper-Player-Demo/commit/78198a877c9acd74c7fd58c14c0f1ea54edce372))


### Bug Fixes

* update BiliQrLoginController tests to use value property for pollResult and errorMessage ([78198a8](https://github.com/umbrella22/Vesper-Player-Demo/commit/78198a877c9acd74c7fd58c14c0f1ea54edce372))

## [1.5.1](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.5.0...vesper_media-v1.5.1) (2026-08-02)


### Bug Fixes

* 修复构建顺序问题 ([90fa00a](https://github.com/umbrella22/Vesper-Player-Demo/commit/90fa00afe293922e36e5a078af7ba4305dbdfb63))

## [1.5.0](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.4.1...vesper_media-v1.5.0) (2026-08-02)


### Features

* 添加 iOS 发布 IPA 工作流并更新 Android APK 构建逻辑 ([62eff7e](https://github.com/umbrella22/Vesper-Player-Demo/commit/62eff7e4a673707a10e875ba1bd1d7435b7cffac))

## [1.4.1](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.4.0...vesper_media-v1.4.1) (2026-07-31)


### Bug Fixes

* 更新工作流以支持通过 Release Please 创建的标签构建 Android 发布 APK ([58b7e85](https://github.com/umbrella22/Vesper-Player-Demo/commit/58b7e851fdbd2d1d086afa346507985448af7447))

## [1.4.0](https://github.com/umbrella22/Vesper-Player-Demo/compare/vesper_media-v1.3.2...vesper_media-v1.4.0) (2026-07-31)


### Features

* Enhance offline cache management and playback features ([f9e3542](https://github.com/umbrella22/Vesper-Player-Demo/commit/f9e3542d026bf4b5c0d2c79fbb9b92c56a0f35e5))
* enhance playback view model with comments and related videos functionality ([cda514d](https://github.com/umbrella22/Vesper-Player-Demo/commit/cda514da417c0ecfbf6910a585ccbbe46d6f8aad))
* Implement playback recovery mechanism and comment replies loading ([c4d0f1f](https://github.com/umbrella22/Vesper-Player-Demo/commit/c4d0f1f314c807ab4b50b2a7e58bf32c243504fc))
* integrate liquid glass widgets for enhanced UI effects ([559295d](https://github.com/umbrella22/Vesper-Player-Demo/commit/559295d32b66261360ac8db13378b6b78ea6ea03))
* Refactor Bili UI mode handling and add offline download capabilities ([40e5634](https://github.com/umbrella22/Vesper-Player-Demo/commit/40e563412cbd32fe96fc5ea11abe8ae1dfea68c8))
* **tv:** enhance layout and caching for TV home page ([b363141](https://github.com/umbrella22/Vesper-Player-Demo/commit/b363141c4f10eac5cbf0c4339ccecff3df7db543))
* 优化 HTTP 请求头的可变性管理 ([3a1005d](https://github.com/umbrella22/Vesper-Player-Demo/commit/3a1005d264e1782742b9ea899014788fbf58680a))
* 优化播放上下文标签的布局和间距，增加测试用例 ([f4e1de6](https://github.com/umbrella22/Vesper-Player-Demo/commit/f4e1de6399433fb52964588df6b81068c421faa4))
* 引入 AppGlassScaffold 以替代 GlassScaffold，增强组件一致性并更新相关测试 ([fadee32](https://github.com/umbrella22/Vesper-Player-Demo/commit/fadee329e8b1a3bf6304e5d5e7cd7dcce3dbd482))
* 更新 Gradle 版本至 9.6.0，并调整 SDK 包装器分发管理 ([c54ed24](https://github.com/umbrella22/Vesper-Player-Demo/commit/c54ed240acae59eced1f2157dc5a37c12702b8e1))
* 更新 TV 页面逻辑，优化返回键处理和搜索框聚焦功能 ([762cc07](https://github.com/umbrella22/Vesper-Player-Demo/commit/762cc072a941cf66f488120acc84dd17d4e3fc52))
* 更新子模块 ([2cd5bc4](https://github.com/umbrella22/Vesper-Player-Demo/commit/2cd5bc4b361cb4a99664c25550e9661b407a3b59))
* 更新系统 UI 模式，支持边缘到边缘的覆盖恢复 ([17976a9](https://github.com/umbrella22/Vesper-Player-Demo/commit/17976a979a0f19d33426fa90471c932faf644a89))
* 添加对 HCPP 平台支持的检测，更新相关逻辑和测试用例 ([10cb2a7](https://github.com/umbrella22/Vesper-Player-Demo/commit/10cb2a7c5459f32c0a257427f993a3cfdfc16edd))
* 添加对 TextureView 播放的支持，优化 Android 设备的播放兼容性 ([0356811](https://github.com/umbrella22/Vesper-Player-Demo/commit/0356811256b725322af0b8a42646aadd2b30c7f9))
* 添加对未知下载状态的支持 ([c628171](https://github.com/umbrella22/Vesper-Player-Demo/commit/c628171b0838eecccdb2f92db0c018b826419cec))
* 添加应用版本号读取功能，更新设置和 TV 页面以显示版本信息 ([0f6a386](https://github.com/umbrella22/Vesper-Player-Demo/commit/0f6a3862ab5ca8d705e947ffc92b358bd4f063ef))
* 添加源归一化插件支持，更新相关配置和依赖 ([927118e](https://github.com/umbrella22/Vesper-Player-Demo/commit/927118e34e34f37f070da9484db20a1401f16f32))
* 添加系统展示相关功能，更新 UI 样式和方向设置 ([24c657d](https://github.com/umbrella22/Vesper-Player-Demo/commit/24c657d2f7e880ac765fa20b561625b57baa8f76))


### Bug Fixes

* 更新 SDK 并修复 Android FFmpeg 构建 ([c95a4ed](https://github.com/umbrella22/Vesper-Player-Demo/commit/c95a4ed1a448bc559a8fcb669a5194e5297ed83b))
