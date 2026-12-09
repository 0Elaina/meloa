import 'package:drift/drift.dart';
import 'package:meloa/core/db/db_constants.dart';

/// 已打开或收藏的工作区目录表
@TableIndex(name: 'idx_workspaces_last_opened', columns: {#lastOpenedAt})
class Workspaces extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get rootPath => text().unique()();
  IntColumn get storageKind =>
      integer().withDefault(const Constant(WorkspaceStorageKind.local))();
  DateTimeColumn get lastOpenedAt => dateTime()();
  DateTimeColumn get createdAt => dateTime()();
}

/// 最近打开的 Markdown 文档记录表
@TableIndex(name: 'idx_recent_files_last_opened', columns: {#lastOpenedAt})
@TableIndex(name: 'idx_recent_files_workspace_id', columns: {#workspaceId})
class RecentFiles extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get filePath => text().unique()();
  IntColumn get workspaceId => integer()
      .nullable()
      .references(Workspaces, #id, onDelete: KeyAction.setNull)();
  TextColumn get title => text()();
  DateTimeColumn get lastOpenedAt => dateTime()();
}

/// 多标签页会话恢复状态表
@TableIndex(
  name: 'idx_open_tabs_workspace_order',
  columns: {#workspaceId, #sortOrder},
)
class OpenTabs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get workspaceId => integer()
      .nullable()
      .references(Workspaces, #id, onDelete: KeyAction.cascade)();
  TextColumn get filePath => text().unique()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get isActive => boolean().withDefault(const Constant(false))();
  BoolColumn get isSourceMode => boolean().withDefault(const Constant(false))();
  RealColumn get scrollOffset => real().withDefault(const Constant(0.0))();
  DateTimeColumn get updatedAt => dateTime()();
}
