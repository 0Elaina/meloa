import 'package:json_annotation/json_annotation.dart';

/// 编辑器桥接层共享常量与协议枚举
final class EditorBridgeConstants {
  const EditorBridgeConstants._();

  /// Flutter `addJavaScriptHandler` 与前端 `callHandler` 使用的通道名
  static const String jsHandlerName = 'meloaEditor';

  /// 前端挂载在 `window` 上的全局命令对象名
  static const String jsBridgeGlobal = '__meloaEditor';

  /// 新建文档保存框自动补全的后缀
  static const String defaultMarkdownExt = '.md';
}

/// 供 JS 侧拦截快捷键后上报给 Flutter 的动作标识
@JsonEnum()
enum EditorShortcutAction {
  save,
  newFile,
  openFile,
  closeDocument,
  openSettings,
  zoomIn,
  zoomOut,
  zoomReset,
  toggleLeftSidebar,
  toggleRightSidebar,
}

/// Flutter 菜单栏派发给前端编辑器的标准编辑命令
enum EditorEditCommand { undo, redo, cut, copy, selectAll }
