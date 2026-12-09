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

  static const double defaultSidebarWidth = 260.0;
  static const double minSidebarWidth = 180.0;
  static const double maxSidebarWidth = 520.0;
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
  iris('雾紫暮光'),
  sakura('樱落空气感'),
  pine('松青书房');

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
    @Default(AppThemePreset.iris) AppThemePreset themePreset,
    @Default(AppSettingsBounds.defaultFontSize) double fontSize,
    @Default(AppSettingsBounds.defaultEditorMaxWidth) double editorMaxWidth,
    @Default(true) bool autoSaveEnabled,
    @Default(AppSettingsBounds.defaultAutoSaveDelayMs) int autoSaveDelayMs,
    @Default(AppSettingsBounds.defaultImageAssetsDir) String imageAssetsDir,
    @Default(AppSettingsBounds.defaultWindowWidth) double windowWidth,
    @Default(AppSettingsBounds.defaultWindowHeight) double windowHeight,
    @Default(false) bool windowMaximized,
    @Default(AppSettingsBounds.defaultSidebarWidth) double sidebarWidth,
    @Default(true) bool sidebarVisible,
  }) = _AppSettings;

  factory AppSettings.fromJson(Map<String, Object?> json) =>
      _$AppSettingsFromJson(json);

  /// 校验并归一化人工修改或旧版配置中的越界字段
  AppSettings sanitized() {
    final normalizedImageDir = imageAssetsDir.trim();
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
      imageAssetsDir: normalizedImageDir.isEmpty
          ? AppSettingsBounds.defaultImageAssetsDir
          : normalizedImageDir,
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
    );
  }
}
