import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meloa/core/feedback/app_notifier.dart';
import 'package:meloa/core/fs/file_system_adapter.dart';
import 'package:meloa/core/paths/app_paths.dart';
import 'package:meloa/core/storage/settings_store.dart';
import 'package:meloa/features/editor/domain/editor_constants.dart';
import 'package:meloa/features/editor/presentation/editor_controller.dart';
import 'package:meloa/features/editor/presentation/editor_dialogs.dart';
import 'package:path/path.dart' as p;

/// 承接需要界面交互的文档打开, 新建, 关闭与未保存确认流程
final class EditorFileActions {
  const EditorFileActions._();

  static const List<String> _markdownPickerExtensions = ['md', 'markdown'];

  /// 校验能否安全离开当前文档: 自动保存开启时静默刷盘, 关闭时弹三态确认框
  static Future<bool> confirmCanLeaveDocument(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final editorState = ref.read(editorControllerProvider);
    if (!editorState.hasDocument || !editorState.isDirty) {
      return true;
    }

    if (ref.read(settingsControllerProvider).autoSaveEnabled) {
      return ref.read(editorControllerProvider.notifier).saveNow();
    }

    if (!context.mounted) {
      return false;
    }
    final decision = await showUnsavedChangesDialog(
      context,
      fileName: editorState.fileName,
    );
    return switch (decision) {
      UnsavedChangesDecision.save =>
        ref.read(editorControllerProvider.notifier).saveNow(),
      UnsavedChangesDecision.discard => true,
      UnsavedChangesDecision.cancel => false,
    };
  }

  /// 调用系统文件选择器打开本地 Markdown 文档
  static Future<void> pickAndOpenFile(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final picked = await FilePicker.pickFile(
      dialogTitle: '打开 Markdown 文档',
      initialDirectory: _resolveInitialDirectory(ref),
      type: FileType.custom,
      allowedExtensions: _markdownPickerExtensions,
    );
    final selectedPath = picked?.path;
    if (selectedPath == null || selectedPath.isEmpty || !context.mounted) {
      return;
    }
    if (!await confirmCanLeaveDocument(context, ref)) {
      return;
    }
    await ref.read(editorControllerProvider.notifier).openFile(selectedPath);
  }

  /// 先绑定真实磁盘路径再新建并打开 Markdown 文档
  static Future<void> createAndOpenNewFile(
    BuildContext context,
    WidgetRef ref,
  ) async {
    if (!await confirmCanLeaveDocument(context, ref) || !context.mounted) {
      return;
    }

    if (Platform.isWindows) {
      final savedUri = await FilePicker.saveFile(
        fileName: '新建文档${EditorBridgeConstants.defaultMarkdownExt}',
        bytes: Uint8List(0),
        mimeType: 'text/markdown',
        dialogTitle: '新建 Markdown 文档',
        initialDirectory: _resolveInitialDirectory(ref),
        windowsOptions: const WindowsOptions(
          saveExtensions: _markdownPickerExtensions,
        ),
      );
      if (savedUri == null || savedUri.scheme.toLowerCase() != 'file') {
        return;
      }
      final targetPath = savedUri.toFilePath(windows: true);
      await ref.read(editorControllerProvider.notifier).openFile(targetPath);
      return;
    }

    final rawName = await showNewFileNameDialog(context);
    if (rawName == null) {
      return;
    }
    final fileName = FsFilterRules.isMarkdownFile(rawName)
        ? rawName
        : '$rawName${EditorBridgeConstants.defaultMarkdownExt}';
    try {
      final entry = await ref
          .read(fileSystemAdapterProvider)
          .createFile(
            ref.read(appPathsProvider).defaultWorkspaceDir.path,
            fileName,
          );
      await ref.read(editorControllerProvider.notifier).openFile(entry.path);
    } catch (error) {
      AppNotifier.showException(error);
    }
  }

  /// 确认未保存状态后关闭当前文档并退回空态
  static Future<void> closeCurrentDocument(
    BuildContext context,
    WidgetRef ref,
  ) async {
    if (!await confirmCanLeaveDocument(context, ref)) {
      return;
    }
    await ref.read(editorControllerProvider.notifier).closeDocument();
  }

  static String _resolveInitialDirectory(WidgetRef ref) {
    final currentPath = ref.read(editorControllerProvider).filePath;
    if (currentPath != null) {
      return p.dirname(currentPath);
    }
    return ref.read(appPathsProvider).defaultWorkspaceDir.path;
  }
}
