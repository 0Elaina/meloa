import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';
import 'package:meloa/core/paths/app_paths.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_logger.g.dart';

/// 统一日志封装, 基于 `logger` 内置 `AdvancedFileOutput` 实现滚动落盘
///
/// - 日志目录: [AppPaths.logsDir]
/// - 滚动策略: 单文件上限 2MB, 保留当前 `meloa.log` + 最多 2 个归档文件
/// - Debug 模式同时输出到控制台与滚动文件, Release 模式仅写入滚动文件
final class AppLogger {
  AppLogger._(this._logger);

  static const String _latestFileName = 'meloa.log';
  static const int _maxFileSizeKB = 2048;
  static const int _maxRotatedFilesCount = 2;

  final Logger _logger;

  /// 初始化滚动文件日志器
  static Future<AppLogger> initialize(AppPaths paths) async {
    final fileOutput = AdvancedFileOutput(
      path: paths.logsDir.path,
      latestFileName: _latestFileName,
      maxFileSizeKB: _maxFileSizeKB,
      maxRotatedFilesCount: _maxRotatedFilesCount,
      maxDelay: const Duration(seconds: 2),
      fileNameFormatter: _formatArchiveFileName,
    );

    final LogOutput output = kDebugMode
        ? MultiOutput([ConsoleOutput(), fileOutput])
        : fileOutput;

    final logger = Logger(
      filter: ProductionFilter(),
      level: kDebugMode ? Level.debug : Level.info,
      printer: PrettyPrinter(
        methodCount: 0,
        errorMethodCount: 8,
        colors: false,
        printEmojis: false,
        noBoxingByDefault: true,
        dateTimeFormat: DateTimeFormat.dateAndTime,
        excludePaths: const ['package:meloa/core/logging/app_logger.dart'],
      ),
      output: output,
    );

    await logger.init;
    return AppLogger._(logger);
  }

  /// 挂载 Flutter 框架与平台层全局未捕获异常监听
  void installGlobalErrorHandlers() {
    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      error(
        'Flutter 未捕获异常: ${details.exceptionAsString()}',
        error: details.exception,
        stackTrace: details.stack,
      );
    };

    PlatformDispatcher.instance.onError = (Object err, StackTrace stack) {
      fatal('平台层未捕获异常', error: err, stackTrace: stack);
      return true;
    };
  }

  void debug(String message, {Object? error, StackTrace? stackTrace}) {
    _logger.d(message, error: error, stackTrace: stackTrace);
  }

  void info(String message, {Object? error, StackTrace? stackTrace}) {
    _logger.i(message, error: error, stackTrace: stackTrace);
  }

  void warning(String message, {Object? error, StackTrace? stackTrace}) {
    _logger.w(message, error: error, stackTrace: stackTrace);
  }

  void error(String message, {Object? error, StackTrace? stackTrace}) {
    _logger.e(message, error: error, stackTrace: stackTrace);
  }

  void fatal(String message, {Object? error, StackTrace? stackTrace}) {
    _logger.f(message, error: error, stackTrace: stackTrace);
  }

  /// 刷新缓冲并关闭底层文件输出句柄
  Future<void> close() async {
    await _logger.close();
  }

  static String _formatArchiveFileName(DateTime timestamp) {
    final y = timestamp.year.toString().padLeft(4, '0');
    final m = timestamp.month.toString().padLeft(2, '0');
    final d = timestamp.day.toString().padLeft(2, '0');
    final hh = timestamp.hour.toString().padLeft(2, '0');
    final mm = timestamp.minute.toString().padLeft(2, '0');
    final ss = timestamp.second.toString().padLeft(2, '0');
    return 'meloa_$y$m${d}_$hh$mm$ss.log';
  }
}

/// 在启动阶段通过 `ProviderScope.overrides` 注入已初始化的 [AppLogger]
@Riverpod(keepAlive: true)
AppLogger appLogger(Ref ref) {
  throw UnimplementedError('AppLogger 必须在启动阶段通过 ProviderScope overrides 注入');
}
