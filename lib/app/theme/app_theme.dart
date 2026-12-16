import 'dart:io';

import 'package:flutter/material.dart';
import 'package:meloa/app/theme/meloa_motion.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';
import 'package:meloa/core/storage/app_settings.dart';

/// 装配 Material 3 主题, 桌面级原生控件精修与 Meloa 语义 Token 扩展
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
      onPrimary: isDark ? const Color(0xFF0C1220) : Colors.white,
      primaryContainer: tokens.accentSoft,
      onPrimaryContainer: tokens.textPrimary,
      secondary: tokens.secondaryAccent,
      onSecondary: isDark ? const Color(0xFF101319) : Colors.white,
      secondaryContainer: tokens.surfaceSelected,
      onSecondaryContainer: tokens.textPrimary,
      error: tokens.danger,
      onError: Colors.white,
      surface: tokens.canvasBackground,
      onSurface: tokens.textPrimary,
      surfaceContainerLowest: tokens.chromeBackground,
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
      scaffoldBackgroundColor: tokens.chromeBackground,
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
        backgroundColor: tokens.chromeBackground,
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
        elevation: 16,
        shadowColor: tokens.shadowColor.withValues(alpha: isDark ? 0.5 : 0.16),
        shape: RoundedRectangleBorder(
          borderRadius: MeloaRadius.dialog,
          side: BorderSide(color: tokens.glassBorder),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: tokens.surfaceElevated.withValues(alpha: isDark ? 0.95 : 0.98),
        surfaceTintColor: Colors.transparent,
        elevation: 12,
        shadowColor: tokens.shadowColor.withValues(alpha: isDark ? 0.45 : 0.14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(11),
          side: BorderSide(color: tokens.glassBorder),
        ),
      ),
      menuTheme: _buildMenuTheme(tokens, isDark),
      menuButtonTheme: _buildMenuButtonTheme(tokens, textTheme),
      filledButtonTheme: _buildFilledButtonTheme(tokens, textTheme, isDark),
      outlinedButtonTheme: _buildOutlinedButtonTheme(tokens, textTheme),
      textButtonTheme: _buildTextButtonTheme(tokens, textTheme),
      sliderTheme: _buildSliderTheme(tokens, isDark),
      switchTheme: _buildSwitchTheme(tokens, isDark),
      segmentedButtonTheme: _buildSegmentedButtonTheme(tokens, textTheme),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.sidebarBackground,
        hoverColor: tokens.surfaceHover.withValues(alpha: 0.45),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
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
        backgroundColor: tokens.surfaceElevated.withValues(
          alpha: isDark ? 0.94 : 0.97,
        ),
        elevation: 10,
        contentTextStyle: textTheme.bodySmall?.copyWith(
          color: tokens.textPrimary,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: tokens.glassBorder),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: tokens.textSecondary,
          hoverColor: tokens.surfaceHover,
          highlightColor: tokens.surfaceSelected.withValues(alpha: 0.5),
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
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      ),
      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(milliseconds: 420),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: tokens.surfaceElevated.withValues(alpha: isDark ? 0.95 : 0.98),
          borderRadius: MeloaRadius.chip,
          border: Border.all(color: tokens.glassBorder),
          boxShadow: tokens.shadowSubtle,
        ),
        textStyle: textTheme.labelSmall?.copyWith(color: tokens.textPrimary),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbVisibility: const WidgetStatePropertyAll(false),
        thickness: const WidgetStatePropertyAll(5),
        radius: const Radius.circular(MeloaRadius.full),
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered) ||
              states.contains(WidgetState.dragged)) {
            return tokens.textMuted.withValues(alpha: 0.65);
          }
          return tokens.textMuted.withValues(alpha: 0.32);
        }),
      ),
    );
  }

  static MenuThemeData _buildMenuTheme(MeloaThemeTokens tokens, bool isDark) {
    return MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(
          tokens.surfaceElevated.withValues(alpha: isDark ? 0.94 : 0.97),
        ),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(14),
        shadowColor: WidgetStatePropertyAll(
          tokens.shadowColor.withValues(alpha: isDark ? 0.55 : 0.16),
        ),
        padding: const WidgetStatePropertyAll(EdgeInsets.all(5)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
            side: BorderSide(color: tokens.glassBorder),
          ),
        ),
      ),
    );
  }

  static MenuButtonThemeData _buildMenuButtonTheme(
    MeloaThemeTokens tokens,
    TextTheme textTheme,
  ) {
    return MenuButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(196, 30)),
        maximumSize: const WidgetStatePropertyAll(Size(double.infinity, 32)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 10),
        ),
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
        ),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return Colors.transparent;
          }
          if (states.contains(WidgetState.hovered) ||
              states.contains(WidgetState.focused)) {
            return tokens.surfaceHover;
          }
          return Colors.transparent;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return tokens.textMuted.withValues(alpha: 0.55);
          }
          return tokens.textPrimary;
        }),
        iconColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return tokens.textMuted.withValues(alpha: 0.45);
          }
          if (states.contains(WidgetState.hovered) ||
              states.contains(WidgetState.focused)) {
            return tokens.textPrimary;
          }
          return tokens.textSecondary;
        }),
        textStyle: WidgetStatePropertyAll(
          textTheme.bodySmall?.copyWith(fontSize: 12.5, height: 1.25),
        ),
      ),
    );
  }

  static FilledButtonThemeData _buildFilledButtonTheme(
    MeloaThemeTokens tokens,
    TextTheme textTheme,
    bool isDark,
  ) {
    return FilledButtonThemeData(
      style: FilledButton.styleFrom(
        elevation: 0,
        backgroundColor: tokens.accent,
        foregroundColor: isDark ? const Color(0xFF0C1220) : Colors.white,
        minimumSize: const Size(0, 34),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: MeloaRadius.control),
        textStyle: textTheme.labelLarge,
      ),
    );
  }

  static OutlinedButtonThemeData _buildOutlinedButtonTheme(
    MeloaThemeTokens tokens,
    TextTheme textTheme,
  ) {
    return OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: tokens.textPrimary,
        minimumSize: const Size(0, 34),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        side: BorderSide(color: tokens.borderStrong),
        shape: RoundedRectangleBorder(borderRadius: MeloaRadius.control),
        textStyle: textTheme.labelLarge,
      ),
    );
  }

  static TextButtonThemeData _buildTextButtonTheme(
    MeloaThemeTokens tokens,
    TextTheme textTheme,
  ) {
    return TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: tokens.textSecondary,
        minimumSize: const Size(0, 32),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: MeloaRadius.control),
        textStyle: textTheme.labelLarge,
      ),
    );
  }

  static SliderThemeData _buildSliderTheme(
    MeloaThemeTokens tokens,
    bool isDark,
  ) {
    return SliderThemeData(
      trackHeight: 3.5,
      activeTrackColor: tokens.accent,
      inactiveTrackColor: tokens.borderSubtle,
      thumbColor: isDark ? tokens.textPrimary : tokens.accent,
      overlayColor: tokens.accent.withValues(alpha: 0.14),
      thumbShape: const RoundSliderThumbShape(
        enabledThumbRadius: 7,
        elevation: 2,
        pressedElevation: 4,
      ),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
      tickMarkShape: SliderTickMarkShape.noTickMark,
      valueIndicatorColor: tokens.surfaceElevated,
      valueIndicatorTextStyle: TextStyle(
        color: tokens.textPrimary,
        fontSize: 11,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  static SwitchThemeData _buildSwitchTheme(
    MeloaThemeTokens tokens,
    bool isDark,
  ) {
    return SwitchThemeData(
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      trackOutlineWidth: const WidgetStatePropertyAll(1),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return Colors.transparent;
        }
        return tokens.borderStrong;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return tokens.accent;
        }
        return tokens.surfaceHover;
      }),
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return isDark ? const Color(0xFF0C1220) : Colors.white;
        }
        return tokens.textSecondary;
      }),
    );
  }

  static SegmentedButtonThemeData _buildSegmentedButtonTheme(
    MeloaThemeTokens tokens,
    TextTheme textTheme,
  ) {
    return SegmentedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(0, 34)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        ),
        visualDensity: VisualDensity.compact,
        side: WidgetStatePropertyAll(BorderSide(color: tokens.borderSubtle)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: MeloaRadius.control),
        ),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return tokens.accentSoft;
          }
          if (states.contains(WidgetState.hovered)) {
            return tokens.surfaceHover;
          }
          return tokens.sidebarBackground;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return tokens.accent;
          }
          return tokens.textSecondary;
        }),
        textStyle: WidgetStatePropertyAll(
          textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w500),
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
        letterSpacing: -0.25,
      ),
      titleMedium: style(
        size: 15.5,
        weight: FontWeight.w600,
        height: 1.4,
        color: tokens.textPrimary,
        letterSpacing: -0.1,
      ),
      titleSmall: style(
        size: 13.5,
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
        size: 13.5,
        weight: FontWeight.w400,
        height: 1.5,
        color: tokens.textPrimary,
      ),
      bodySmall: style(
        size: 12.5,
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
