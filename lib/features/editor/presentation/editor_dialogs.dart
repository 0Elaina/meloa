import 'package:flutter/material.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';

/// 存在未保存修改时的用户确认结果
enum UnsavedChangesDecision { save, discard, cancel }

/// 检测到外部修改冲突时的用户确认结果
enum ExternalConflictDecision { reload, overwrite, cancel }

/// 弹出外部修改冲突三态确认框 (重新加载或放弃本地更改 / 覆盖保存 / 取消)
Future<ExternalConflictDecision> showExternalConflictDialog(
  BuildContext context, {
  required String fileName,
  bool isLeaving = false,
}) async {
  final tokens = context.meloaTokens;
  final result = await showDialog<ExternalConflictDecision>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('磁盘文件已被外部修改'),
        content: Text(
          isLeaving
              ? '文档 "$fileName" 在磁盘上已有外部更新, 离开前请选择保留磁盘版本还是覆盖保存'
              : '文档 "$fileName" 已被其他程序修改, 继续覆盖将丢失外部更改',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(
              dialogContext,
            ).pop(ExternalConflictDecision.cancel),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(
              dialogContext,
            ).pop(ExternalConflictDecision.reload),
            child: Text(isLeaving ? '放弃本地更改' : '重新加载磁盘版本'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: tokens.warning),
            onPressed: () => Navigator.of(
              dialogContext,
            ).pop(ExternalConflictDecision.overwrite),
            child: const Text('覆盖保存'),
          ),
        ],
      );
    },
  );
  return result ?? ExternalConflictDecision.cancel;
}

/// 弹出未保存更改三态确认框 (保存 / 不保存 / 取消)
Future<UnsavedChangesDecision> showUnsavedChangesDialog(
  BuildContext context, {
  required String fileName,
}) async {
  final tokens = context.meloaTokens;
  final result = await showDialog<UnsavedChangesDecision>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('存在未保存的修改'),
        content: Text('文档 "$fileName" 尚未保存, 是否保存当前更改?'),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(UnsavedChangesDecision.cancel),
            child: const Text('取消'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: tokens.danger),
            onPressed: () =>
                Navigator.of(dialogContext).pop(UnsavedChangesDecision.discard),
            child: const Text('不保存'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(UnsavedChangesDecision.save),
            child: const Text('保存'),
          ),
        ],
      );
    },
  );
  return result ?? UnsavedChangesDecision.cancel;
}

/// 移动端在私有工作区新建文档时使用的文件名输入弹窗
Future<String?> showNewFileNameDialog(BuildContext context) {
  return showDialog<String>(
    context: context,
    builder: (_) => const _NewFileNameDialog(),
  );
}

class _NewFileNameDialog extends StatefulWidget {
  const _NewFileNameDialog();

  @override
  State<_NewFileNameDialog> createState() => _NewFileNameDialogState();
}

class _NewFileNameDialogState extends State<_NewFileNameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: '新建文档');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _controller.text.trim();
    if (trimmed.isEmpty) {
      return;
    }
    Navigator.of(context).pop(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('新建 Markdown 文档'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: const InputDecoration(
          hintText: '输入文档名称',
          suffixText: '.md',
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(onPressed: _submit, child: const Text('创建')),
      ],
    );
  }
}
