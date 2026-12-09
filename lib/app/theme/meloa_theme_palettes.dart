import 'package:flutter/material.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';
import 'package:meloa/core/storage/app_settings.dart';

/// 三套内置主题预设的浅/深色色板数据表
final class MeloaThemePalettes {
  const MeloaThemePalettes._();

  /// 根据预设与明暗模式解析对应的语义色板
  static MeloaThemeTokens resolve(
    AppThemePreset preset,
    Brightness brightness,
  ) {
    final isDark = brightness == Brightness.dark;
    return switch (preset) {
      AppThemePreset.iris => isDark ? irisDark : irisLight,
      AppThemePreset.sakura => isDark ? sakuraDark : sakuraLight,
      AppThemePreset.pine => isDark ? pineDark : pineLight,
    };
  }

  static const MeloaThemeTokens irisLight = MeloaThemeTokens(
    canvasBackground: Color(0xFFFCFBF9),
    sidebarBackground: Color(0xFFF3F1F8),
    surfaceElevated: Color(0xFFFFFFFF),
    surfaceGlass: Color(0xCCFFFFFF),
    surfaceHover: Color(0xFFEAE6F5),
    surfaceSelected: Color(0xFFDFD8F8),
    borderSubtle: Color(0xFFE5E0F0),
    borderStrong: Color(0xFFCEC5E6),
    textPrimary: Color(0xFF1E1B2E),
    textSecondary: Color(0xFF595370),
    textMuted: Color(0xFF8D87A6),
    accent: Color(0xFF6D5CE7),
    accentSoft: Color(0xFFEDE9FE),
    secondaryAccent: Color(0xFFDE6C9E),
    codeBackground: Color(0xFFF0ECF9),
    codeText: Color(0xFF563BD1),
    success: Color(0xFF10B981),
    warning: Color(0xFFD97706),
    danger: Color(0xFFE5484D),
    shadowColor: Color(0xFF2E225C),
  );

  static const MeloaThemeTokens irisDark = MeloaThemeTokens(
    canvasBackground: Color(0xFF14131D),
    sidebarBackground: Color(0xFF0F0E17),
    surfaceElevated: Color(0xFF1D1B2A),
    surfaceGlass: Color(0xCC1D1B2A),
    surfaceHover: Color(0xFF252236),
    surfaceSelected: Color(0xFF312B4A),
    borderSubtle: Color(0xFF29253C),
    borderStrong: Color(0xFF3D3759),
    textPrimary: Color(0xFFECEAF6),
    textSecondary: Color(0xFFA8A2C2),
    textMuted: Color(0xFF6F698A),
    accent: Color(0xFF9B8CFF),
    accentSoft: Color(0xFF2A2348),
    secondaryAccent: Color(0xFFF28DB8),
    codeBackground: Color(0xFF211E32),
    codeText: Color(0xFFC4B5FD),
    success: Color(0xFF34D399),
    warning: Color(0xFFFBBF24),
    danger: Color(0xFFF87171),
    shadowColor: Color(0xFF05040A),
  );

  static const MeloaThemeTokens sakuraLight = MeloaThemeTokens(
    canvasBackground: Color(0xFFFFFDFB),
    sidebarBackground: Color(0xFFFAF2F5),
    surfaceElevated: Color(0xFFFFFFFF),
    surfaceGlass: Color(0xCCFFFFFF),
    surfaceHover: Color(0xFFF5E6EC),
    surfaceSelected: Color(0xFFF3D8E3),
    borderSubtle: Color(0xFFEEDDE4),
    borderStrong: Color(0xFFDFC2CE),
    textPrimary: Color(0xFF2A1E24),
    textSecondary: Color(0xFF6B545F),
    textMuted: Color(0xFF9E8692),
    accent: Color(0xFFD95B8A),
    accentSoft: Color(0xFFFCE7F0),
    secondaryAccent: Color(0xFF8B74E0),
    codeBackground: Color(0xFFF8ECF1),
    codeText: Color(0xFFB83B6B),
    success: Color(0xFF10B981),
    warning: Color(0xFFD97706),
    danger: Color(0xFFE11D48),
    shadowColor: Color(0xFF522036),
  );

  static const MeloaThemeTokens sakuraDark = MeloaThemeTokens(
    canvasBackground: Color(0xFF1A1418),
    sidebarBackground: Color(0xFF130F12),
    surfaceElevated: Color(0xFF241C21),
    surfaceGlass: Color(0xCC241C21),
    surfaceHover: Color(0xFF2E232A),
    surfaceSelected: Color(0xFF3E2B36),
    borderSubtle: Color(0xFF33262E),
    borderStrong: Color(0xFF4A3743),
    textPrimary: Color(0xFFF5EBF0),
    textSecondary: Color(0xFFBDA6B2),
    textMuted: Color(0xFF836B78),
    accent: Color(0xFFF48FB1),
    accentSoft: Color(0xFF3B2330),
    secondaryAccent: Color(0xFFB5A4FF),
    codeBackground: Color(0xFF2A1F26),
    codeText: Color(0xFFF9B4CB),
    success: Color(0xFF34D399),
    warning: Color(0xFFFBBF24),
    danger: Color(0xFFFB7185),
    shadowColor: Color(0xFF0A0508),
  );

  static const MeloaThemeTokens pineLight = MeloaThemeTokens(
    canvasBackground: Color(0xFFFAFBF9),
    sidebarBackground: Color(0xFFEFF4F0),
    surfaceElevated: Color(0xFFFFFFFF),
    surfaceGlass: Color(0xCCFFFFFF),
    surfaceHover: Color(0xFFE3ECE6),
    surfaceSelected: Color(0xFFD3E4D9),
    borderSubtle: Color(0xFFDCE6DF),
    borderStrong: Color(0xFFBDCEBF),
    textPrimary: Color(0xFF1B2620),
    textSecondary: Color(0xFF4D6156),
    textMuted: Color(0xFF7E9487),
    accent: Color(0xFF2D7D5F),
    accentSoft: Color(0xFFDFF2E9),
    secondaryAccent: Color(0xFFC77D2B),
    codeBackground: Color(0xFFEAF2EC),
    codeText: Color(0xFF1F644A),
    success: Color(0xFF16A34A),
    warning: Color(0xFFC77D2B),
    danger: Color(0xFFDC2626),
    shadowColor: Color(0xFF143828),
  );

  static const MeloaThemeTokens pineDark = MeloaThemeTokens(
    canvasBackground: Color(0xFF121916),
    sidebarBackground: Color(0xFF0D1310),
    surfaceElevated: Color(0xFF1A241F),
    surfaceGlass: Color(0xCC1A241F),
    surfaceHover: Color(0xFF222F28),
    surfaceSelected: Color(0xFF2B3E34),
    borderSubtle: Color(0xFF24322B),
    borderStrong: Color(0xFF354A3F),
    textPrimary: Color(0xFFE7F0EB),
    textSecondary: Color(0xFF9FB5A8),
    textMuted: Color(0xFF698073),
    accent: Color(0xFF5CC49A),
    accentSoft: Color(0xFF1D382D),
    secondaryAccent: Color(0xFFE5A653),
    codeBackground: Color(0xFF1C2922),
    codeText: Color(0xFF86DFB9),
    success: Color(0xFF4ADE80),
    warning: Color(0xFFF5B759),
    danger: Color(0xFFF87171),
    shadowColor: Color(0xFF040A07),
  );
}
