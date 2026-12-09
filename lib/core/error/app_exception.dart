import 'dart:io';

/// Meloa 统一业务异常基类
sealed class AppException implements Exception {
  const AppException({required this.userMessage, this.detail, this.cause});

  /// 面向界面直接展示的中文半角友好文案
  final String userMessage;

  /// 供日志排障的路径或上下文细节
  final String? detail;

  /// 底层原始异常对象
  final Object? cause;

  @override
  String toString() {
    final suffix = detail == null ? '' : ' ($detail)';
    return '$runtimeType$suffix: $userMessage';
  }
}

/// 便携数据目录不可创建或无写入权限时抛出的异常
final class PortablePathException extends AppException {
  const PortablePathException({
    required super.userMessage,
    required this.targetPath,
    super.cause,
  }) : super(detail: targetPath);

  final String targetPath;
}

/// 本地文件或 Android SAF 读写, 重命名, 删除失败异常
final class FileOperationException extends AppException {
  const FileOperationException({
    required super.userMessage,
    super.detail,
    super.cause,
  });
}

/// WebView 编辑器桥接调用失败或超时异常
final class EditorBridgeException extends AppException {
  const EditorBridgeException({
    required super.userMessage,
    super.detail,
    super.cause,
  });
}

/// HTML / PDF 文档导出失败异常
final class ExportException extends AppException {
  const ExportException({
    required super.userMessage,
    super.detail,
    super.cause,
  });
}

/// 将任意异常映射为安全的中文半角界面提示文案
final class AppExceptionMapper {
  const AppExceptionMapper._();

  static const String _defaultFallback = '操作失败, 请查看日志了解详情';
  static const String _fileSystemFallback = '文件读写失败, 请检查路径或权限';

  static String toUserMessage(Object error) {
    return switch (error) {
      AppException(:final userMessage) => userMessage,
      FileSystemException() => _fileSystemFallback,
      _ => _defaultFallback,
    };
  }
}
