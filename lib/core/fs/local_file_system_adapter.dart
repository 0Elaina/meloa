import 'dart:io';
import 'dart:typed_data';

import 'package:meloa/core/fs/file_system_adapter.dart';
import 'package:path/path.dart' as p;
import 'package:watcher/watcher.dart';

/// 基于 `dart:io` 与 `watcher` 的本地文件系统实现
final class LocalFileSystemAdapter implements FileSystemAdapter {
  const LocalFileSystemAdapter();

  @override
  Future<List<FsEntry>> listDirectory(
    String dirPath, {
    String? customAssetsDir,
  }) async {
    final dir = Directory(dirPath);
    if (!await dir.exists()) {
      return const [];
    }

    final entries = <FsEntry>[];
    await for (final entity in dir.list(followLinks: false)) {
      final entry = await _toFilteredEntry(
        entity,
        customAssetsDir: customAssetsDir,
      );
      if (entry != null) {
        entries.add(entry);
      }
    }
    entries.sort(FsFilterRules.compareEntries);
    return entries;
  }

  @override
  Future<List<FsEntry>> listMarkdownFilesRecursive(
    String rootDirPath, {
    String? customAssetsDir,
  }) async {
    final results = <FsEntry>[];
    await _collectMarkdownFiles(
      Directory(rootDirPath),
      results,
      customAssetsDir: customAssetsDir,
    );
    results.sort(FsFilterRules.compareEntries);
    return results;
  }

  @override
  Future<String> readText(String filePath) {
    return File(filePath).readAsString();
  }

  @override
  Future<void> writeText(String filePath, String content) async {
    await _writeAtomic(
      filePath,
      (tempFile) => tempFile.writeAsString(content, flush: true),
    );
  }

  @override
  Future<Uint8List> readBytes(String filePath) {
    return File(filePath).readAsBytes();
  }

  @override
  Future<void> writeBytes(String filePath, Uint8List bytes) async {
    await _writeAtomic(
      filePath,
      (tempFile) => tempFile.writeAsBytes(bytes, flush: true),
    );
  }

  /// 同目录临时文件刷盘后原子替换目标文件, 防止写入中途异常截断原正文
  Future<void> _writeAtomic(
    String filePath,
    Future<File> Function(File tempFile) writer,
  ) async {
    final target = File(filePath);
    await target.parent.create(recursive: true);
    final tempFile = File(
      '$filePath.${DateTime.now().microsecondsSinceEpoch}.tmp',
    );
    try {
      await writer(tempFile);
      await tempFile.rename(filePath);
    } catch (_) {
      if (await tempFile.exists()) {
        await tempFile.delete();
      }
      rethrow;
    }
  }

  @override
  Future<FsEntry> createFile(
    String parentDirPath,
    String fileName, {
    String initialContent = '',
  }) async {
    final targetPath = p.join(parentDirPath, fileName);
    final file = File(targetPath);
    if (await file.exists()) {
      throw FileSystemException('目标文件已存在', targetPath);
    }
    await file.parent.create(recursive: true);
    await file.writeAsString(initialContent, flush: true);
    return _buildEntryFromStat(targetPath, FsEntryKind.file, await file.stat());
  }

  @override
  Future<FsEntry> createDirectory(String parentDirPath, String dirName) async {
    final targetPath = p.join(parentDirPath, dirName);
    final dir = Directory(targetPath);
    if (await dir.exists()) {
      throw FileSystemException('目标目录已存在', targetPath);
    }
    await dir.create(recursive: true);
    return _buildEntryFromStat(
      targetPath,
      FsEntryKind.directory,
      await dir.stat(),
    );
  }

