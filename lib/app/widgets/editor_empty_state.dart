import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:meloa/app/theme/meloa_motion.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';

/// 无打开文档时的空态欢迎卡片, 提供打开与新建本地文档入口
class EditorEmptyState extends StatelessWidget {
  const EditorEmptyState({
    super.key,
    required this.onOpenFile,
    required this.onCreateFile,
  });

  final VoidCallback? onOpenFile;
  final VoidCallback? onCreateFile;

  @override
  Widget build(BuildContext context) {
    final tokens = context.meloaTokens;
    final textTheme = Theme.of(context).textTheme;

    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(-0.35, -0.5),
                radius: 1.2,
                colors: [
                  tokens.accent.withValues(alpha: 0.08),
                  tokens.secondaryAccent.withValues(alpha: 0.03),
                  tokens.canvasBackground,
                ],
              ),
            ),
          ),
        ),
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child:
                  Container(
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: tokens.surfaceElevated,
                          borderRadius: MeloaRadius.dialog,
                          border: Border.all(color: tokens.borderSubtle),
                          boxShadow: tokens.shadowPopover,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: tokens.accentSoft,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    LucideIcons.feather,
                                    size: 20,
                                    color: tokens.accent,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Meloa', style: textTheme.titleMedium),
                                    const SizedBox(height: 2),
                                    Text(
                                      '纯客户端离线 Markdown 写作空间',
                                      style: textTheme.labelMedium,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            Row(
                              children: [
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: onOpenFile,
                                    icon: const Icon(
                                      LucideIcons.folderOpen,
                                      size: 16,
                                    ),
                                    label: const Text('打开文档'),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: onCreateFile,
                                    icon: const Icon(
                                      LucideIcons.filePlus,
                                      size: 16,
                                    ),
                                    label: const Text('新建文档'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      )
                      .animate()
                      .fadeIn(
                        duration: MeloaMotion.slow,
                        curve: MeloaMotion.emphasized,
                      )
                      .slideY(
                        begin: 0.04,
                        end: 0,
                        duration: MeloaMotion.slow,
                        curve: MeloaMotion.emphasized,
                      ),
            ),
          ),
        ),
      ],
    );
  }
}
