import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meloa/app/pages/editor_host_page.dart';
import 'package:meloa/app/theme/app_theme.dart';
import 'package:meloa/app/theme/meloa_motion.dart';
import 'package:meloa/app/widgets/app_lifecycle_host.dart';
import 'package:meloa/core/feedback/app_notifier.dart';
import 'package:meloa/core/storage/settings_store.dart';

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
      home: const AppLifecycleHost(child: EditorHostPage()),
    );
  }
}
