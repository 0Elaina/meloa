# 本地工程运行与构建指引

## 1. 本地基线环境

- Flutter: `3.44.4` (stable) / Dart `3.12.2`
- Node.js: `v24.13.0` / pnpm `11.9.0`
- 目标平台: Windows (x64, 系统内置 WebView2 Runtime) / Android

## 2. 首次拉取与完整构建流程

因 `.gitignore` 排除了 Dart 生成文件 (`*.g.dart`, `*.freezed.dart`) 与前端构建产物 (`assets/editor/`), 拉取仓库或切换分支后依次执行:

```powershell
pnpm --dir web_editor install
pnpm --dir web_editor build
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
```

## 3. 日常启动与联调

### 标准离线模式 (与 Release 行为一致)

```powershell
flutter run -d windows
```

### 前端编辑器热更新联调模式 (`web_editor` Vite HMR)

调 Milkdown 样式或 Tailwind 布局时, 另开终端启动 Vite 开发服务, 再通过 `EDITOR_DEV_URL` 启动 Flutter:

```powershell
# 终端 1
pnpm --dir web_editor dev

# 终端 2
flutter run -d windows --dart-define=EDITOR_DEV_URL=http://localhost:5173
```

## 4. 便携数据目录结构 (Windows)

- Debug 模式位于项目根 `./data/` (已被 `.gitignore` 忽略)
- Release / Profile 模式位于可执行文件同级 `./data/` (零 C 盘 `AppData` 写入)

```text
data/
├── meloa.db        # Drift SQLite 元数据与 FTS5 索引
├── settings.json   # 原子写入的便携偏好配置
├── webview2/       # Windows WebView2 独立运行数据目录
├── logs/           # 滚动日志 (meloa.log + 最多 2 个 2MB 归档)
├── temp/           # SQLite 临时文件目录
└── workspace/      # 默认本地工作区目录
```

## 5. Android 构建说明

- `android/gradle.properties` 已配置 `kotlin.incremental=false`, 用于避免 Windows 下项目盘符与 Pub Cache 盘符不同引发的 Kotlin 增量编译报错
- `android/app/src/main/res/xml/network_security_config.xml` 仅对 `127.0.0.1` 放行明文回环通信, 供 WebView 加载本地离线编辑器与文档图片
