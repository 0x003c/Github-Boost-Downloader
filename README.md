# GitHub Boost

面向国内网络的 GitHub 资源加速下载器。自动探测并选择低延迟的国内加速镜像，内置浏览器可识别并改写 GitHub 链接，支持多线程断点续传、任务管理与新版本检查。

> 当前主要发布 Android 版本，代码保留 Windows / Linux 平台的编译能力。

## 功能特性

### 下载

- **镜像加速**：内置国内 GitHub 加速镜像列表，按可配置并发与超时探测延迟并自动择优；下载失败自动切换次优镜像。可在「加速镜像」页新增、编辑、启停、排序、删除镜像。
- **多线程断点续传**：分段并行下载，支持暂停 / 继续 / 取消 / 重试；无 Range 能力时自动退化为单线程。进度、速度与剩余时间实时展示。
- **仅 GitHub 域名下载**：内置下载只接受 `github.com`、`githubusercontent.com`、`codeload.github.com`（包括被镜像前缀包裹的 GitHub 链接）。其他链接会弹出提示并可跳转系统默认浏览器下载。
- **前台服务通知**：下载任务可通过通知栏暂停 / 继续 / 停止，通知状态与任务状态实时同步。
- **下载记录与更新检查**：保存原链接、仓库、tag/commit、资源名、镜像来源与大小；发现新版本可一键下载。
- **参数可配置**：探测并发（1–16）、请求超时（3–60 秒）、分段数（1–16）、重试次数（0–5）与限速均可调整并持久化；任务详情页展示该任务生效的参数快照与分段可视化。

### 内置浏览器

- 自动识别 GitHub 页面与文件链接，识别到下载类链接时浮出下载横幅。
- 支持接收外部链接与文本分享（Android App Links / `ACTION_SEND`）。

### 外观与语言

- Material 3 Expressive 与 Miuix（HyperOS 风格）两套界面风格，可即时切换。
- 多套配色预设、自定义种子色、Android 12+ 动态取色；浅色 / 深色 / 跟随系统三种模式。
- 简体中文、繁體中文、English 三语界面，默认跟随系统语言。

### 其他

- 下载目录选择、打开文件、分享文件、脱敏日志查看与清理。
- 本地代理支持 HTTP / HTTPS / SOCKS5，可填地址、端口、账号密码并测试连通性。

## 技术栈

| 领域 | 方案 |
| --- | --- |
| 框架 | Flutter 3.50.1 stable / Dart 3.14 |
| 状态管理 | `flutter_riverpod`（Notifier + select 局部重建） |
| UI | Material 3 Expressive 自研主题 + `flutter_miuix` + `dynamic_color` |
| WebView | `flutter_inappwebview`（Android / Windows，Linux 降级为系统浏览器） |
| 浏览器网络加速 | 通过 Cloudflare / Google / 阿里云公共 DoH 解析域名并优选 IP，在本机建立 HTTP CONNECT 代理，加速内置浏览器访问 GitHub 页面 |
| 本地化 | `flutter_localizations` + `intl` + gen-l10n（三语 ARB） |
| 存储 | `shared_preferences`、`flutter_secure_storage`、应用支持目录 JSON 任务库与分段临时文件 |
| 文件能力 | `path_provider`、`open_filex`、`share_plus`、`url_launcher` |
| 网络核心 | 自研 HTTP/1.1 客户端（`dart:io` Socket / SecureSocket），支持直连、HTTP CONNECT、SOCKS5 与 Range 分段，不依赖 dio |
| Android | Kotlin MethodChannel、前台下载服务、MediaStore 导出、自适应图标与单色主题图标 |

分层结构：网络核心 → 数据仓库与服务 → 下载引擎 → 状态层 → UI / 平台层。

```mermaid
flowchart TD
  SET[设置与本地化] --> UI[UI: 下载 / 浏览器 / 设置]
  UI --> DL[下载状态层]
  UI --> MS[镜像服务: 并发探测与择优]
  UI --> UC[更新检查]
  UI --> DNS[浏览器加速: 公共 DoH 优选 IP]
  DL --> ENG[下载引擎: 分段 / 重试 / 超时]
  ENG --> NET[HTTP 核心: 直连 / CONNECT / SOCKS5 / 本机加速代理]
  MS --> NET
  UC --> NET
  DNS --> NET
  ENG --> REPO[任务 JSON + 分段文件]
  ENG --> PLAT[Android 前台服务 / MediaStore]
```

关键实现要点：探测并发受控、进度 300ms 节流、分段文件独立写入并在合并阶段校正、设置写入采用防抖与原子写、网络错误区分可重试与不可重试、暂停采用协作取消并在超时后强制断开、Token 与密码仅存安全存储且日志脱敏。

## 目录结构

```
lib/
├── main.dart / app.dart              # 初始化、主题与语言装配、底部导航、返回分发
├── core/                             # URL 解析、格式化、日志、HTTP 与代理核心、DoH
├── data/                             # 设置 / 任务 / 镜像模型与持久化仓库
├── services/                         # 镜像择优、GitHub API、更新检查
├── download/                         # 分段规划、Isolate worker、下载引擎与状态通知
├── l10n/                             # 三语 ARB 与生成代码
└── ui/                               # 主题、页面（下载 / 详情 / 浏览器 / 镜像 / 设置）与通用控件
android/app/src/main/
├── AndroidManifest.xml               # 权限、App Links、分享接收、服务声明
└── kotlin/.../                       # MainActivity、DownloadService、DnsProxyServer
test/                                 # URL、分段、响应解码、JSON、设置范围测试
```

## 构建与运行

环境要求：Flutter 3.50.1 stable、Android SDK Platform 36、JDK 17 或更高版本。

```bash
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
flutter build apk --release
```

产物位于 `build/app/outputs/flutter-apk/app-release.apk`。

## 测试与验证

单元测试覆盖 URL 解析与镜像改写、分段边界与恢复校验、HTTP 响应解码、JSON 原子写、设置范围夹取与默认回退。`flutter analyze` 无错误，Release APK 已通过真机安装与主要流程冒烟验证。

## 鸣谢

本项目基于 Flutter 与 Riverpod 构建，并使用了 flutter_miuix、flutter_inappwebview、dynamic_color、intl、url_launcher、share_plus、open_filex、path_provider、shared_preferences、flutter_secure_storage 与 crypto 等开源项目，感谢它们的维护者；同时感谢 Cloudflare、Google 与阿里云提供的公共 DoH 服务，以及为开源社区提供加速的公共镜像服务。
