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
import 'package:meloa/features/workspace/data/recent_files_repository.dart';
import 'package:path/path.dart' as p;

/// 承接需要界面交互的文档打开, 新建, 保存冲突与关闭确认流程
final class EditorFileActions {
  const EditorFileActions._();

  static const List<String> _markdownPickerExtensions = ['md', 'markdown'];

  /// 手动保存当前文档, 若存在外部修改冲突则弹窗确认覆盖或重新加载
  static Future<void> saveCurrentDocument(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final editorState = ref.read(editorControllerProvider);
    final controller = ref.read(editorControllerProvider.notifier);
    if (!editorState.hasDocument) {
      return;
    }

    if (editorState.hasExternalConflict) {
      final decision = await showExternalConflictDialog(
        context,
        fileName: editorState.fileName,
      );
      switch (decision) {
        case ExternalConflictDecision.reload:
          await controller.reloadFromDisk();
        case ExternalConflictDecision.overwrite:
          await controller.saveNow(showFeedback: true, forceOverwrite: true);
        case ExternalConflictDecision.cancel:
          return;
      }
      return;
    }

    await controller.saveNow(showFeedback: true);
  }

  /// 普通菜单触发的重新加载: 保存中禁止触发, 确认弹窗期间暂停自动保存防止后台写盘
  static Future<void> reloadCurrentDocument(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final editorState = ref.read(editorControllerProvider);
    if (!editorState.hasDocument ||
        editorState.isLoading ||
        editorState.isSaving) {
      return;
    }

    final controller = ref.read(editorControllerProvider.notifier);
    controller.pauseAutoSave();
    try {
      if (await controller.hasUnsavedChanges()) {
        if (!context.mounted) {
          return;
        }
        final confirmed = await showReloadConfirmDialog(
          context,
          fileName: editorState.fileName,
        );
        if (!confirmed) {
          return;
        }
      }
      await controller.reloadFromDisk();
    } finally {
      controller.resumeAutoSave();
    }
  }

  /// 校验能否安全离开当前文档: 结合前端实时版本判断脏态并处理外部冲突
  static Future<bool> confirmCanLeaveDocument(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final controller = ref.read(editorControllerProvider.notifier);
    final editorState = ref.read(editorControllerProvider);
    if (!editorState.hasDocument) {
      return true;
    }

    if (editorState.hasExternalConflict) {
      if (!context.mounted) {
        return false;
      }
      final decision = await showExternalConflictDialog(
        context,
        fileName: editorState.fileName,
        isLeaving: true,
      );
      return switch (decision) {
        ExternalConflictDecision.reload => true,
        ExternalConflictDecision.overwrite => controller.saveNow(
          forceOverwrite: true,
        ),
        ExternalConflictDecision.cancel => false,
      };
    }

    if (!await controller.hasUnsavedChanges()) {
      return true;
    }

    if (ref.read(settingsControllerProvider).autoSaveEnabled) {
      final saved = await controller.saveNow();
      if (saved) {
        return true;
      }
      // 自动保存期间如触发外部修改冲突, 转交用户弹窗决定
      if (ref.read(editorControllerProvider).hasExternalConflict &&
          context.mounted) {
        return confirmCanLeaveDocument(context, ref);
      }
      return false;
    }

    if (!context.mounted) {
      return false;
    }
    final decision = await showUnsavedChangesDialog(
      context,
      fileName: editorState.fileName,
    );
    return switch (decision) {
      UnsavedChangesDecision.save => controller.saveNow(),
      UnsavedChangesDecision.discard => true,
      UnsavedChangesDecision.cancel => false,
    };
  }

