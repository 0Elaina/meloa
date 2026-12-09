# 全文搜索索引表

## indexed_documents 表

存储工作区 Markdown 文档的增量索引元数据, 通过 `modified_at_ms` 与 `content_hash` 判断是否需要重建对应 FTS5 条目, 主键 `id` 与 `documents_fts.rowid` 一一对应

**字段**

| 字段名 | 类型 | 约束 | 说明 |
| --- | --- | --- | --- |
| id | INTEGER | PK, AUTO_INCREMENT | 主键, 同时作为 `documents_fts` 的 `rowid` |
| workspace_id | INTEGER | FK, NOT NULL | 所属工作区 ID |
| file_path | TEXT | UNIQUE, NOT NULL | 文档完整路径或 SAF URI |
| file_name | TEXT | NOT NULL | 文件名 (含后缀) |
| title | TEXT | NOT NULL | 提取的首级标题或回退文件名 |
| modified_at_ms | INTEGER | NOT NULL | 文件最近修改时间戳 (毫秒) |
| content_hash | TEXT | NOT NULL | 文档内容摘要哈希, 用于避免无实质变更的重复建索引 |
| indexed_at | INTEGER | NOT NULL | 最近一次写入索引时间 (Unix 秒) |

**索引**

| 索引名 | 类型 | 字段 | 理由 |
| --- | --- | --- | --- |
| sqlite_autoindex_indexed_documents_file_path | 唯一 | file_path | 按文件路径增量对比 `modified_at_ms` 并更新或删除索引 |
| idx_indexed_docs_workspace_id | 普通 | workspace_id | 按工作区全量校验待删文件与级联清理索引 |

**关系**

| 关系 | 目标表 | 外键字段 | 说明 |
| --- | --- | --- | --- |
| N:1 | workspaces | workspace_id | 关联所属工作区 (`ON DELETE CASCADE`) |

**建表 SQL**

```sql
CREATE TABLE indexed_documents (
  id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
  workspace_id INTEGER NOT NULL REFERENCES workspaces (id) ON DELETE CASCADE,
  file_path TEXT NOT NULL UNIQUE,
  file_name TEXT NOT NULL,
  title TEXT NOT NULL,
  modified_at_ms INTEGER NOT NULL,
  content_hash TEXT NOT NULL,
  indexed_at INTEGER NOT NULL
);

CREATE INDEX idx_indexed_docs_workspace_id ON indexed_documents (workspace_id);
```

## documents_fts 虚表

基于 SQLite FTS5 `trigram` 分词器的全文检索虚表, 支持中英文任意子串检索与原生 `snippet()` 上下文高亮摘要

**字段**

| 字段名 | 类型 | 约束 | 说明 |
| --- | --- | --- | --- |
| rowid | INTEGER | PK (隐式) | 与 `indexed_documents.id` 严格对齐 |
| title | TEXT | FTS5 列 | 文档标题检索字段 |
| body | TEXT | FTS5 列 | 去除 Markdown 标记后的纯文本正文检索字段 |

**索引**

| 索引名 | 类型 | 字段 | 理由 |
| --- | --- | --- | --- |
| fts5_trigram | 倒排 (FTS5) | title, body | 支持中英文 3 字符及以上子串的毫秒级跨文档全文匹配 |

**关系**

| 关系 | 目标表 | 外键字段 | 说明 |
| --- | --- | --- | --- |
| 1:1 | indexed_documents | rowid | 由搜索索引 DAO 在同一事务内同步增删改 |

**建表 SQL**

```sql
CREATE VIRTUAL TABLE IF NOT EXISTS documents_fts USING fts5(
  title,
  body,
  tokenize='trigram'
);
```
