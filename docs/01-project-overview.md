# 项目概览

## 1. 产品定位与约束

- **产品形态**: 纯客户端离线 Markdown 编辑器 (类 Typora 体验), 不部署独立后端服务.
- **应用标识**: 显示名 `Meloa`, 包名 `com.nep.meloa`.
- **目标平台**:
  - **Windows**: 便携式绿色版 (解压即用, 所有运行数据落盘程序同级 `./data/`, 不污染 C 盘 `AppData`).
  - **Android**: 移动端写作与浏览, 默认提供应用私有工作区并通过 SAF 与外部目录/文件互通.
- **核心原则**: 不重复造轮子, 保持轻量低运维复杂度; 项目文案与文档统一中文半角符号.

## 2. 技术栈总览

### Flutter 端 (Dart `3.12.2` / Flutter `3.44.4`)

| 分类 | 依赖包 | 用途与选型理由 |
| --- | --- | --- |
| WebView 宿主 | `flutter_inappwebview` | 统一承载 Windows WebView2 与 Android Chromium WebView, 支持自定义 `userDataFolder` 与 JS 双向通信 |
| 状态与 DI | `flutter_riverpod`, `riverpod_annotation`, `riverpod_generator`, `riverpod_lint` | 编译期安全的状态管理与依赖注入一体化, 适配多标签与异步文件 I/O |
| 本地数据库 | `drift`, `drift_flutter`, `drift_dev` | 类型安全 SQLite ORM, 通过 Dart Native Build Hooks 原生支持双端与 FTS5 全文搜索 (不使用 `sqlite3_flutter_libs`) |
| 模型序列化 | `freezed`, `freezed_annotation`, `json_serializable`, `json_annotation` | 不可变实体, `settings.json` 读写与 WebView 桥接协议强类型编解码 |
| 桌面窗口 | `window_manager` | Windows 自定义无边框标题栏, 窗口尺寸位置记忆与关闭前未保存拦截 |
| 文件与目录 | `file_picker`, `saf_util`, `saf_stream`, `path`, `path_provider`, `watcher` | Windows 本地文件系统直接读写与目录监听, Android SAF 持久化授权与流式读写 |
| 导出打印 | `printing` | 配合 HTML/WebView 管线提供独立 PDF 导出与系统打印 |
| 日志与检查 | `logger`, `flutter_lints` | 结构化日志与官方标准 Lint 规则 |
| 界面与本地化 | `flutter_localizations` (Material 3), `lucide_icons_flutter`, `flutter_animate` | 多主题语义 Token, 现代字体排版栈, 细线条图标, 声明式微动效与系统组件中文化 (`zh_CN`) |

### 前端编辑器子包 (`web_editor/`, Node `v24` / pnpm `11`)

| 分类 | 依赖包 | 用途 |
| --- | --- | --- |
| 构建工具 | `vite`, `typescript` | 将编辑器离线打包输出到 `assets/editor/` (不入 Git) |
| 样式引擎 | `tailwindcss`, `@tailwindcss/vite` | Tailwind CSS v4 原生 Vite 插件, 驱动编辑器画布与自定义工具层极简主题样式 |
| 所见即所得内核 | `@milkdown/crepe` | 基于 ProseMirror + Remark, 开箱提供 GFM 表格, KaTeX 数学公式, CodeMirror 6 代码块高亮, 图片块与极简主题定制 |
| 源码模式 | `@codemirror/view`, `@codemirror/lang-markdown` (复用 Crepe 内置 CodeMirror 6) | 支持 `Ctrl+/` 无缝切换纯文本 Markdown 源码编辑 |
| 图表扩展 | `mermaid` | 离线渲染 Mermaid 代码块为矢量图表 |

## 3. 系统架构与模块拓扑

```mermaid
flowchart TD
    UI["Flutter 自适应外壳 (Windows 桌面 / Android 移动)"]
    Router["Feature 模块层: workspace / tabs / editor / search / export / settings"]
    Bridge["EditorBridge (JS Handler + 本地回环 HttpServer 127.0.0.1)"]
    WebView["flutter_inappwebview (Milkdown Crepe + CodeMirror 6 + Mermaid)"]
    FS["FileSystemAdapter (Windows dart:io / Android 私有目录 + SAF)"]
    DB["Drift SQLite (元数据 + FTS5 索引) & settings.json"]
    Disk["本地磁盘 .md 文件与 ./assets/ 图片"]

    UI --> Router
    Router --> Bridge
    Router --> FS
    Router --> DB
    Bridge <--> WebView
    Bridge --> FS
    FS <--> Disk
```

### 目录结构规划

```text
meloa/
├── lib/
│   ├── main.dart
│   ├── app/                      # MaterialApp, 主题 Token, 双端根外壳布局
│   ├── core/
│   │   ├── paths/                # AppPaths (Windows ./data/ 便携路径 / Android 私有目录)
│   │   ├── storage/              # Drift 数据库定义, settings.json 读写
│   │   ├── fs/                   # FileSystemAdapter 抽象 (dart:io 与 Android SAF 统一接口)
│   │   ├── server/               # 127.0.0.1 回环静态与图片资源服务 (会话 Token 校验)
│   │   └── utils/                # 日志, 常量, 错误类型
│   └── features/
│       ├── workspace/            # 工作区管理, 文件树, 目录监听
│       ├── tabs/                 # 多标签页状态, 未保存标记, 会话恢复
│       ├── editor/               # WebView 容器, Dart/JS 桥接协议, 大纲提取, 源码切换
│       ├── search/               # 工作区 FTS5 增量索引与跨文件检索, 文档内查找替换
│       ├── export/               # HTML / PDF 导出管线
│       └── settings/             # 外观主题, 编辑器偏好, 图片存放策略
├── web_editor/                   # pnpm + Vite + TypeScript 前端编辑器子包
│   ├── src/
│   ├── package.json
│   └── vite.config.ts
├── assets/
│   └── editor/                   # web_editor 构建产物输出目录 (.gitignore 忽略)
└── docs/                         # 长期设计文档
```

## 4. 关键架构决策摘要

1. **文档正文与元数据解耦**: 磁盘 `.md` 文件始终是唯一真相源; Drift SQLite 只存工作区记录, 最近打开, 会话标签与 FTS5 索引, 索引按文件修改时间 (`mtime`) 增量刷新.
2. **单 WebView 实例复用**: 全局仅常驻 1 个 `InAppWebView` 实例, 切换标签时由 Flutter 侧保存当前标签未保存草稿, 滚动位置与编辑模式快照, 再将目标文档注入同一 WebView, 兼顾低内存与 Android 稳定性.
3. **本地回环服务统一资源访问**: Flutter 启动后在 `127.0.0.1` 绑定系统随机空闲端口并生成随机 Token, WebView 通过该回环地址加载 `assets/editor/` 与当前文档相对路径图片, 解决 `file://` 下的 ES Module/字体跨域限制与 Android SAF 图片流式读取问题; 粘贴图片直接由 WebView 经该回环接口写入当前文档相对 `./assets/` 目录.
4. **Windows 便携目录闭环**: 通过 `Platform.resolvedExecutable` 定位程序目录并创建 `./data/`, 集中存放 `meloa.db`, `settings.json`, `webview2/` 与 `logs/`, 彻底避免写入 C 盘 `AppData`.
5. **双端解耦与验证节奏**: 所有平台差异统一收口在 `AppPaths` 与 `FileSystemAdapter`, 日常以 Windows 快速迭代验证, 在关键里程碑节点做 Android 真机/模拟器联调验收.
