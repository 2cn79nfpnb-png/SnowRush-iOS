# 雪境狂飙 SNOWRUSH · iOS 版（未签名 IPA）

原创 3D 开放雪山极限运动游戏《雪境狂飙 SNOWRUSH》的 iOS 壳工程：全屏 WKWebView 离线加载随包内置的单文件 Three.js 写实版游戏（单板 / 双板 / 雪橇 / 滑板 / 雪地摩托五种载具、2K/120fps 档位、实时 FPS 面板、GTA 式开放雪山）。

- `ios/` XcodeGen 工程：`SnowRush/GameViewController.swift`（WKWebView 宿主 + 注入脚本 + 震动反馈 + JS 报错回传）、`SnowRush/AppDelegate.swift`、`SnowRush/web/index.html`（内置游戏，与网页/安卓同源）
- `.github/workflows/build-ios.yml`：macOS 15 runner 上 `xcodebuild` 免签名编译 → 打包 `Payload/` → `SnowRush-unsigned.ipa` → 上传 artifact 并发布 GitHub Release
- 详情见 [`ios/README.md`](ios/README.md)

安装：用 AltStore / SideStore / 爱思助手 / TrollStore 自签安装（免费 Apple ID 7 天有效期）。

## 更新记录

- **ios-v1.1-build2（修复启动闪退）**：移除 `WKPreferences` 上用 KVC 设置 `allowUniversalAccessFromFileURLs` 的私有键——该键实际属于 `WKWebViewConfiguration`，在 `WKPreferences` 上会抛 `NSUnknownKeyException`，导致启动即闪退。单文件 HTML 不需要任何 file:// 跨源权限；同时增加 WebContent 进程被回收后自动重载、未捕获异常写入 `Documents/last_crash.txt` 与系统日志。
