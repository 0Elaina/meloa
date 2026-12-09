import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meloa/core/lifecycle/app_lifecycle_coordinator.dart';
import 'package:window_manager/window_manager.dart';

/// 根级生命周期宿主组件, 隔离桌面关窗事件与移动端前后台切换监听
class AppLifecycleHost extends ConsumerStatefulWidget {
  const AppLifecycleHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppLifecycleHost> createState() => _AppLifecycleHostState();
}

class _AppLifecycleHostState extends ConsumerState<AppLifecycleHost>
    with WidgetsBindingObserver, WindowListener {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (Platform.isWindows) {
      windowManager.addListener(this);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (Platform.isWindows) {
      windowManager.removeListener(this);
    }
    super.dispose();
  }

  @override
  void onWindowClose() {
    unawaited(
      ref.read(appLifecycleCoordinatorProvider).handleWindowsCloseRequested(),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (Platform.isAndroid && state == AppLifecycleState.paused) {
      unawaited(
        ref.read(appLifecycleCoordinatorProvider).handleEnterBackground(),
      );
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
