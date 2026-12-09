import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:meloa/app/theme/app_theme.dart';
import 'package:meloa/app/theme/meloa_motion.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';
import 'package:meloa/app/widgets/app_lifecycle_host.dart';
import 'package:meloa/app/widgets/desktop_title_bar.dart';
import 'package:meloa/core/feedback/app_notifier.dart';
import 'package:meloa/core/paths/app_paths.dart';
import 'package:meloa/core/storage/app_settings.dart';
import 'package:meloa/core/storage/settings_store.dart';
import 'package:meloa/core/webview/webview_environment_provider.dart';

/// 应用根组件
class MeloaApp extends ConsumerWidget {
  const MeloaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);

    return MaterialApp(
      title: 'Meloa',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      locale: const Locale('zh', 'CN'),
      supportedLocales: const [Locale('zh', 'CN')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.build(
        preset: settings.themePreset,
        brightness: Brightness.light,
      ),
      darkTheme: AppTheme.build(
        preset: settings.themePreset,
        brightness: Brightness.dark,
      ),
      themeMode: settings.themeMode.toThemeMode(),
      themeAnimationDuration: MeloaMotion.normal,
      themeAnimationCurve: MeloaMotion.easeOut,
      home: const AppLifecycleHost(child: _MeloaShellPlaceholder()),
    );
  }
}

/// 阶段占位欢迎页, 用于验证双端基础能力, 多主题与微动效效果
class _MeloaShellPlaceholder extends ConsumerWidget {
  const _MeloaShellPlaceholder();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.meloaTokens;
    final brightness = Theme.of(context).brightness;
    final textTheme = Theme.of(context).textTheme;
    final settings = ref.watch(settingsControllerProvider);
    final paths = ref.watch(appPathsProvider);
    final webViewEnv = ref.watch(webViewEnvironmentProvider);
    final notifier = ref.read(settingsControllerProvider.notifier);

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.4, -0.55),
                  radius: 1.25,
                  colors: [
                    tokens.accent.withValues(alpha: 0.08),
                    tokens.secondaryAccent.withValues(alpha: 0.03),
                    tokens.canvasBackground,
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            top: Platform.isWindows ? DesktopTitleBar.height : 0,
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: tokens.surfaceElevated,
                      borderRadius: MeloaRadius.dialog,
                      border: Border.all(color: tokens.borderSubtle),
                      boxShadow: tokens.shadowPopover,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: tokens.accentSoft,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                LucideIcons.feather,
                                size: 20,
                                color: tokens.accent,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Meloa 基础底座已就绪',
                                  style: textTheme.titleMedium,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '纯客户端离线 Markdown 写作空间',
                                  style: textTheme.labelMedium,
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        _StatusRow(
                          icon: LucideIcons.folder,
                          iconColor: tokens.accent,
                          label: '数据目录: ${paths.dataDir.path}',
                        ),
                        if (Platform.isWindows) ...[
                          const SizedBox(height: 8),
                          _StatusRow(
                            icon: LucideIcons.globe,
                            iconColor: webViewEnv != null
                                ? tokens.success
                                : tokens.warning,
                            label: webViewEnv != null
                                ? 'WebView2 便携环境: 已隔离至 data/webview2'
                                : 'WebView2 便携环境: 未检测到系统 Runtime',
                            textColor: webViewEnv != null
                                ? tokens.success
                                : tokens.warning,
                          ),
                        ],
                        const SizedBox(height: 22),
                        Row(
                          children: [
                            Icon(
                              LucideIcons.palette,
                              size: 14,
                              color: tokens.textMuted,
                            ),
                            const SizedBox(width: 6),
                            Text('主题预设', style: textTheme.labelMedium),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: AppThemePreset.values.map((preset) {
                            final previewTokens = MeloaThemeTokens.resolve(
                              preset,
                              brightness,
                            );
                            final selected = settings.themePreset == preset;
                            return _ThemePresetCard(
                              label: preset.label,
                              accent: previewTokens.accent,
                              secondary: previewTokens.secondaryAccent,
                              selected: selected,
                              onTap: () => notifier.update(
                                (s) => s.copyWith(themePreset: preset),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 20),
                        Text('明暗模式', style: textTheme.labelMedium),
                        const SizedBox(height: 10),
                        SegmentedButton<AppThemePreference>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(
                              value: AppThemePreference.system,
                              icon: Icon(LucideIcons.monitor, size: 15),
                              label: Text('跟随系统'),
                            ),
                            ButtonSegment(
                              value: AppThemePreference.light,
                              icon: Icon(LucideIcons.sun, size: 15),
                              label: Text('浅色'),
                            ),
                            ButtonSegment(
                              value: AppThemePreference.dark,
                              icon: Icon(LucideIcons.moon, size: 15),
                              label: Text('深色'),
                            ),
                          ],
                          selected: {settings.themeMode},
                          onSelectionChanged: (selection) => notifier.update(
                            (s) => s.copyWith(themeMode: selection.first),
                          ),
                        ),
                      ],
                    ),
                  )
                      .animate()
                      .fadeIn(
                        duration: MeloaMotion.slow,
                        curve: MeloaMotion.emphasized,
                      )
                      .slideY(
                        begin: 0.04,
                        end: 0,
                        duration: MeloaMotion.slow,
                        curve: MeloaMotion.emphasized,
                      ),
                ),
              ),
            ),
          ),
          if (Platform.isWindows)
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: DesktopTitleBar(),
            ),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    this.textColor,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final textStyle = Theme.of(context).textTheme.bodySmall;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 15, color: iconColor),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: textStyle?.copyWith(color: textColor ?? textStyle.color),
          ),
        ),
      ],
    );
  }
}

class _ThemePresetCard extends StatelessWidget {
  const _ThemePresetCard({
    required this.label,
    required this.accent,
    required this.secondary,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color accent;
  final Color secondary;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.meloaTokens;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: MeloaMotion.fast,
          curve: MeloaMotion.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? tokens.accentSoft : tokens.sidebarBackground,
            borderRadius: MeloaRadius.control,
            border: Border.all(
              color: selected ? tokens.accent : tokens.borderSubtle,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [accent, secondary],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: selected ? tokens.accent : tokens.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
