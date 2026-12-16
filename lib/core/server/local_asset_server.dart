import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:meloa/core/logging/app_logger.dart';
import 'package:meloa/core/server/local_asset_handlers.dart';
import 'package:meloa/core/server/server_constants.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

export 'package:meloa/core/server/local_asset_handlers.dart'
    show LocalAssetPayload, LocalAssetReader, LocalAssetWriter;

part 'local_asset_server.g.dart';

/// 内置 `127.0.0.1` 回环服务容器, 仅负责启停生命周期, Token 鉴权, Debug CORS 与路由分发
final class LocalAssetServer {
  LocalAssetServer._({
    required this._server,
    required this._token,
    required this._logger,
    required this._editorHandler,
    required this._imageHandler,
  });

  static const String _devEditorUrl = String.fromEnvironment(
    AssetServerKeys.devEditorUrlEnv,
  );

  final HttpServer _server;
  final String _token;
  final AppLogger _logger;
  final BundledEditorAssetHandler _editorHandler;
  final LocalImageAssetHandler _imageHandler;
  StreamSubscription<HttpRequest>? _subscription;

  int get port => _server.port;

  /// 本地回环基础路径 (`http://127.0.0.1:<port>/<token>`)
  String get baseUrl =>
      'http://${InternetAddress.loopbackIPv4.address}:$port/$_token';

  /// WebView 编辑器入口地址 (Debug 指定 EDITOR_DEV_URL 时直连 Vite HMR)
  Uri get editorEntryUri {
    if (isUsingDevServer) {
      return Uri.parse(_devEditorUrl);
    }
    return Uri.parse(
      '$baseUrl/${AssetServerRoutes.editor}/${AssetServerRoutes.indexFile}',
    );
  }

  /// 是否处于 Debug 外部 Vite HMR 调试模式
  bool get isUsingDevServer => kDebugMode && _devEditorUrl.isNotEmpty;

  /// 更新默认图片存放相对目录名
  void updateImageAssetsDir(String dirName) {
    _imageHandler.updateImageAssetsDir(dirName);
  }

  /// 注册自定义资源读写处理器 (例如 Android SAF 内容提供器适配)
  void setCustomHandlers({LocalAssetReader? reader, LocalAssetWriter? writer}) {
    _imageHandler.setCustomHandlers(reader: reader, writer: writer);
  }

  /// 构造本地图片读取地址
  Uri buildLocalAssetUri({required String docPath, required String src}) {
    return Uri.parse('$baseUrl/${AssetServerRoutes.localAsset}').replace(
      queryParameters: {AssetServerKeys.doc: docPath, AssetServerKeys.src: src},
    );
  }

  /// 构造粘贴图片上传地址
  Uri buildUploadUri({required String docPath, required String ext}) {
    return Uri.parse(
      '$baseUrl/${AssetServerRoutes.localAsset}/${AssetServerRoutes.upload}',
    ).replace(
      queryParameters: {AssetServerKeys.doc: docPath, AssetServerKeys.ext: ext},
    );
  }

  /// 启动本地回环监听
  static Future<LocalAssetServer> start({
    required AppLogger logger,
    String imageAssetsDir = AssetServerKeys.defaultAssetsDir,
    String? allowedLocalRootDir,
  }) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final token = ServerTokenUtils.generateHex(
      AssetServerLimits.sessionTokenBytes,
    );
    final instance = LocalAssetServer._(
      server: server,
      token: token,
      logger: logger,
      editorHandler: const BundledEditorAssetHandler(),
      imageHandler: LocalImageAssetHandler(
        imageAssetsDir: imageAssetsDir,
        allowedRootDir: allowedLocalRootDir,
      ),
    );
    instance._subscription = server.listen(
      instance._handleRequest,
      onError: (Object error, StackTrace stackTrace) {
        logger.error('本地回环服务流异常', error: error, stackTrace: stackTrace);
      },
    );
    logger.info(
      '本地回环服务已启动: ${InternetAddress.loopbackIPv4.address}:${server.port} '
      '(${instance.isUsingDevServer ? 'Vite HMR 模式' : '离线打包模式'})',
    );
    return instance;
  }

  /// 关闭本地回环监听 (先 force 关闭底层连接, 避免 cancel 触发优雅关闭阻塞等待 WebView2 keep-alive 超时)
  Future<void> close() async {
    await _server.close(force: true);
    await _subscription?.cancel();
    _subscription = null;
  }

  Future<void> _handleRequest(HttpRequest request) async {
    try {
      _applyDebugCorsIfNeeded(request);
      if (request.method == 'OPTIONS') {
        request.response.statusCode = HttpStatus.noContent;
        await request.response.close();
        return;
      }

      final segments = request.uri.pathSegments;
      if (segments.length < 2 || segments.first != _token) {
        request.response.statusCode = HttpStatus.forbidden;
        await request.response.close();
        return;
      }

      final route = segments[1];
      if (request.method == 'GET' && route == AssetServerRoutes.editor) {
        await _editorHandler.serve(
          request.response,
          segments.skip(2).join('/'),
        );
        return;
      }

      if (request.method == 'GET' &&
          route == AssetServerRoutes.localAsset &&
          segments.length == 2) {
        await _imageHandler.serve(request);
        return;
      }

      if (request.method == 'POST' &&
          route == AssetServerRoutes.localAsset &&
          segments.length == 3 &&
          segments[2] == AssetServerRoutes.upload) {
        await _imageHandler.upload(request);
        return;
      }

      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
    } catch (error, stackTrace) {
      _logger.error(
        '处理回环请求失败: ${request.method} ${request.uri.path}',
        error: error,
        stackTrace: stackTrace,
      );
      request.response.statusCode = HttpStatus.internalServerError;
      await request.response.close();
    }
  }

  void _applyDebugCorsIfNeeded(HttpRequest request) {
    if (!isUsingDevServer) {
      return;
    }
    final devOrigin = Uri.parse(_devEditorUrl).origin;
    if (request.headers.value('origin') == devOrigin) {
      request.response.headers
        ..set('Access-Control-Allow-Origin', devOrigin)
        ..set('Access-Control-Allow-Methods', 'GET, POST, OPTIONS')
        ..set('Access-Control-Allow-Headers', 'Content-Type');
    }
  }
}

/// 在启动阶段通过 `ProviderScope.overrides` 注入已运行的 [LocalAssetServer]
@Riverpod(keepAlive: true)
LocalAssetServer localAssetServer(Ref ref) {
  throw UnimplementedError(
    'LocalAssetServer 必须在启动阶段通过 ProviderScope overrides 注入',
  );
}
