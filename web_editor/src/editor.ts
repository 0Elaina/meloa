import { Crepe } from '@milkdown/crepe';
import { postBridgeEvent } from './bridge';
import { createImageAssetHandlers } from './image_assets';
import { applyEditorTheme } from './theme';
import type {
  EditorLoadPayload,
  EditorMarkdownSnapshot,
  MeloaEditorGlobalApi,
} from './types';

const LOAD_ORIGIN = 'meloa:load';

export async function mountEditor(
  root: HTMLElement,
): Promise<MeloaEditorGlobalApi> {
  let currentDocId = '';
  let revision = 0;
  const imageAssets = createImageAssetHandlers();

  const crepe = new Crepe({
    root,
    defaultValue: '',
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

  crepe.on((listener) => {
    listener.updated((_ctx, _doc, _prevDoc, info) => {
      if (!currentDocId) {
        return;
      }
      if (
        info.origins.length > 0 &&
        info.origins.every((origin) => origin === LOAD_ORIGIN)
      ) {
        return;
      }
      revision += 1;
      postBridgeEvent({ type: 'docChanged', docId: currentDocId, revision });
    });
  });

  await crepe.create();

  return {
    loadDocument(payload: EditorLoadPayload): void {
      currentDocId = payload.docId;
      revision = 0;
      imageAssets.setContext({
        docId: payload.docId,
        assetServerBaseUrl: payload.assetServerBaseUrl,
      });
      crepe.setMarkdown(payload.markdown, {
        addToHistory: false,
        origin: LOAD_ORIGIN,
      });
      window.scrollTo({ top: 0 });
    },
    getMarkdown(): EditorMarkdownSnapshot {
      return {
        docId: currentDocId,
        revision,
        markdown: crepe.getMarkdown(),
      };
    },
    applyTheme: applyEditorTheme,
    focus(): void {
      root.querySelector<HTMLElement>('.ProseMirror')?.focus();
    },
  };
}
