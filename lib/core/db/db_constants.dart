/// 工作区底层存储类型整数枚举 (0=本地文件系统路径, 1=Android SAF URI)
final class WorkspaceStorageKind {
  const WorkspaceStorageKind._();

  static const int local = 0;
  static const int androidSaf = 1;
}

/// Drift 本地数据库与 FTS5 索引常量
final class DbConstants {
  const DbConstants._();

  static const String databaseName = 'meloa';
  static const int schemaVersion = 1;

  static const String pragmaForeignKeysOn = 'PRAGMA foreign_keys = ON';
  static const String pragmaJournalModeWal = 'PRAGMA journal_mode = WAL';
  static const String pragmaSynchronousNormal = 'PRAGMA synchronous = NORMAL';

  static const String documentsFtsTable = 'documents_fts';

  /// 使用 SQLite FTS5 trigram 分词支持中英文子串毫秒级全文检索与原生 snippet 摘要高亮
  static const String createDocumentsFtsSql = '''
CREATE VIRTUAL TABLE IF NOT EXISTS $documentsFtsTable USING fts5(
  title,
  body,
  tokenize='trigram'
)
''';
}
