import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:meloa/core/server/server_constants.dart';
import 'package:path/path.dart' as p;

/// 本地资源读取结果载体
final class LocalAssetPayload {
  const LocalAssetPayload({required this.bytes, required this.mimeType});

  final Uint8List bytes;
  final String mimeType;
}

/// 自定义本地资源读取器 (用于后续接入 Android SAF 等非 dart:io 路径)
typedef LocalAssetReader =
    Future<LocalAssetPayload?> Function({
      required String docPath,
      required String relativePath,
    });

/// 自定义本地图片写入器 (用于后续接入 Android SAF 等非 dart:io 路径)
typedef LocalAssetWriter =
    Future<String> Function({
      required String docPath,
      required String assetsDirName,
      required String fileName,
      required Uint8List bytes,
    });

/// 处理 Flutter 离线打包的编辑器前端静态资源请求
final class BundledEditorAssetHandler {
  const BundledEditorAssetHandler();

  /// 从 `rootBundle` 读取并返回指定子路径资源
  Future<void> serve(HttpResponse response, String assetSubPath) async {
    final target = assetSubPath.isEmpty
        ? AssetServerRoutes.indexFile
        : assetSubPath;
    if (target.contains('..') || target.startsWith('/')) {
      await _sendStatus(response, HttpStatus.forbidden);
      return;
    }

    try {
      final data = await rootBundle.load(
        '${AssetServerRoutes.bundledAssetsRoot}/$target',
      );
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      await _sendBytes(response, bytes, MimeTypes.fromPath(target));
    } catch (_) {
      await _sendStatus(response, HttpStatus.notFound);
    }
  }
}

/// 处理当前文档关联的本地图片读取与粘贴上传请求
final class LocalImageAssetHandler {
  LocalImageAssetHandler({
    required String imageAssetsDir,
    String? allowedRootDir,
  }) : _imageAssetsDir = _normalizeDirName(imageAssetsDir),
       _allowedRootDir = allowedRootDir == null
           ? null
           : p.canonicalize(allowedRootDir);

  static final RegExp _windowsLocalDrivePattern = RegExp(r'^[A-Za-z]:\\');

  String _imageAssetsDir;
  final String? _allowedRootDir;
  LocalAssetReader? _customReader;
  LocalAssetWriter? _customWriter;

  void updateImageAssetsDir(String dirName) {
    _imageAssetsDir = _normalizeDirName(dirName);
  }

  void setCustomHandlers({LocalAssetReader? reader, LocalAssetWriter? writer}) {
    _customReader = reader;
    _customWriter = writer;
  }

  /// 读取本地图片 (支持相对路径与桌面端绝对路径, 强制图片后缀白名单校验)
  Future<void> serve(HttpRequest request) async {
    final docPath = request.uri.queryParameters[AssetServerKeys.doc] ?? '';
    final src = request.uri.queryParameters[AssetServerKeys.src] ?? '';
    if (docPath.isEmpty || src.isEmpty) {
      await _sendStatus(request.response, HttpStatus.badRequest);
      return;
    }

    if (_customReader != null) {
      final custom = await _customReader!(docPath: docPath, relativePath: src);
      if (custom != null) {
        await _sendBytes(request.response, custom.bytes, custom.mimeType);
        return;
      }
    }

    final resolvedPath = _resolveLocalImagePath(
      docPath: docPath,
      rawSrc: src,
      allowedRootDir: _allowedRootDir,
    );
    if (resolvedPath == null || !_isAllowedImagePath(resolvedPath)) {
      await _sendStatus(request.response, HttpStatus.forbidden);
      return;
    }

    final file = File(resolvedPath);
    if (!await file.exists()) {
      await _sendStatus(request.response, HttpStatus.notFound);
      return;
    }

    final bytes = await file.readAsBytes();
    await _sendBytes(request.response, bytes, MimeTypes.fromPath(resolvedPath));
  }

  /// 接收粘贴/拖入图片字节并落盘到文档同级资源目录
  Future<void> upload(HttpRequest request) async {
    final docPath = request.uri.queryParameters[AssetServerKeys.doc] ?? '';
    final rawExt =
        (request.uri.queryParameters[AssetServerKeys.ext] ??
                AssetServerKeys.defaultImageExt)
            .toLowerCase()
            .replaceFirst('.', '');
    if (docPath.isEmpty ||
        !AssetServerLimits.allowedImageExtensions.contains(rawExt)) {
      await _sendStatus(request.response, HttpStatus.badRequest);
      return;
    }

    final bytes = await _readBodyWithLimit(
      request,
      AssetServerLimits.maxUploadBytes,
    );
    if (bytes == null) {
      await _sendStatus(request.response, HttpStatus.requestEntityTooLarge);
      return;
    }
    if (bytes.isEmpty) {
      await _sendStatus(request.response, HttpStatus.badRequest);
      return;
    }

    final fileName = ServerTokenUtils.generateImageFileName(rawExt);
    final relativePath = await _persistImage(
      docPath: docPath,
      fileName: fileName,
      bytes: bytes,
    );
    if (relativePath == null) {
      await _sendStatus(request.response, HttpStatus.forbidden);
      return;
    }

    final payload = jsonEncode({AssetServerKeys.relativePath: relativePath});
    request.response
      ..statusCode = HttpStatus.ok
      ..headers.contentType = ContentType.json
      ..write(payload);
    await request.response.close();
  }