  /// 打开本地 Markdown 文档 (Android 优先展示私有工作区列表并提供外部导入入口)
  static Future<void> pickAndOpenFile(
    BuildContext context,
    WidgetRef ref,
  ) async {
    if (Platform.isAndroid) {
      await _openOnAndroid(context, ref);
      return;
    }

    final picked = await FilePicker.pickFile(
      dialogTitle: '打开 Markdown 文档',
      initialDirectory: _resolveInitialDirectory(ref),
      type: FileType.custom,
      allowedExtensions: _markdownPickerExtensions,
      windowsOptions: const WindowsOptions(lockParentWindow: true),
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

  /// 打开最近列表中的文档, 文件已丢失时自动清理失效记录并提示
  static Future<void> openRecentFile(
    BuildContext context,
    WidgetRef ref,
    String filePath,
  ) async {
    final exists = await ref.read(fileSystemAdapterProvider).exists(filePath);
    if (!exists) {
      await ref.read(recentFilesRepositoryProvider).removeByPath(filePath);
      AppNotifier.showWarning('文件不存在, 已从最近列表移除');
      return;
    }
    if (!context.mounted || !await confirmCanLeaveDocument(context, ref)) {
      return;
    }
    await ref.read(editorControllerProvider.notifier).openFile(filePath);
  }

  static Future<void> _openOnAndroid(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final workspaceDir = ref.read(appPathsProvider).defaultWorkspaceDir.path;
    final entries = await ref
        .read(fileSystemAdapterProvider)
        .listDirectory(
          workspaceDir,
          customAssetsDir: ref.read(settingsControllerProvider).imageAssetsDir,
        );
    if (!context.mounted) {
      return;
    }
    final files = entries.where((entry) => entry.isFile).toList();
    final choice = await showAndroidWorkspaceOpenSheet(context, files: files);
    if (choice == null || !context.mounted) {
      return;
    }

    switch (choice) {
      case AndroidOpenWorkspaceFile(:final filePath):
        if (!await confirmCanLeaveDocument(context, ref)) {
          return;
        }
        await ref.read(editorControllerProvider.notifier).openFile(filePath);
      case AndroidImportExternalFile():
        final picked = await FilePicker.pickFile(
          dialogTitle: '导入 Markdown 文档',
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
        final importedPath = await _importToPrivateWorkspace(
          ref,
          sourcePath: selectedPath,
          preferredName: picked?.name,
        );
        if (importedPath != null) {
          await ref
              .read(editorControllerProvider.notifier)
              .openFile(importedPath);
        }
    }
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
          lockParentWindow: true,
          saveExtensions: _markdownPickerExtensions,
        ),
      );
      if (savedUri == null || savedUri.scheme.toLowerCase() != 'file') {
        return;
      }
      final targetPath = savedUri.toFilePath(windows: true);
      await ref
          .read(editorControllerProvider.notifier)
          .openFile(targetPath, forceReload: true);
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
      await ref
          .read(editorControllerProvider.notifier)
          .openFile(entry.path, forceReload: true);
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

  /// Android 端尚未接入完整 SAF 读写前, 将选择器返回的缓存副本显式导入私有工作区避免静默丢稿
  static Future<String?> _importToPrivateWorkspace(
    WidgetRef ref, {
    required String sourcePath,
    String? preferredName,
  }) async {
    final fs = ref.read(fileSystemAdapterProvider);
    final workspaceDir = ref.read(appPathsProvider).defaultWorkspaceDir.path;
    final rawName = (preferredName != null && preferredName.trim().isNotEmpty)
        ? preferredName.trim()
        : p.basename(sourcePath);
    final baseName = p.basenameWithoutExtension(rawName);
    final ext = FsFilterRules.isMarkdownFile(rawName)
        ? p.extension(rawName)
        : EditorBridgeConstants.defaultMarkdownExt;

    try {
      final content = await fs.readText(sourcePath);
      var candidate = '$baseName$ext';
      var index = 1;
      while (await fs.exists(p.join(workspaceDir, candidate))) {
        candidate = '${baseName}_$index$ext';
        index += 1;
      }
      final created = await fs.createFile(
        workspaceDir,
        candidate,
        initialContent: content,
      );
      AppNotifier.showInfo('已导入应用工作区: ${created.name}');
      return created.path;
    } catch (error) {
      AppNotifier.showException(error);
      return null;
    }
  }

  static String _resolveInitialDirectory(WidgetRef ref) {
    final currentPath = ref.read(editorControllerProvider).filePath;
    if (currentPath != null) {
      return p.dirname(currentPath);
    }
    return ref.read(appPathsProvider).defaultWorkspaceDir.path;
  }
}