  @override
  Future<FsEntry> rename(String targetPath, String newName) async {
    final nextPath = p.join(p.dirname(targetPath), newName);
    final type = await FileSystemEntity.type(targetPath, followLinks: false);
    if (type == FileSystemEntityType.notFound) {
      throw FileSystemException('目标路径不存在', targetPath);
    }

    if (type == FileSystemEntityType.directory) {
      final renamed = await Directory(targetPath).rename(nextPath);
      return _buildEntryFromStat(
        renamed.path,
        FsEntryKind.directory,
        await renamed.stat(),
      );
    }

    final renamed = await File(targetPath).rename(nextPath);
    return _buildEntryFromStat(
      renamed.path,
      FsEntryKind.file,
      await renamed.stat(),
    );
  }

  @override
  Future<void> delete(String targetPath) async {
    final type = await FileSystemEntity.type(targetPath, followLinks: false);
    if (type == FileSystemEntityType.directory) {
      await Directory(targetPath).delete(recursive: true);
    } else if (type == FileSystemEntityType.file) {
      await File(targetPath).delete();
    }
  }

  @override
  Future<bool> exists(String targetPath) async {
    final type = await FileSystemEntity.type(targetPath, followLinks: false);
    return type != FileSystemEntityType.notFound;
  }

  @override
  Future<DateTime?> lastModified(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      return null;
    }
    return file.lastModified();
  }

  @override
  Stream<FsChangeEvent> watchDirectory(
    String dirPath, {
    String? customAssetsDir,
  }) {
    final normalizedRoot = p.canonicalize(dirPath);
    return DirectoryWatcher(normalizedRoot).events
        .where((event) {
          final rel = p.relative(event.path, from: normalizedRoot);
          if (FsFilterRules.isInsideIgnoredDirectory(
            rel,
            customAssetsDir: customAssetsDir,
          )) {
            return false;
          }
          return FsFilterRules.shouldIncludeFile(event.path);
        })
        .map(
          (event) =>
              FsChangeEvent(path: event.path, kind: _mapChangeType(event.type)),
        );
  }

  Future<void> _collectMarkdownFiles(
    Directory dir,
    List<FsEntry> out, {
    String? customAssetsDir,
  }) async {
    if (!await dir.exists()) {
      return;
    }
    await for (final entity in dir.list(followLinks: false)) {
      final name = p.basename(entity.path);
      if (entity is Directory) {
        if (!FsFilterRules.shouldIgnoreDirectory(
          name,
          customAssetsDir: customAssetsDir,
        )) {
          await _collectMarkdownFiles(
            entity,
            out,
            customAssetsDir: customAssetsDir,
          );
        }
        continue;
      }
      if (entity is File && FsFilterRules.shouldIncludeFile(entity.path)) {
        final stat = await entity.stat();
        out.add(_buildEntryFromStat(entity.path, FsEntryKind.file, stat));
      }
    }
  }

  Future<FsEntry?> _toFilteredEntry(
    FileSystemEntity entity, {
    String? customAssetsDir,
  }) async {
    final name = p.basename(entity.path);
    if (entity is Directory) {
      if (FsFilterRules.shouldIgnoreDirectory(
        name,
        customAssetsDir: customAssetsDir,
      )) {
        return null;
      }
      return _buildEntryFromStat(
        entity.path,
        FsEntryKind.directory,
        await entity.stat(),
      );
    }

    if (entity is File && FsFilterRules.shouldIncludeFile(entity.path)) {
      return _buildEntryFromStat(
        entity.path,
        FsEntryKind.file,
        await entity.stat(),
      );
    }
    return null;
  }

  FsEntry _buildEntryFromStat(
    String targetPath,
    FsEntryKind kind,
    FileStat stat,
  ) {
    return FsEntry(
      path: targetPath,
      name: p.basename(targetPath),
      kind: kind,
      modifiedAt: stat.modified,
      sizeBytes: kind == FsEntryKind.file ? stat.size : 0,
    );
  }

  FsChangeKind _mapChangeType(ChangeType type) {
    if (type == ChangeType.ADD) {
      return FsChangeKind.added;
    }
    if (type == ChangeType.REMOVE) {
      return FsChangeKind.removed;
    }
    return FsChangeKind.modified;
  }
}
