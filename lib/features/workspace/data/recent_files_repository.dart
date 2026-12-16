import 'package:drift/drift.dart';
import 'package:meloa/core/db/app_database.dart';
import 'package:meloa/core/logging/app_logger.dart';
import 'package:meloa/features/workspace/domain/recent_file_entry.dart';
import 'package:path/path.dart' as p;
import 'package:riverpod_annotation/riverpod_annotation.dart';

export 'package:meloa/features/workspace/domain/recent_file_entry.dart';

part 'recent_files_repository.g.dart';

/// 管理 `recent_files` 表的最近打开文档记录
final class RecentFilesRepository {
  RecentFilesRepository(this._db, this._logger);

  static const int defaultDisplayLimit = 8;
  static const int maxStoredCount = 30;

  final AppDatabase _db;
  final AppLogger _logger;

  /// 按最近访问时间倒序监听最近文档列表
  Stream<List<RecentFileEntry>> watchRecentFiles({
    int limit = defaultDisplayLimit,
  }) {
    final query = _db.select(_db.recentFiles)
      ..orderBy([
        (t) => OrderingTerm.desc(t.lastOpenedAt),
        (t) => OrderingTerm.desc(t.id),
      ])
      ..limit(limit);
    return query.watch().map(
      (rows) => rows
          .map(
            (row) => RecentFileEntry(
              filePath: row.filePath,
              title: row.title,
              lastOpenedAt: row.lastOpenedAt,
            ),
          )
          .toList(),
    );
  }

  /// 记录或刷新已打开文档的访问时间, 并自动裁剪超限旧记录
  Future<void> recordOpened(String filePath, {int? workspaceId}) async {
    final normalized = p.canonicalize(filePath);
    final title = p.basename(normalized);
    final now = DateTime.now();

    try {
      await _db.transaction(() async {
        await _db
            .into(_db.recentFiles)
            .insert(
              RecentFilesCompanion.insert(
                filePath: normalized,
                workspaceId: Value(workspaceId),
                title: title,
                lastOpenedAt: now,
              ),
              onConflict: DoUpdate(
                (_) => RecentFilesCompanion(
                  title: Value(title),
                  lastOpenedAt: Value(now),
                  workspaceId: workspaceId != null
                      ? Value(workspaceId)
                      : const Value.absent(),
                ),
                target: [_db.recentFiles.filePath],
              ),
            );

        final overflowQuery = _db.select(_db.recentFiles)
          ..orderBy([
            (t) => OrderingTerm.desc(t.lastOpenedAt),
            (t) => OrderingTerm.desc(t.id),
          ])
          ..limit(100, offset: maxStoredCount);
        final staleRows = await overflowQuery.get();
        if (staleRows.isNotEmpty) {
          final staleIds = staleRows.map((row) => row.id).toList();
          await (_db.delete(
            _db.recentFiles,
          )..where((t) => t.id.isIn(staleIds))).go();
        }
      });
    } catch (error, stackTrace) {
      _logger.warning(
        '写入最近打开记录失败: $normalized',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// 移除单条最近打开记录 (如用户手动清理或文件已不存在)
  Future<void> removeByPath(String filePath) async {
    final normalized = p.canonicalize(filePath);
    try {
      await (_db.delete(
        _db.recentFiles,
      )..where((t) => t.filePath.equals(normalized))).go();
    } catch (error, stackTrace) {
      _logger.warning(
        '移除最近打开记录失败: $normalized',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// 清空全部最近打开记录
  Future<void> clearAll() async {
    try {
      await _db.delete(_db.recentFiles).go();
    } catch (error, stackTrace) {
      _logger.warning('清空最近打开记录失败', error: error, stackTrace: stackTrace);
    }
  }
}

/// 全局共享的最近文档仓储
@Riverpod(keepAlive: true)
RecentFilesRepository recentFilesRepository(Ref ref) {
  return RecentFilesRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(appLoggerProvider),
  );
}

/// 响应式最近打开文档列表流
@riverpod
Stream<List<RecentFileEntry>> recentFiles(Ref ref) {
  return ref.watch(recentFilesRepositoryProvider).watchRecentFiles();
}
