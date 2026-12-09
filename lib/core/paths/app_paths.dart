import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:meloa/core/error/app_exception.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

export 'package:meloa/core/error/app_exception.dart'
    show PortablePathException;

part 'app_paths.g.dart';

/// 统一管理应用运行期数据目录
///
/// - Windows Debug: 项目根目录 `./data/` (已被 `.gitignore` 忽略)
/// - Windows Release/Profile: 可执行文件同级 `./data/` (严格便携, 不写 C 盘 AppData)
/// - Android: 系统分配的应用私有目录 (`getApplicationSupportDirectory`)
final class AppPaths {
  const AppPaths._({
    required this.dataDir,
    required this.databaseFile,
    required this.settingsFile,
    required this.webview2Dir,
    required this.logsDir,
    required this.tempDir,
    required this.defaultWorkspaceDir,
  });

  static const String _dataDirName = 'data';
  static const String _databaseFileName = 'meloa.db';
  static const String _settingsFileName = 'settings.json';
  static const String _webview2DirName = 'webview2';
  static const String _logsDirName = 'logs';
  static const String _tempDirName = 'temp';
  static const String _workspaceDirName = 'workspace';
  static const String _writeProbeFileName = '.write_probe';

  final Directory dataDir;
  final File databaseFile;
  final File settingsFile;
  final Directory webview2Dir;
  final Directory logsDir;
  final Directory tempDir;
  final Directory defaultWorkspaceDir;

  /// 解析平台数据根目录, 创建必需子目录并校验 Windows 便携目录可写性
  static Future<AppPaths> initialize() async {
    final rootPath = await _resolveDataRootPath();
    final paths = AppPaths._(
      dataDir: Directory(rootPath),
      databaseFile: File(p.join(rootPath, _databaseFileName)),
      settingsFile: File(p.join(rootPath, _settingsFileName)),
      webview2Dir: Directory(p.join(rootPath, _webview2DirName)),
      logsDir: Directory(p.join(rootPath, _logsDirName)),
      tempDir: Directory(p.join(rootPath, _tempDirName)),
      defaultWorkspaceDir: Directory(p.join(rootPath, _workspaceDirName)),
    );

    try {
      await paths.dataDir.create(recursive: true);
      await paths.logsDir.create(recursive: true);
      await paths.tempDir.create(recursive: true);
      await paths.defaultWorkspaceDir.create(recursive: true);

      if (Platform.isWindows) {
        await paths.webview2Dir.create(recursive: true);
        await _verifyWritable(paths.dataDir);
      }
    } catch (error) {
      throw PortablePathException(
        userMessage: '当前程序目录无写入权限, 请将 Meloa 移至非受保护目录后重试',
        targetPath: rootPath,
        cause: error,
      );
    }

    return paths;
  }

  static Future<String> _resolveDataRootPath() async {
    if (Platform.isWindows) {
      final baseDir = kDebugMode
          ? Directory.current.path
          : File(Platform.resolvedExecutable).parent.path;
      return p.join(baseDir, _dataDirName);
    }

    final supportDir = await getApplicationSupportDirectory();
    return supportDir.path;
  }

  static Future<void> _verifyWritable(Directory directory) async {
    final probe = File(p.join(directory.path, _writeProbeFileName));
    await probe.writeAsString('', flush: true);
    if (await probe.exists()) {
      await probe.delete();
    }
  }
}

/// 在启动阶段通过 `ProviderScope.overrides` 注入已初始化的 [AppPaths]
@Riverpod(keepAlive: true)
AppPaths appPaths(Ref ref) {
  throw UnimplementedError('AppPaths 必须在启动阶段通过 ProviderScope overrides 注入');
}
