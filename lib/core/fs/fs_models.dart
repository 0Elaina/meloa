import 'package:flutter/foundation.dart';

/// 文件系统条目类型
enum FsEntryKind { file, directory }

/// 文件系统条目元数据快照
@immutable
final class FsEntry {
  const FsEntry({
    required this.path,
    required this.name,
    required this.kind,
    required this.modifiedAt,
    required this.sizeBytes,
  });

  final String path;
  final String name;
  final FsEntryKind kind;
  final DateTime modifiedAt;
  final int sizeBytes;

  bool get isDirectory => kind == FsEntryKind.directory;
  bool get isFile => kind == FsEntryKind.file;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is FsEntry &&
            path == other.path &&
            name == other.name &&
            kind == other.kind &&
            modifiedAt == other.modifiedAt &&
            sizeBytes == other.sizeBytes;
  }

  @override
  int get hashCode => Object.hash(path, name, kind, modifiedAt, sizeBytes);
}

/// 工作区目录监听变更类型
enum FsChangeKind { added, modified, removed }

/// 工作区文件变动事件
@immutable
final class FsChangeEvent {
  const FsChangeEvent({required this.path, required this.kind});

  final String path;
  final FsChangeKind kind;
}
