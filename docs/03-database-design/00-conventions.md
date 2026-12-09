# 数据库与建表通用约定

## 引擎与便携路径

- 数据库引擎: SQLite 3 (通过 `drift` + `drift_flutter` Dart Native Build Hooks 绑定)
- 存储定位: 仅存储本地辅助元数据与全文搜索索引, 磁盘 `.md` 文件始终为文档正文唯一真相源
- 数据文件路径:
  - Windows Debug: 项目根 `./data/meloa.db`
  - Windows Release/Profile: 可执行文件同级 `./data/meloa.db`
  - Android: 应用私有目录 `meloa.db`
- 临时目录: 固定绑定至 `AppPaths.tempDir` (`./data/temp/`), 避免 SQLite 污染 Windows 系统 `Temp`

## 连接参数 (PRAGMA)

- `PRAGMA foreign_keys = ON`: 强制启用外键级联一致性
- `PRAGMA journal_mode = WAL`: 启用预写日志提升并发读写性能
- `PRAGMA synchronous = NORMAL`: WAL 模式下平衡写入性能与断电安全

## 命名与类型约定

- 表名与列名采用全小写蛇形命名 (`snake_case`)
- 主键统一命名为 `id` (`INTEGER PRIMARY KEY AUTOINCREMENT`)
- 整数枚举字段在 `lib/core/db/db_constants.dart` 中集中维护常量并在本文档写全映射
- 时间字段采用 Drift `DateTimeColumn` (Unix 时间戳秒级整数存储); 文件修改时间比对字段 `modified_at_ms` 采用毫秒级整数避免精度丢失
