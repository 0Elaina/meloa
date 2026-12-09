# 工作区与会话表

## workspaces 表

存储用户已打开或收藏的工作区根目录记录 (兼容 Windows 本地路径与 Android SAF URI)

**字段**

| 字段名 | 类型 | 约束 | 说明 |
| --- | --- | --- | --- |
| id | INTEGER | PK, AUTO_INCREMENT | 主键 |
| name | TEXT | NOT NULL | 工作区显示名称 |
| root_path | TEXT | UNIQUE, NOT NULL | 工作区根目录路径或 Android SAF URI |
| storage_kind | INTEGER | NOT NULL, DEFAULT 0 | 存储类型 (0=本地文件系统路径, 1=Android SAF URI) |
| last_opened_at | INTEGER | NOT NULL | 最近打开时间 (Unix 秒) |
| created_at | INTEGER | NOT NULL | 首次添加时间 (Unix 秒) |

**索引**

| 索引名 | 类型 | 字段 | 理由 |
| --- | --- | --- | --- |
| sqlite_autoindex_workspaces_root_path | 唯一 | root_path | 防止重复添加同一工作区 + 按路径快速查重 |
| idx_workspaces_last_opened | 普通 | last_opened_at | 启动时按最近打开时间倒序列出工作区 |

**关系**

| 关系 | 目标表 | 外键字段 | 说明 |
| --- | --- | --- | --- |
| 1:N | recent_files | workspace_id | 工作区删除时最近文件记录外键置空 |
| 1:N | open_tabs | workspace_id | 工作区删除时级联清理对应标签会话 |
| 1:N | indexed_documents | workspace_id | 工作区删除时级联清理全文索引元数据 |

**建表 SQL**

```sql
CREATE TABLE workspaces (
  id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  root_path TEXT NOT NULL UNIQUE,
  storage_kind INTEGER NOT NULL DEFAULT 0,
  last_opened_at INTEGER NOT NULL,
  created_at INTEGER NOT NULL
);

CREATE INDEX idx_workspaces_last_opened ON workspaces (last_opened_at);
```

## recent_files 表

存储用户最近打开的 Markdown 文档记录, 供欢迎页与快捷切换列表展示

**字段**

| 字段名 | 类型 | 约束 | 说明 |
| --- | --- | --- | --- |
| id | INTEGER | PK, AUTO_INCREMENT | 主键 |
| file_path | TEXT | UNIQUE, NOT NULL | 文档完整路径或 SAF URI |
| workspace_id | INTEGER | FK (NULLABLE) | 所属工作区 ID (单文件打开时为空) |
| title | TEXT | NOT NULL | 文档展示标题或文件名 |
| last_opened_at | INTEGER | NOT NULL | 最近打开时间 (Unix 秒) |

**索引**

| 索引名 | 类型 | 字段 | 理由 |
| --- | --- | --- | --- |
| sqlite_autoindex_recent_files_file_path | 唯一 | file_path | 按文件路径去重并更新最近访问时间 |
| idx_recent_files_last_opened | 普通 | last_opened_at | 欢迎页与菜单按最近时间倒序读取最近文档 |
| idx_recent_files_workspace_id | 普通 | workspace_id | 按工作区筛选最近文件与外键置空扫描 |

**关系**

| 关系 | 目标表 | 外键字段 | 说明 |
| --- | --- | --- | --- |
| N:1 | workspaces | workspace_id | 关联所属工作区 (`ON DELETE SET NULL`) |

**建表 SQL**

```sql
CREATE TABLE recent_files (
  id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
  file_path TEXT NOT NULL UNIQUE,
  workspace_id INTEGER NULL REFERENCES workspaces (id) ON DELETE SET NULL,
  title TEXT NOT NULL,
  last_opened_at INTEGER NOT NULL
);

CREATE INDEX idx_recent_files_last_opened ON recent_files (last_opened_at);
CREATE INDEX idx_recent_files_workspace_id ON recent_files (workspace_id);
```

## open_tabs 表

存储多标签页持久化会话状态, 支持下次启动恢复上次打开的标签顺序, 激活页, 源码模式与滚动位置

**字段**

| 字段名 | 类型 | 约束 | 说明 |
| --- | --- | --- | --- |
| id | INTEGER | PK, AUTO_INCREMENT | 主键 |
| workspace_id | INTEGER | FK (NULLABLE) | 所属工作区 ID |
| file_path | TEXT | UNIQUE, NOT NULL | 标签页对应文档路径或 SAF URI |
| sort_order | INTEGER | NOT NULL, DEFAULT 0 | 标签栏从左到右排序序号 |
| is_active | INTEGER | NOT NULL, DEFAULT 0 | 是否当前激活标签 (0=否, 1=是) |
| is_source_mode | INTEGER | NOT NULL, DEFAULT 0 | 是否处于源码模式 (0=所见即所得, 1=源码模式) |
| scroll_offset | REAL | NOT NULL, DEFAULT 0.0 | 上次阅读垂直滚动偏移量 |
| updated_at | INTEGER | NOT NULL | 状态最后更新时间 (Unix 秒) |

**索引**

| 索引名 | 类型 | 字段 | 理由 |
| --- | --- | --- | --- |
| sqlite_autoindex_open_tabs_file_path | 唯一 | file_path | 同一文档仅保留一个打开标签页 |
| idx_open_tabs_workspace_order | 联合 | workspace_id, sort_order | 启动或切换工作区时按序恢复标签栏 |

**关系**

| 关系 | 目标表 | 外键字段 | 说明 |
| --- | --- | --- | --- |
| N:1 | workspaces | workspace_id | 关联所属工作区 (`ON DELETE CASCADE`) |

**建表 SQL**

```sql
CREATE TABLE open_tabs (
  id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
  workspace_id INTEGER NULL REFERENCES workspaces (id) ON DELETE CASCADE,
  file_path TEXT NOT NULL UNIQUE,
  sort_order INTEGER NOT NULL DEFAULT 0,
  is_active INTEGER NOT NULL DEFAULT 0,
  is_source_mode INTEGER NOT NULL DEFAULT 0,
  scroll_offset REAL NOT NULL DEFAULT 0.0,
  updated_at INTEGER NOT NULL
);

CREATE INDEX idx_open_tabs_workspace_order ON open_tabs (workspace_id, sort_order);
```
