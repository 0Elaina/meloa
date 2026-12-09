import 'dart:io';

import 'package:flutter/material.dart';
import 'package:meloa/app/theme/meloa_motion.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';
import 'package:meloa/core/storage/app_settings.dart';

/// 装配 Material 3 主题, 现代平台字体排版栈与 Meloa 语义 Token 扩展
final class AppTheme {
  const AppTheme._();

  static String? get _primaryFontFamily =>
      Platform.isWindows ? 'Segoe UI Variable' : null;

  static const List<String> _fontFamilyFallback = [
    'Microsoft YaHei UI',
    'Segoe UI',
    'PingFang SC',
    'Noto Sans SC',
    'sans-serif',
  ];

  /// 构建指定预设与明暗模式的完整 [ThemeData]
  static ThemeData build({
    required AppThemePreset preset,
    required Brightness brightness,
  }) {
    final tokens = MeloaThemeTokens.resolve(preset, brightness);
    final isDark = brightness == Brightness.dark;

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: tokens.accent,
      onPrimary: isDark ? const Color(0xFF12101A) : Colors.white,
      primaryContainer: tokens.accentSoft,
      onPrimaryContainer: tokens.textPrimary,
      secondary: tokens.secondaryAccent,
      onSecondary: isDark ? const Color(0xFF1A1015) : Colors.white,
      secondaryContainer: tokens.surfaceSelected,
      onSecondaryContainer: tokens.textPrimary,
      error: tokens.danger,
      onError: Colors.white,
      surface: tokens.canvasBackground,
      onSurface: tokens.textPrimary,
      surfaceContainerLowest: tokens.sidebarBackground,
      surfaceContainerLow: tokens.sidebarBackground,
      surfaceContainer: tokens.surfaceElevated,
      surfaceContainerHigh: tokens.surfaceHover,
      surfaceContainerHighest: tokens.surfaceSelected,
      onSurfaceVariant: tokens.textSecondary,
      outline: tokens.borderStrong,
      outlineVariant: tokens.borderSubtle,
    );

    final textTheme = _buildTextTheme(tokens);

    final baseTheme = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: _primaryFontFamily,
      fontFamilyFallback: _fontFamilyFallback,
      textTheme: textTheme,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: tokens.canvasBackground,
      canvasColor: tokens.canvasBackground,
      dividerColor: tokens.borderSubtle,
      splashFactory: NoSplash.splashFactory,
      highlightColor: tokens.surfaceHover.withValues(alpha: 0.6),
      hoverColor: tokens.surfaceHover,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        },
      ),
      extensions: [tokens],
    );

    return baseTheme.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.sidebarBackground,
        foregroundColor: tokens.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.titleSmall,
      ),
      dividerTheme: DividerThemeData(
        color: tokens.borderSubtle,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: tokens.surfaceElevated,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: MeloaRadius.card,
          side: BorderSide(color: tokens.borderSubtle),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: MeloaRadius.dialog,
          side: BorderSide(color: tokens.borderSubtle),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: tokens.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shadowColor: tokens.shadowColor.withValues(alpha: 0.2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: tokens.borderSubtle),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.surfaceElevated,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        hintStyle: textTheme.bodySmall?.copyWith(color: tokens.textMuted),
        border: OutlineInputBorder(
          borderRadius: MeloaRadius.control,
          borderSide: BorderSide(color: tokens.borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: MeloaRadius.control,
          borderSide: BorderSide(color: tokens.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: MeloaRadius.control,
          borderSide: BorderSide(color: tokens.accent, width: 1.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: tokens.surfaceElevated,
        contentTextStyle: textTheme.bodySmall?.copyWith(
          color: tokens.textPrimary,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: tokens.borderStrong),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: tokens.textSecondary,
          hoverColor: tokens.surfaceHover,
          shape: RoundedRectangleBorder(borderRadius: MeloaRadius.control),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: tokens.sidebarBackground,
        selectedColor: tokens.accentSoft,
        side: BorderSide(color: tokens.borderSubtle),
        shape: RoundedRectangleBorder(borderRadius: MeloaRadius.control),
        labelStyle: textTheme.labelMedium?.copyWith(color: tokens.textPrimary),
        checkmarkColor: tokens.accent,
      ),
      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(milliseconds: 450),
        decoration: BoxDecoration(
          color: tokens.surfaceElevated,
          borderRadius: MeloaRadius.control,
          border: Border.all(color: tokens.borderStrong),
          boxShadow: tokens.shadowSubtle,
        ),
        textStyle: textTheme.labelSmall?.copyWith(color: tokens.textPrimary),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbVisibility: const WidgetStatePropertyAll(false),
        thickness: const WidgetStatePropertyAll(6),
        radius: const Radius.circular(MeloaRadius.full),
        thumbColor: WidgetStatePropertyAll(
          tokens.textMuted.withValues(alpha: 0.35),
        ),
      ),
    );
  }

  static TextTheme _buildTextTheme(MeloaThemeTokens tokens) {
    TextStyle style({
      required double size,
      required FontWeight weight,
      required double height,
      required Color color,
      double? letterSpacing,
    }) {
      return TextStyle(
        fontFamily: _primaryFontFamily,
        fontFamilyFallback: _fontFamilyFallback,
        fontSize: size,
        fontWeight: weight,
        height: height,
        color: color,
        letterSpacing: letterSpacing,
      );
    }

    return TextTheme(
      headlineSmall: style(
        size: 20,
        weight: FontWeight.w600,
        height: 1.35,
        color: tokens.textPrimary,
        letterSpacing: -0.2,
      ),
      titleMedium: style(
        size: 16,
        weight: FontWeight.w600,
        height: 1.4,
        color: tokens.textPrimary,
      ),
      titleSmall: style(
        size: 14,
        weight: FontWeight.w600,
        height: 1.4,
        color: tokens.textPrimary,
      ),
      bodyLarge: style(
        size: 15,
        weight: FontWeight.w400,
        height: 1.6,
        color: tokens.textPrimary,
      ),
      bodyMedium: style(
        size: 14,
        weight: FontWeight.w400,
        height: 1.55,
        color: tokens.textPrimary,
      ),
      bodySmall: style(
        size: 13,
        weight: FontWeight.w400,
        height: 1.45,
        color: tokens.textSecondary,
      ),
      labelLarge: style(
        size: 13,
        weight: FontWeight.w500,
        height: 1.3,
        color: tokens.textPrimary,
      ),
      labelMedium: style(
        size: 12,
        weight: FontWeight.w500,
        height: 1.3,
        color: tokens.textSecondary,
      ),
      labelSmall: style(
        size: 11,
        weight: FontWeight.w500,
        height: 1.25,
        color: tokens.textMuted,
      ),
    );
  }
}
