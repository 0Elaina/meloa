import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'webview_environment_provider.g.dart';

/// Windows 端便携 WebView2 运行环境, Android 端或缺失 WebView2 Runtime 时为 null
@Riverpod(keepAlive: true)
WebViewEnvironment? webViewEnvironment(Ref ref) => null;
