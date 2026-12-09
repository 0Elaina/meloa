import 'package:drift/drift.dart';
import 'package:meloa/core/db/tables/workspace_tables.dart';

/// 工作区增量全文检索元数据表, rowid 与 `documents_fts` 虚表一一对应
@TableIndex(name: 'idx_indexed_docs_workspace_id', columns: {#workspaceId})
class IndexedDocuments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get workspaceId =>
      integer().references(Workspaces, #id, onDelete: KeyAction.cascade)();
  TextColumn get filePath => text().unique()();
  TextColumn get fileName => text()();
  TextColumn get title => text()();
  IntColumn get modifiedAtMs => integer()();
  TextColumn get contentHash => text()();
  DateTimeColumn get indexedAt => dateTime()();
}
