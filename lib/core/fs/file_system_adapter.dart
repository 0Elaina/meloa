import 'dart:typed_data';

import 'package:meloa/core/fs/fs_models.dart';
import 'package:meloa/core/fs/local_file_system_adapter.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

export 'package:meloa/core/fs/fs_constants.dart'
    show FsConstants, FsFilterRules;
export 'package:meloa/core/fs/fs_models.dart'
    show FsChangeEvent, FsChangeKind, FsEntry, FsEntryKind;

part 'file_system_adapter.g.dart';

/// 平台无关的工作区文件系统抽象契约
abstract interface class FileSystemAdapter {
  /// 列出单层目录内符合写作过滤规则的子目录与 Markdown 文件
  Future<List<FsEntry>> listDirectory(
    String dirPath, {
    String? customAssetsDir,
  });

  /// 递归扫描工作区全部符合规则的 Markdown 文件 (供全文搜索增量索引使用)
  Future<List<FsEntry>> listMarkdownFilesRecursive(
    String rootDirPath, {
    String? customAssetsDir,
  });

  /// 读取 UTF-8 文本文件内容
  Future<String> readText(String filePath);

  /// 写入 UTF-8 文本文件内容
  Future<void> writeText(String filePath, String content);

  /// 读取二进制字节
  Future<Uint8List> readBytes(String filePath);

  /// 写入二进制字节
  Future<void> writeBytes(String filePath, Uint8List bytes);

  /// 在指定目录下新建文件并返回其条目信息
  Future<FsEntry> createFile(
    String parentDirPath,
    String fileName, {
    String initialContent = '',
  });

  /// 在指定目录下新建子目录并返回其条目信息
  Future<FsEntry> createDirectory(String parentDirPath, String dirName);

  /// 在同级目录下重命名文件或目录
  Future<FsEntry> rename(String targetPath, String newName);

  /// 删除指定文件或目录
  Future<void> delete(String targetPath);

  /// 判断目标路径是否存在
  Future<bool> exists(String targetPath);

  /// 获取文件最近修改时间, 不存在时返回 null
  Future<DateTime?> lastModified(String filePath);

  /// 监听目录内的 Markdown 文件增删改变动
  Stream<FsChangeEvent> watchDirectory(
    String dirPath, {
    String? customAssetsDir,
  });
}

/// 全局默认文件系统适配器 (Windows 与 Android 私有目录通用)
@Riverpod(keepAlive: true)
FileSystemAdapter fileSystemAdapter(Ref ref) => const LocalFileSystemAdapter();
