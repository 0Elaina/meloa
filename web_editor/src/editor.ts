import type { Extension } from '@codemirror/state';
import { Crepe } from '@milkdown/crepe';
import { setCodeMirrorTheme } from '@milkdown/crepe/feature/code-mirror';
import { postBridgeEvent } from './bridge';
import { createImageAssetHandlers } from './image_assets';
import { resetEditorScroll } from './smooth_scroll';
import { applyEditorTheme, lightCodeMirrorTheme } from './theme';
import type {
  EditorEditCommand,
  EditorLoadPayload,
  EditorMarkdownSnapshot,
  EditorThemePayload,
  MeloaEditorGlobalApi,
} from './types';

export async function mountEditor(
  root: HTMLElement,
): Promise<MeloaEditorGlobalApi> {
  let activeCrepe: Crepe | null = null;
  let activeHost: HTMLDivElement | null = null;
  let currentDocId = '';
  let revision = 0;
  let loadSeq = 0;
  let isDarkTheme = document.documentElement.dataset.theme === 'dark';
  let darkCodeMirrorTheme: Extension | null = null;

  function syncCodeMirrorTheme(crepe: Crepe | null): void {
    if (!crepe) {
      return;
    }
    crepe.editor.action((ctx) => {
      if (!darkCodeMirrorTheme && ctx.isInjected('CodeMirrorThemeCtx' as never)) {
        darkCodeMirrorTheme = ctx.get('CodeMirrorThemeCtx' as never) as Extension;
      }
      const nextTheme = isDarkTheme
        ? (darkCodeMirrorTheme ?? [])
        : lightCodeMirrorTheme;
      setCodeMirrorTheme(nextTheme)(ctx);
    });
  }

  async function destroyInstance(
    crepe: Crepe | null,
    host: HTMLDivElement | null,
  ): Promise<void> {
    host?.remove();
    if (crepe) {
      await crepe.destroy().catch(() => {});
    }
  }

  return {
    async loadDocument(payload: EditorLoadPayload): Promise<boolean> {
      const seq = ++loadSeq;
      if (!payload.docId) {
        const prevCrepe = activeCrepe;
        const prevHost = activeHost;
        activeCrepe = null;
        activeHost = null;
        currentDocId = '';
        revision = 0;
        await destroyInstance(prevCrepe, prevHost);
        return true;
      }

      activeCrepe?.setReadonly(true);

      const nextHost = document.createElement('div');
      nextHost.className = 'meloa-doc-host';
      nextHost.dataset.hidden = 'true';
      root.appendChild(nextHost);

      const imageAssets = createImageAssetHandlers({
        docId: payload.docId,
        assetServerBaseUrl: payload.assetServerBaseUrl,
      });

      const nextCrepe = new Crepe({
        root: nextHost,
        defaultValue: payload.markdown,
        features: {
          [Crepe.Feature.TopBar]: false,
          [Crepe.Feature.AI]: false,
        },
        featureConfigs: {
          [Crepe.Feature.Placeholder]: {
            text: '开始写作, 输入 / 插入内容...',
            mode: 'doc',
          },
          [Crepe.Feature.ImageBlock]: {
            proxyDomURL: imageAssets.proxyDomURL,
            onUpload: imageAssets.onUpload,
            blockUploadButton: '上传图片',
            blockConfirmButton: '确认',
            blockCaptionPlaceholderText: '输入图片说明',
            blockUploadPlaceholderText: '或粘贴图片链接',
            inlineUploadPlaceholderText: '或粘贴图片链接',
          },
        },
      });

      // 使用同步 stateUpdated 替代 200ms 防抖的 updated, 防止快速保存/关闭丢稿
      nextCrepe.on((listener) => {
        listener.stateUpdated((_ctx, state, prevState) => {
          if (activeCrepe !== nextCrepe || currentDocId !== payload.docId) {
            return;
          }
          if (state.doc.eq(prevState.doc)) {
            return;
          }
          revision += 1;
          postBridgeEvent({
            type: 'docChanged',
            docId: payload.docId,
            revision,
          });
        });
      });

      try {
        await nextCrepe.create();
        syncCodeMirrorTheme(nextCrepe);
      } catch (err) {
        await destroyInstance(nextCrepe, nextHost);
        activeCrepe?.setReadonly(false);
        const message = err instanceof Error ? err.message : String(err);
        postBridgeEvent({ type: 'error', message: `文档渲染失败: ${message}` });
        return false;
      }

      if (seq !== loadSeq) {
        await destroyInstance(nextCrepe, nextHost);
        activeCrepe?.setReadonly(false);
        return false;
      }

      const prevCrepe = activeCrepe;
      const prevHost = activeHost;
      activeCrepe = nextCrepe;
      activeHost = nextHost;
      currentDocId = payload.docId;
      revision = 0;
      delete nextHost.dataset.hidden;
      await destroyInstance(prevCrepe, prevHost);
      resetEditorScroll();
      return true;
    },

    getMarkdown(): EditorMarkdownSnapshot {
      if (!activeCrepe || !currentDocId) {
        return { docId: '', revision: 0, markdown: '' };
      }
      return {
        docId: currentDocId,
        revision,
        markdown: activeCrepe.getMarkdown(),
      };
    },

    applyTheme(payload: EditorThemePayload): void {
      isDarkTheme = payload.isDark;
      applyEditorTheme(payload);
      syncCodeMirrorTheme(activeCrepe);
    },

    setReadonly(readonly: boolean): void {
      activeCrepe?.setReadonly(readonly);
    },

    execCommand(command: EditorEditCommand): void {
      if (!activeCrepe || !activeHost) {
        return;
      }
      activeHost.querySelector<HTMLElement>('.ProseMirror')?.focus();
      if (command === 'undo' || command === 'redo') {
        const key = command === 'undo' ? 'Undo' : 'Redo';
        activeCrepe.editor.action((ctx) => {
          const manager = ctx.get('commands' as never) as
            | { call?: (cmdKey: string) => boolean }
            | undefined;
          manager?.call?.(key);
        });
        return;
      }
      document.execCommand(command);
    },

    focus(): void {
      activeHost?.querySelector<HTMLElement>('.ProseMirror')?.focus();
    },
  };
}
