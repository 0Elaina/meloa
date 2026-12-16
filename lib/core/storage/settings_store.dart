import 'dart:convert';
import 'dart:io';

import 'package:meloa/core/feedback/app_notifier.dart';
import 'package:meloa/core/logging/app_logger.dart';
import 'package:meloa/core/paths/app_paths.dart';
import 'package:meloa/core/server/local_asset_server.dart';
import 'package:meloa/core/storage/app_settings.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'settings_store.g.dart';

/// 负责 `./data/settings.json` 的原子读写与损坏恢复
final class SettingsStore {
  SettingsStore({required this._file, required this._logger});

  static const JsonEncoder _encoder = JsonEncoder.withIndent('  ');

  final File _file;
  final AppLogger _logger;
  Future<void> _writeQueue = Future<void>.value();

  /// 加载本地配置, 缺失时初始化默认文件, 损坏时备份为 `.bak` 并回退默认值
  Future<AppSettings> load() async {
    if (!await _file.exists()) {
      const defaults = AppSettings();
      await save(defaults);
      return defaults;
    }

    try {
      final raw = await _file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('配置根节点必须为 JSON 对象');
      }

      final parsed = AppSettings.fromJson(decoded).sanitized();
      return parsed;
    } catch (error, stackTrace) {
      _logger.warning(
        'settings.json 解析失败, 将备份原文件并回退默认配置',
        error: error,
        stackTrace: stackTrace,
      );
      await _backupCorruptedFile();
      const defaults = AppSettings();
      await save(defaults);
      return defaults;
    }
  }

  /// 通过串行写队列与 `.tmp` -> `rename` 原子落盘配置
  Future<void> save(AppSettings settings) {
    final normalized = settings.sanitized();
    _writeQueue = _writeQueue
        .catchError((Object _) {})
        .then((_) => _writeAtomic(normalized));
    return _writeQueue;
  }

  Future<void> _writeAtomic(AppSettings settings) async {
    final tempFile = File('${_file.path}.tmp');
    final content = _encoder.convert(settings.toJson());
    await tempFile.writeAsString('$content\n', flush: true);
    await tempFile.rename(_file.path);
  }

  Future<void> _backupCorruptedFile() async {
    try {
      if (!await _file.exists()) {
        return;
      }
      final backupFile = File('${_file.path}.bak');
      if (await backupFile.exists()) {
        await backupFile.delete();
      }
      await _file.rename(backupFile.path);
    } catch (error, stackTrace) {
      _logger.error(
        '备份损坏的 settings.json 失败',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}

/// 提供全局 [SettingsStore] 实例
@Riverpod(keepAlive: true)
SettingsStore settingsStore(Ref ref) {
  return SettingsStore(
    file: ref.watch(appPathsProvider).settingsFile,
    logger: ref.watch(appLoggerProvider),
  );
}

/// 在启动阶段通过 `ProviderScope.overrides` 注入已加载的首帧 [AppSettings]
@Riverpod(keepAlive: true)
AppSettings initialAppSettings(Ref ref) {
  throw UnimplementedError(
    'initialAppSettings 必须在启动阶段通过 ProviderScope overrides 注入',
  );
}

/// 全局响应式偏好配置控制器
@Riverpod(keepAlive: true)
class SettingsController extends _$SettingsController {
  bool _hasUnpersistedChanges = false;

  @override
  AppSettings build() {
    _hasUnpersistedChanges = false;
    return ref.watch(initialAppSettingsProvider);
  }

  /// 更新偏好状态并异步原子持久化到 `settings.json`, 返回是否落盘成功
  Future<bool> update(
    AppSettings Function(AppSettings current) transform,
  ) async {
    final previous = state;
    final next = transform(previous).sanitized();
    if (next == previous && !_hasUnpersistedChanges) {
      return true;
    }
    state = next;
    if (next.imageAssetsDir != previous.imageAssetsDir) {
      ref
          .read(localAssetServerProvider)
          .updateImageAssetsDir(next.imageAssetsDir);
    }
    try {
      await ref.read(settingsStoreProvider).save(next);
      if (state == next) {
        _hasUnpersistedChanges = false;
      }
      return true;
    } catch (error, stackTrace) {
      _hasUnpersistedChanges = true;
      ref
          .read(appLoggerProvider)
          .error('保存 settings.json 失败', error: error, stackTrace: stackTrace);
      AppNotifier.showError('保存设置失败, 当前修改仅本次会话有效');
      return false;
    }
  }
}
