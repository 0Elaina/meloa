import 'dart:async';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:meloa/core/db/db_constants.dart';
import 'package:meloa/core/db/tables/search_index_tables.dart';
import 'package:meloa/core/db/tables/workspace_tables.dart';
import 'package:meloa/core/paths/app_paths.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_database.g.dart';

/// Meloa 本地辅助元数据与全文搜索索引库 (文档正文真相源仍在本地 .md 文件)
@DriftDatabase(
  tables: [Workspaces, RecentFiles, OpenTabs, IndexedDocuments],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(AppPaths paths) : super(_openPortableConnection(paths));

  @override
  int get schemaVersion => DbConstants.schemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
      await customStatement(DbConstants.createDocumentsFtsSql);
    },
    beforeOpen: (OpeningDetails details) async {
      await customStatement(DbConstants.pragmaForeignKeysOn);
      await customStatement(DbConstants.pragmaJournalModeWal);
      await customStatement(DbConstants.pragmaSynchronousNormal);
    },
  );

  static QueryExecutor _openPortableConnection(AppPaths paths) {
    return driftDatabase(
      name: DbConstants.databaseName,
      native: DriftNativeOptions(
        databasePath: () async => paths.databaseFile.path,
        tempDirectoryPath: () async => paths.tempDir.path,
      ),
    );
  }
}

/// 全局按需初始化的 [AppDatabase] 实例, 随容器销毁自动关闭连接
@Riverpod(keepAlive: true)
AppDatabase appDatabase(Ref ref) {
  final paths = ref.watch(appPathsProvider);
  final database = AppDatabase(paths);
  ref.onDispose(() {
    unawaited(database.close());
  });
  return database;
}
