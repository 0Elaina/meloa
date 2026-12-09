import 'package:flutter/material.dart';
import 'package:meloa/app/theme/meloa_theme_palettes.dart';
import 'package:meloa/core/storage/app_settings.dart';

/// Meloa 统一语义色彩, 层次与弥散阴影 Token, 同时用于 Flutter 外壳与 WebView CSS 变量同步
@immutable
final class MeloaThemeTokens extends ThemeExtension<MeloaThemeTokens> {
  const MeloaThemeTokens({
    required this.canvasBackground,
    required this.sidebarBackground,
    required this.surfaceElevated,
    required this.surfaceGlass,
    required this.surfaceHover,
    required this.surfaceSelected,
    required this.borderSubtle,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.accentSoft,
    required this.secondaryAccent,
    required this.codeBackground,
    required this.codeText,
    required this.success,
    required this.warning,
    required this.danger,
    required this.shadowColor,
  });

  final Color canvasBackground;
  final Color sidebarBackground;
  final Color surfaceElevated;
  final Color surfaceGlass;
  final Color surfaceHover;
  final Color surfaceSelected;
  final Color borderSubtle;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final Color accentSoft;
  final Color secondaryAccent;
  final Color codeBackground;
  final Color codeText;
  final Color success;
  final Color warning;
  final Color danger;
  final Color shadowColor;

  /// 卡片与悬浮栏使用的柔和双层弥散阴影
  List<BoxShadow> get shadowSubtle => [
    BoxShadow(
      color: shadowColor.withValues(alpha: 0.06),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
    BoxShadow(
      color: shadowColor.withValues(alpha: 0.03),
      blurRadius: 3,
      offset: const Offset(0, 1),
    ),
  ];

  /// 菜单, 命令面板与弹窗使用的深度弥散阴影
  List<BoxShadow> get shadowPopover => [
    BoxShadow(
      color: shadowColor.withValues(alpha: 0.14),
      blurRadius: 28,
      spreadRadius: -4,
      offset: const Offset(0, 12),
    ),
    BoxShadow(
      color: shadowColor.withValues(alpha: 0.06),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];

  /// 根据预设与明暗模式获取对应 Token 集
  static MeloaThemeTokens resolve(
    AppThemePreset preset,
    Brightness brightness,
  ) => MeloaThemePalettes.resolve(preset, brightness);

  /// 导出为 WebView 编辑器可用的 CSS 变量映射
  Map<String, String> toCssVariables() {
    return {
      '--meloa-bg-canvas': _toCssHex(canvasBackground),
      '--meloa-bg-sidebar': _toCssHex(sidebarBackground),
      '--meloa-bg-elevated': _toCssHex(surfaceElevated),
      '--meloa-bg-hover': _toCssHex(surfaceHover),
      '--meloa-bg-selected': _toCssHex(surfaceSelected),
      '--meloa-border-subtle': _toCssHex(borderSubtle),
      '--meloa-border-strong': _toCssHex(borderStrong),
      '--meloa-text-primary': _toCssHex(textPrimary),
      '--meloa-text-secondary': _toCssHex(textSecondary),
      '--meloa-text-muted': _toCssHex(textMuted),
      '--meloa-accent': _toCssHex(accent),
      '--meloa-accent-soft': _toCssHex(accentSoft),
      '--meloa-accent-secondary': _toCssHex(secondaryAccent),
      '--meloa-code-bg': _toCssHex(codeBackground),
      '--meloa-code-text': _toCssHex(codeText),
      '--meloa-success': _toCssHex(success),
      '--meloa-warning': _toCssHex(warning),
      '--meloa-danger': _toCssHex(danger),
    };
  }

  static String _toCssHex(Color color) {
    final hex = color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2);
    return '#$hex';
  }

  @override
  MeloaThemeTokens copyWith({
    Color? canvasBackground,
    Color? sidebarBackground,
    Color? surfaceElevated,
    Color? surfaceGlass,
    Color? surfaceHover,
    Color? surfaceSelected,
    Color? borderSubtle,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? accent,
    Color? accentSoft,
    Color? secondaryAccent,
    Color? codeBackground,
    Color? codeText,
    Color? success,
    Color? warning,
    Color? danger,
    Color? shadowColor,
  }) {
    return MeloaThemeTokens(
      canvasBackground: canvasBackground ?? this.canvasBackground,
      sidebarBackground: sidebarBackground ?? this.sidebarBackground,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      surfaceGlass: surfaceGlass ?? this.surfaceGlass,
      surfaceHover: surfaceHover ?? this.surfaceHover,
      surfaceSelected: surfaceSelected ?? this.surfaceSelected,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      borderStrong: borderStrong ?? this.borderStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      secondaryAccent: secondaryAccent ?? this.secondaryAccent,
      codeBackground: codeBackground ?? this.codeBackground,
      codeText: codeText ?? this.codeText,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      shadowColor: shadowColor ?? this.shadowColor,
    );
  }

  @override
  MeloaThemeTokens lerp(ThemeExtension<MeloaThemeTokens>? other, double t) {
    if (other is! MeloaThemeTokens) {
      return this;
    }
    return MeloaThemeTokens(
      canvasBackground: Color.lerp(canvasBackground, other.canvasBackground, t)!,
      sidebarBackground: Color.lerp(sidebarBackground, other.sidebarBackground, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      surfaceGlass: Color.lerp(surfaceGlass, other.surfaceGlass, t)!,
      surfaceHover: Color.lerp(surfaceHover, other.surfaceHover, t)!,
      surfaceSelected: Color.lerp(surfaceSelected, other.surfaceSelected, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      secondaryAccent: Color.lerp(secondaryAccent, other.secondaryAccent, t)!,
      codeBackground: Color.lerp(codeBackground, other.codeBackground, t)!,
      codeText: Color.lerp(codeText, other.codeText, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      shadowColor: Color.lerp(shadowColor, other.shadowColor, t)!,
    );
  }
}

/// 便捷获取当前上下文的 [MeloaThemeTokens]
extension MeloaThemeContextX on BuildContext {
  MeloaThemeTokens get meloaTokens =>
      Theme.of(this).extension<MeloaThemeTokens>()!;
}
