import 'package:flutter/material.dart';
import 'package:meloa/app/theme/meloa_theme_palettes.dart';
import 'package:meloa/core/storage/app_settings.dart';

/// Meloa 统一语义色彩, 层次与弥散阴影 Token, 同时用于 Flutter 外壳与 WebView CSS 变量同步
@immutable
final class MeloaThemeTokens extends ThemeExtension<MeloaThemeTokens> {
  const MeloaThemeTokens({
    required this.chromeBackground,
    required this.canvasBackground,
    required this.sidebarBackground,
    required this.surfaceElevated,
    required this.surfaceGlass,
    required this.glassBorder,
    required this.surfaceHover,
    required this.surfaceSelected,
    required this.borderSubtle,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.headingPrimary,
    required this.headingAccent,
    required this.linkColor,
    required this.quoteBackground,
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

  final Color chromeBackground;
  final Color canvasBackground;
  final Color sidebarBackground;
  final Color surfaceElevated;
  final Color surfaceGlass;
  final Color glassBorder;
  final Color surfaceHover;
  final Color surfaceSelected;
  final Color borderSubtle;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color headingPrimary;
  final Color headingAccent;
  final Color linkColor;
  final Color quoteBackground;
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
      '--meloa-bg-chrome': _toCssColor(chromeBackground),
      '--meloa-bg-canvas': _toCssColor(canvasBackground),
      '--meloa-bg-sidebar': _toCssColor(sidebarBackground),
      '--meloa-bg-elevated': _toCssColor(surfaceElevated),
      '--meloa-bg-glass': _toCssColor(surfaceGlass),
      '--meloa-border-glass': _toCssColor(glassBorder),
      '--meloa-bg-hover': _toCssColor(surfaceHover),
      '--meloa-bg-selected': _toCssColor(surfaceSelected),
      '--meloa-border-subtle': _toCssColor(borderSubtle),
      '--meloa-border-strong': _toCssColor(borderStrong),
      '--meloa-text-primary': _toCssColor(textPrimary),
      '--meloa-text-secondary': _toCssColor(textSecondary),
      '--meloa-text-muted': _toCssColor(textMuted),
      '--meloa-heading-primary': _toCssColor(headingPrimary),
      '--meloa-heading-accent': _toCssColor(headingAccent),
      '--meloa-link': _toCssColor(linkColor),
      '--meloa-quote-bg': _toCssColor(quoteBackground),
      '--meloa-accent': _toCssColor(accent),
      '--meloa-accent-soft': _toCssColor(accentSoft),
      '--meloa-accent-secondary': _toCssColor(secondaryAccent),
      '--meloa-code-bg': _toCssColor(codeBackground),
      '--meloa-code-text': _toCssColor(codeText),
      '--meloa-success': _toCssColor(success),
      '--meloa-warning': _toCssColor(warning),
      '--meloa-danger': _toCssColor(danger),
    };
  }

  static String _toCssColor(Color color) {
    final argb = color.toARGB32();
    final a = (argb >> 24) & 0xFF;
    final r = (argb >> 16) & 0xFF;
    final g = (argb >> 8) & 0xFF;
    final b = argb & 0xFF;
    if (a < 255) {
      final alpha = (a / 255.0).toStringAsFixed(3);
      return 'rgba($r, $g, $b, $alpha)';
    }
    final hex = argb.toRadixString(16).padLeft(8, '0').substring(2);
    return '#$hex';
  }

  @override
  MeloaThemeTokens copyWith({
    Color? chromeBackground,
    Color? canvasBackground,
    Color? sidebarBackground,
    Color? surfaceElevated,
    Color? surfaceGlass,
    Color? glassBorder,
    Color? surfaceHover,
    Color? surfaceSelected,
    Color? borderSubtle,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? headingPrimary,
    Color? headingAccent,
    Color? linkColor,
    Color? quoteBackground,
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
      chromeBackground: chromeBackground ?? this.chromeBackground,
      canvasBackground: canvasBackground ?? this.canvasBackground,
      sidebarBackground: sidebarBackground ?? this.sidebarBackground,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      surfaceGlass: surfaceGlass ?? this.surfaceGlass,
      glassBorder: glassBorder ?? this.glassBorder,
      surfaceHover: surfaceHover ?? this.surfaceHover,
      surfaceSelected: surfaceSelected ?? this.surfaceSelected,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      borderStrong: borderStrong ?? this.borderStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      headingPrimary: headingPrimary ?? this.headingPrimary,
      headingAccent: headingAccent ?? this.headingAccent,
      linkColor: linkColor ?? this.linkColor,
      quoteBackground: quoteBackground ?? this.quoteBackground,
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
      chromeBackground: Color.lerp(
        chromeBackground,
        other.chromeBackground,
        t,
      )!,
      canvasBackground: Color.lerp(
        canvasBackground,
        other.canvasBackground,
        t,
      )!,
      sidebarBackground: Color.lerp(
        sidebarBackground,
        other.sidebarBackground,
        t,
      )!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      surfaceGlass: Color.lerp(surfaceGlass, other.surfaceGlass, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      surfaceHover: Color.lerp(surfaceHover, other.surfaceHover, t)!,
      surfaceSelected: Color.lerp(surfaceSelected, other.surfaceSelected, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      headingPrimary: Color.lerp(headingPrimary, other.headingPrimary, t)!,
      headingAccent: Color.lerp(headingAccent, other.headingAccent, t)!,
      linkColor: Color.lerp(linkColor, other.linkColor, t)!,
      quoteBackground: Color.lerp(quoteBackground, other.quoteBackground, t)!,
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
