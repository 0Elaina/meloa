import 'package:flutter/material.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_settings.freezed.dart';
part 'app_settings.g.dart';

/// 偏好配置的默认值与合法边界常量
final class AppSettingsBounds {
  const AppSettingsBounds._();

  static const int currentSchemaVersion = 1;

  static const double defaultFontSize = 16.0;
  static const double minFontSize = 12.0;
  static const double maxFontSize = 32.0;

  static const double defaultEditorMaxWidth = 820.0;
  static const double minEditorMaxWidth = 480.0;
  static const double maxEditorMaxWidth = 1600.0;

  static const int defaultAutoSaveDelayMs = 1500;
  static const int minAutoSaveDelayMs = 300;
  static const int maxAutoSaveDelayMs = 60000;

  static const String defaultImageAssetsDir = 'assets';

  static const double defaultWindowWidth = 1280.0;
  static const double minWindowWidth = 640.0;
  static const double maxWindowWidth = 7680.0;

  static const double defaultWindowHeight = 800.0;
  static const double minWindowHeight = 480.0;
  static const double maxWindowHeight = 4320.0;

  static const double defaultSidebarWidth = 252.0;
  static const double defaultRightSidebarWidth = 256.0;
  static const double minSidebarWidth = 180.0;
  static const double maxSidebarWidth = 520.0;

  static final RegExp _windowsDrivePrefix = RegExp(r'^[A-Za-z]:');
  static final RegExp _invalidSegmentChars = RegExp(r'[<>:"|?*\x00-\x1F]');
  static final RegExp _windowsReservedDeviceName = RegExp(
    r'^(con|prn|aux|nul|com[1-9]|lpt[1-9])(\..*)?$',
    caseSensitive: false,
  );

  /// 校验本地图片相对目录名, 合法返回 null, 否则返回面向界面的错误提示
  static String? validateImageAssetsDir(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return '图片目录不能为空';
    }
    if (trimmed.startsWith('/') ||
        trimmed.startsWith(r'\') ||
        _windowsDrivePrefix.hasMatch(trimmed)) {
      return '请填写相对路径, 不能使用绝对路径';
    }

    final segments = _splitRelativeSegments(trimmed);
    if (segments.isEmpty) {
      return '图片目录不能为空';
    }
    for (final segment in segments) {
      if (segment == '.' || segment == '..') {
        return '路径不能包含 . 或 ..';
      }
      if (_invalidSegmentChars.hasMatch(segment) ||
          segment.endsWith('.') ||
          segment.endsWith(' ')) {
        return '目录名包含非法字符';
      }
      if (_windowsReservedDeviceName.hasMatch(segment)) {
        return '不能使用系统保留目录名 ($segment)';
      }
    }
    return null;
  }

  /// 将图片相对目录规范化为 POSIX 相对路径, 非法时回退默认值
  static String normalizeImageAssetsDir(String raw) {
    if (validateImageAssetsDir(raw) != null) {
      return defaultImageAssetsDir;
    }
    return _splitRelativeSegments(raw.trim()).join('/');
  }

  static List<String> _splitRelativeSegments(String raw) {
    var normalized = raw.replaceAll(r'\', '/');
    while (normalized.startsWith('./')) {
      normalized = normalized.substring(2);
    }
    while (normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    if (normalized.isEmpty) {
      return const [];
    }
    return normalized.split('/').where((s) => s.isNotEmpty).toList();
  }
}

/// 应用外观明暗模式偏好
enum AppThemePreference {
  system,
  light,
  dark;

  ThemeMode toThemeMode() {
    return switch (this) {
      AppThemePreference.system => ThemeMode.system,
      AppThemePreference.light => ThemeMode.light,
      AppThemePreference.dark => ThemeMode.dark,
    };
  }
}

/// 应用内置主题配色预设
enum AppThemePreset {
  graphite('石墨'),
  iris('靛紫'),
  sakura('樱粉'),
  pine('松青');

  const AppThemePreset(this.label);

  final String label;
}

/// 便携持久化偏好配置, 对应 `./data/settings.json`
@freezed
abstract class AppSettings with _$AppSettings {
  const AppSettings._();

  const factory AppSettings({
    @Default(AppSettingsBounds.currentSchemaVersion) int schemaVersion,
    @Default(AppThemePreference.system) AppThemePreference themeMode,
    @Default(AppThemePreset.graphite) AppThemePreset themePreset,
    @Default(AppSettingsBounds.defaultFontSize) double fontSize,
    @Default(AppSettingsBounds.defaultEditorMaxWidth) double editorMaxWidth,
    @Default(true) bool autoSaveEnabled,
    @Default(AppSettingsBounds.defaultAutoSaveDelayMs) int autoSaveDelayMs,
    @Default(AppSettingsBounds.defaultImageAssetsDir) String imageAssetsDir,
    @Default(AppSettingsBounds.defaultWindowWidth) double windowWidth,
    @Default(AppSettingsBounds.defaultWindowHeight) double windowHeight,
    @Default(false) bool windowMaximized,
    @Default(AppSettingsBounds.defaultSidebarWidth) double sidebarWidth,
    @Default(false) bool sidebarVisible,
    @Default(AppSettingsBounds.defaultRightSidebarWidth)
    double rightSidebarWidth,
    @Default(false) bool rightSidebarVisible,
  }) = _AppSettings;

  factory AppSettings.fromJson(Map<String, Object?> json) =>
      _$AppSettingsFromJson(json);

  /// 校验并归一化人工修改或旧版配置中的越界字段
  AppSettings sanitized() {
    return copyWith(
      schemaVersion: AppSettingsBounds.currentSchemaVersion,
      fontSize: fontSize
          .clamp(AppSettingsBounds.minFontSize, AppSettingsBounds.maxFontSize)
          .toDouble(),
      editorMaxWidth: editorMaxWidth
          .clamp(
            AppSettingsBounds.minEditorMaxWidth,
            AppSettingsBounds.maxEditorMaxWidth,
          )
          .toDouble(),
      autoSaveDelayMs: autoSaveDelayMs.clamp(
        AppSettingsBounds.minAutoSaveDelayMs,
        AppSettingsBounds.maxAutoSaveDelayMs,
      ),
      imageAssetsDir: AppSettingsBounds.normalizeImageAssetsDir(imageAssetsDir),
      windowWidth: windowWidth
          .clamp(
            AppSettingsBounds.minWindowWidth,
            AppSettingsBounds.maxWindowWidth,
          )
          .toDouble(),
      windowHeight: windowHeight
          .clamp(
            AppSettingsBounds.minWindowHeight,
            AppSettingsBounds.maxWindowHeight,
          )
          .toDouble(),
      sidebarWidth: sidebarWidth
          .clamp(
            AppSettingsBounds.minSidebarWidth,
            AppSettingsBounds.maxSidebarWidth,
          )
          .toDouble(),
      rightSidebarWidth: rightSidebarWidth
          .clamp(
            AppSettingsBounds.minSidebarWidth,
            AppSettingsBounds.maxSidebarWidth,
          )
          .toDouble(),
    );
  }

  /// 重置外观, 编辑器与保存偏好为默认值, 保留当前窗口与侧边栏几何状态
  AppSettings resetPreferences() {
    return const AppSettings().copyWith(
      windowWidth: windowWidth,
      windowHeight: windowHeight,
      windowMaximized: windowMaximized,
      sidebarWidth: sidebarWidth,
      sidebarVisible: sidebarVisible,
      rightSidebarWidth: rightSidebarWidth,
      rightSidebarVisible: rightSidebarVisible,
    );
  }
}
