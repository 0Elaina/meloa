import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:meloa/features/editor/domain/editor_constants.dart';
import 'package:path/path.dart' as p;

part 'editor_models.freezed.dart';
part 'editor_models.g.dart';

/// 编辑器当前打开文档的运行期状态
@freezed
abstract class EditorDocumentState with _$EditorDocumentState {
  const EditorDocumentState._();

  const factory EditorDocumentState({
    String? filePath,
    @Default(false) bool isLoading,
    @Default(false) bool isDirty,
    @Default(false) bool isSaving,
    @Default(false) bool hasExternalConflict,
    @Default(0) int revision,
    DateTime? lastSavedAt,
    String? errorMessage,
  }) = _EditorDocumentState;

  bool get hasDocument => filePath != null;

  String get fileName => filePath == null ? '' : p.basename(filePath!);
}

/// Dart 派发给前端加载文档的载荷
@freezed
abstract class EditorLoadPayload with _$EditorLoadPayload {
  const factory EditorLoadPayload({
    required String docId,
    required String markdown,
    required String assetServerBaseUrl,
  }) = _EditorLoadPayload;

  factory EditorLoadPayload.fromJson(Map<String, Object?> json) =>
      _$EditorLoadPayloadFromJson(json);
}

/// Dart 派发给前端同步主题与排版的载荷
@freezed
abstract class EditorThemePayload with _$EditorThemePayload {
  const factory EditorThemePayload({
    required bool isDark,
    required Map<String, String> cssVariables,
    required double fontSize,
    required double editorMaxWidth,
  }) = _EditorThemePayload;

  factory EditorThemePayload.fromJson(Map<String, Object?> json) =>
      _$EditorThemePayloadFromJson(json);
}

/// 前端 getMarkdown 返回的正文快照
@freezed
abstract class EditorMarkdownSnapshot with _$EditorMarkdownSnapshot {
  const factory EditorMarkdownSnapshot({
    required String docId,
    required int revision,
    required String markdown,
  }) = _EditorMarkdownSnapshot;

  factory EditorMarkdownSnapshot.fromJson(Map<String, Object?> json) =>
      _$EditorMarkdownSnapshotFromJson(json);
}

/// 前端上行给 Dart 的强类型桥接事件
@Freezed(unionKey: 'type')
sealed class EditorBridgeEvent with _$EditorBridgeEvent {
  @FreezedUnionValue('ready')
  const factory EditorBridgeEvent.ready() = EditorReadyEvent;

  @FreezedUnionValue('docChanged')
  const factory EditorBridgeEvent.docChanged({
    required String docId,
    required int revision,
  }) = EditorDocChangedEvent;

  @FreezedUnionValue('shortcut')
  const factory EditorBridgeEvent.shortcut({
    required EditorShortcutAction action,
  }) = EditorShortcutEvent;

  @FreezedUnionValue('openExternalLink')
  const factory EditorBridgeEvent.openExternalLink({required String url}) =
      EditorOpenExternalLinkEvent;

  @FreezedUnionValue('error')
  const factory EditorBridgeEvent.error({required String message}) =
      EditorErrorEvent;

  factory EditorBridgeEvent.fromJson(Map<String, Object?> json) =>
      _$EditorBridgeEventFromJson(json);
}
