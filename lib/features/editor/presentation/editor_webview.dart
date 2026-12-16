import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';
import 'package:meloa/core/logging/app_logger.dart';
import 'package:meloa/core/server/local_asset_server.dart';
import 'package:meloa/core/storage/settings_store.dart';
import 'package:meloa/core/webview/webview_environment_provider.dart';
import 'package:meloa/features/editor/data/editor_bridge.dart';
import 'package:meloa/features/editor/domain/editor_models.dart';

/// 全局唯一常驻的 Markdown WebView 宿主, 负责环境隔离, 主题同步与外链导航拦截
class EditorWebView extends ConsumerStatefulWidget {
  const EditorWebView({super.key});

  @override
  ConsumerState<EditorWebView> createState() => _EditorWebViewState();
}

class _EditorWebViewState extends ConsumerState<EditorWebView> {
  InAppWebViewController? _controller;
  EditorThemePayload? _lastThemePayload;

  @override
  void dispose() {
    final controller = _controller;
    if (controller != null) {
      ref.read(editorBridgeProvider).detach(controller);
    }
    super.dispose();
  }

  void _syncThemeIfNeeded() {
    if (!mounted) {
      return;
    }
    final settings = ref.read(settingsControllerProvider);
    final payload = EditorThemePayload(
      isDark: Theme.of(context).brightness == Brightness.dark,
      cssVariables: context.meloaTokens.toCssVariables(),
      fontSize: settings.fontSize,
      editorMaxWidth: settings.editorMaxWidth,
    );
    if (payload == _lastThemePayload) {
      return;
    }
    _lastThemePayload = payload;
    unawaited(ref.read(editorBridgeProvider).applyTheme(payload));
  }

  @override
  Widget build(BuildContext context) {
    final webViewEnv = ref.watch(webViewEnvironmentProvider);
    if (Platform.isWindows && webViewEnv == null) {
      return const _WebViewUnavailableView();
    }

    // 订阅字号, 最大宽度, 明暗与主题 Token, 在帧尾按值去重同步到前端
    ref.watch(
      settingsControllerProvider.select((s) => (s.fontSize, s.editorMaxWidth)),
    );
    Theme.of(context);
    context.meloaTokens;
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncThemeIfNeeded());

    final entryUri = ref.watch(localAssetServerProvider).editorEntryUri;

    return InAppWebView(
      webViewEnvironment: webViewEnv,
      initialUrlRequest: URLRequest(url: WebUri.uri(entryUri)),
      initialSettings: InAppWebViewSettings(
        javaScriptEnabled: true,
        transparentBackground: false,
        scrollMultiplier: 3,
        isInspectable: kDebugMode,
        supportZoom: false,
      ),
      onWebViewCreated: (controller) {
        _controller = controller;
        ref.read(editorBridgeProvider).attach(controller);
        _syncThemeIfNeeded();
      },
      shouldOverrideUrlLoading: (controller, navigationAction) async {
        final targetUri = navigationAction.request.url;
        final isSameOrigin =
            targetUri != null &&
            targetUri.scheme == entryUri.scheme &&
            targetUri.host == entryUri.host &&
            targetUri.port == entryUri.port;
        return isSameOrigin
            ? NavigationActionPolicy.ALLOW
            : NavigationActionPolicy.CANCEL;
      },
      onReceivedError: (controller, request, error) {
        if (request.isForMainFrame == true) {
          ref
              .read(appLoggerProvider)
              .error('编辑器 WebView 加载主页面失败: ${error.description}');
        }
      },
    );
  }
}

class _WebViewUnavailableView extends StatelessWidget {
  const _WebViewUnavailableView();

  @override
  Widget build(BuildContext context) {
    final tokens = context.meloaTokens;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.globe, size: 32, color: tokens.warning),
          const SizedBox(height: 12),
          Text(
            '未检测到系统 WebView2 Runtime, 无法加载编辑器',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
          ),
        ],
      ),
    );
  }
}
