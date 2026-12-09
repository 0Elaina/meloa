import 'package:meloa/core/fs/fs_models.dart';
import 'package:path/path.dart' as p;

/// 文件系统过滤与默认命名常量
final class FsConstants {
  const FsConstants._();

  static const String defaultMarkdownExtension = '.md';
  static const String hiddenEntryPrefix = '.';
  static const String typoraAssetsSuffix = '.assets';

  static const Set<String> markdownExtensions = {'.md', '.markdown'};

  static const Set<String> ignoredDirectoryNames = {'node_modules', 'assets'};
}

/// 写作聚焦模式下的目录与文件过滤排序规则
final class FsFilterRules {
  const FsFilterRules._();

  /// 判断路径是否为支持的 Markdown 文件
  static bool isMarkdownFile(String filePath) {
    final ext = p.extension(filePath).toLowerCase();
    return FsConstants.markdownExtensions.contains(ext);
  }

  /// 判断目录名是否应在文件树与索引扫描中隐藏
  static bool shouldIgnoreDirectory(String dirName, {String? customAssetsDir}) {
    if (dirName.isEmpty || dirName.startsWith(FsConstants.hiddenEntryPrefix)) {
      return true;
    }
    final lower = dirName.toLowerCase();
    if (FsConstants.ignoredDirectoryNames.contains(lower)) {
      return true;
    }
    if (lower.endsWith(FsConstants.typoraAssetsSuffix)) {
      return true;
    }
    if (customAssetsDir != null &&
        customAssetsDir.isNotEmpty &&
        lower == customAssetsDir.toLowerCase()) {
      return true;
    }
    return false;
  }

  /// 判断任意相对路径的任意父段是否命中忽略目录规则
  static bool isInsideIgnoredDirectory(
    String relativePath, {
    String? customAssetsDir,
  }) {
    final segments = p.split(relativePath);
    if (segments.length <= 1) {
      return false;
    }
    for (final dirName in segments.take(segments.length - 1)) {
      if (shouldIgnoreDirectory(dirName, customAssetsDir: customAssetsDir)) {
        return true;
      }
    }
    return false;
  }

  /// 判断文件是否纳入写作工作区展示与索引
  static bool shouldIncludeFile(String filePath) {
    final name = p.basename(filePath);
    if (name.startsWith(FsConstants.hiddenEntryPrefix)) {
      return false;
    }
    return isMarkdownFile(filePath);
  }

  /// 目录优先, 同类按名称不区分大小写升序排列
  static int compareEntries(FsEntry a, FsEntry b) {
    if (a.kind != b.kind) {
      return a.isDirectory ? -1 : 1;
    }
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  }
}