  Future<String?> _persistImage({
    required String docPath,
    required String fileName,
    required Uint8List bytes,
  }) async {
    if (_customWriter != null) {
      return _customWriter!(
        docPath: docPath,
        assetsDirName: _imageAssetsDir,
        fileName: fileName,
        bytes: bytes,
      );
    }

    final docDir = p.canonicalize(p.dirname(docPath));
    final targetDirPath = p.canonicalize(p.join(docDir, _imageAssetsDir));
    if (!p.isWithin(docDir, targetDirPath) && targetDirPath != docDir) {
      return null;
    }

    final targetDir = Directory(targetDirPath);
    await targetDir.create(recursive: true);
    final targetFile = File(p.join(targetDir.path, fileName));
    await targetFile.writeAsBytes(bytes, flush: true);
    return p.posix.join(_imageAssetsDir, fileName);
  }

  static String? _resolveLocalImagePath({
    required String docPath,
    required String rawSrc,
    String? allowedRootDir,
  }) {
    final trimmed = rawSrc.trim();
    if (trimmed.isEmpty) {
      return null;
    }

    String resolved;
    final parsedUri = Uri.tryParse(trimmed);
    if (parsedUri != null && parsedUri.scheme.toLowerCase() == 'file') {
      // 拒绝带远程主机名的 file://host/... UNC 形式 URI
      if (parsedUri.host.isNotEmpty) {
        return null;
      }
      try {
        final cleanUri = parsedUri.hasQuery || parsedUri.hasFragment
            ? Uri(scheme: 'file', pathSegments: parsedUri.pathSegments)
            : parsedUri;
        resolved = p.canonicalize(
          cleanUri.toFilePath(windows: Platform.isWindows),
        );
      } on UnsupportedError {
        return null;
      } on ArgumentError {
        return null;
      }
    } else if (parsedUri != null && parsedUri.scheme.length > 1) {
      return null;
    } else {
      final decodedSrc = _tryDecodeComponent(trimmed);
      final baseDir = p.canonicalize(p.dirname(docPath));
      resolved = p.canonicalize(p.join(baseDir, decodedSrc));
    }

    if (!_isSafeLocalDiskPath(resolved, allowedRootDir: allowedRootDir)) {
      return null;
    }
    return resolved;
  }

  static bool _isSafeLocalDiskPath(
    String resolvedPath, {
    String? allowedRootDir,
  }) {
    if (Platform.isWindows) {
      // 拒绝 Windows UNC 网络共享 (\\server\share) 与设备命名空间 (\\?\ / \\.\)
      if (resolvedPath.startsWith(r'\\') ||
          !_windowsLocalDrivePattern.hasMatch(resolvedPath)) {
        return false;
      }
    }
    if (allowedRootDir != null && !p.isWithin(allowedRootDir, resolvedPath)) {
      return false;
    }
    return true;
  }

  static String _tryDecodeComponent(String raw) {
    try {
      return Uri.decodeComponent(raw);
    } on ArgumentError {
      return raw;
    }
  }

  static bool _isAllowedImagePath(String filePath) {
    final ext = p.extension(filePath).toLowerCase().replaceFirst('.', '');
    return AssetServerLimits.allowedImageExtensions.contains(ext);
  }

  static String _normalizeDirName(String dirName) {
    final trimmed = dirName.trim();
    return trimmed.isEmpty ? AssetServerKeys.defaultAssetsDir : trimmed;
  }

  static Future<Uint8List?> _readBodyWithLimit(
    HttpRequest request,
    int maxBytes,
  ) async {
    final builder = BytesBuilder(copy: false);
    await for (final chunk in request) {
      if (builder.length + chunk.length > maxBytes) {
        return null;
      }
      builder.add(chunk);
    }
    return builder.takeBytes();
  }
}

Future<void> _sendBytes(
  HttpResponse response,
  Uint8List bytes,
  String mimeType,
) async {
  response
    ..statusCode = HttpStatus.ok
    ..headers.contentType = ContentType.parse(mimeType)
    ..headers.set(
      HttpHeaders.cacheControlHeader,
      AssetServerLimits.cacheControlNoCache,
    )
    ..add(bytes);
  await response.close();
}

Future<void> _sendStatus(HttpResponse response, int statusCode) async {
  response.statusCode = statusCode;
  await response.close();
}
