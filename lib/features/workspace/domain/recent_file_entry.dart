import 'package:flutter/foundation.dart';

/// 最近打开的 Markdown 文档轻量领域快照 (解耦底层 Drift 生成类与界面层)
@immutable
final class RecentFileEntry {
  const RecentFileEntry({
    required this.filePath,
    required this.title,
    required this.lastOpenedAt,
  });

  final String filePath;
  final String title;
  final DateTime lastOpenedAt;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is RecentFileEntry &&
            filePath == other.filePath &&
            title == other.title &&
            lastOpenedAt == other.lastOpenedAt;
  }

  @override
  int get hashCode => Object.hash(filePath, title, lastOpenedAt);
}
