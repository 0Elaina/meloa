import 'dart:math';

import 'package:path/path.dart' as p;

/// 回环服务路由路径常量
final class AssetServerRoutes {
  const AssetServerRoutes._();

  static const String editor = 'editor';
  static const String localAsset = 'local-asset';
  static const String upload = 'upload';
  static const String indexFile = 'index.html';
  static const String bundledAssetsRoot = 'assets/editor';
}

/// 回环服务查询参数与响应键名常量
final class AssetServerKeys {
  const AssetServerKeys._();

  static const String doc = 'doc';
  static const String src = 'src';
  static const String ext = 'ext';
  static const String relativePath = 'relativePath';
  static const String defaultImageExt = 'png';
  static const String defaultAssetsDir = 'assets';
  static const String devEditorUrlEnv = 'EDITOR_DEV_URL';
}

/// 回环服务安全限额与白名单常量
final class AssetServerLimits {
  const AssetServerLimits._();

  static const int sessionTokenBytes = 24;
  static const int fileSuffixBytes = 2;
  static const int maxUploadBytes = 25 * 1024 * 1024;
  static const String cacheControlNoCache = 'no-cache';

  static const Set<String> allowedImageExtensions = {
    'png',
    'jpg',
    'jpeg',
    'gif',
    'webp',
    'svg',
    'bmp',
    'avif',
    'ico',
  };
}

/// 静态资源与图片 MIME 类型解析
final class MimeTypes {
  const MimeTypes._();

  static const String _fallback = 'application/octet-stream';

  static const Map<String, String> _byExtension = {
    '.html': 'text/html; charset=utf-8',
    '.htm': 'text/html; charset=utf-8',
    '.js': 'application/javascript; charset=utf-8',
    '.mjs': 'application/javascript; charset=utf-8',
    '.css': 'text/css; charset=utf-8',
    '.json': 'application/json; charset=utf-8',
    '.svg': 'image/svg+xml',
    '.png': 'image/png',
    '.jpg': 'image/jpeg',
    '.jpeg': 'image/jpeg',
    '.gif': 'image/gif',
    '.webp': 'image/webp',
    '.avif': 'image/avif',
    '.bmp': 'image/bmp',
    '.ico': 'image/x-icon',
    '.woff2': 'font/woff2',
    '.woff': 'font/woff',
    '.ttf': 'font/ttf',
    '.wasm': 'application/wasm',
  };

  /// 根据文件后缀推断 MIME 类型
  static String fromPath(String filePath) {
    final ext = p.extension(filePath).toLowerCase();
    return _byExtension[ext] ?? _fallback;
  }
}

/// 会话 Token 与防冲突图片文件名生成工具
final class ServerTokenUtils {
  const ServerTokenUtils._();

  static final Random _secureRandom = Random.secure();

  /// 生成指定字节长度的十六进制随机串
  static String generateHex(int byteLength) {
    final buffer = StringBuffer();
    for (var i = 0; i < byteLength; i++) {
      buffer.write(_secureRandom.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  /// 生成 `YYYYMMDD_HHmmss_<短随机码>.<ext>` 格式图片名
  static String generateImageFileName(String ext) {
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    final ss = now.second.toString().padLeft(2, '0');
    final suffix = generateHex(AssetServerLimits.fileSuffixBytes);
    return '$y$m${d}_$hh$mm${ss}_$suffix.$ext';
  }
}
