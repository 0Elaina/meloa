import { postBridgeEvent } from './bridge';

const LOCAL_ASSET_ROUTE = 'local-asset';
const UPLOAD_ROUTE = 'upload';
const PASS_THROUGH_URL_RE = /^(https?:|data:|blob:|#)/i;
const EXT_RE = /^[a-z0-9]+$/;
const DEFAULT_EXT = 'png';

const MIME_TO_EXT: Record<string, string> = {
  'image/png': 'png',
  'image/jpeg': 'jpg',
  'image/gif': 'gif',
  'image/webp': 'webp',
  'image/svg+xml': 'svg',
  'image/bmp': 'bmp',
  'image/avif': 'avif',
  'image/x-icon': 'ico',
};

export interface ImageAssetContext {
  docId: string;
  assetServerBaseUrl: string;
}

export interface ImageAssetHandlers {
  setContext: (context: ImageAssetContext) => void;
  proxyDomURL: (url: string) => string;
  onUpload: (file: File) => Promise<string>;
}

function resolveImageExtension(file: File): string {
  const dotIndex = file.name.lastIndexOf('.');
  if (dotIndex > 0 && dotIndex < file.name.length - 1) {
    const ext = file.name.slice(dotIndex + 1).toLowerCase();
    if (EXT_RE.test(ext)) {
      return ext;
    }
  }
  return MIME_TO_EXT[file.type.toLowerCase()] ?? DEFAULT_EXT;
}

export function createImageAssetHandlers(): ImageAssetHandlers {
  let context: ImageAssetContext = {
    docId: '',
    assetServerBaseUrl: '',
  };

  return {
    setContext(next: ImageAssetContext): void {
      context = next;
    },

    proxyDomURL(url: string): string {
      const trimmed = url.trim();
      if (
        !trimmed ||
        PASS_THROUGH_URL_RE.test(trimmed) ||
        !context.assetServerBaseUrl ||
        !context.docId
      ) {
        return url;
      }

      const endpoint = new URL(
        `${context.assetServerBaseUrl}/${LOCAL_ASSET_ROUTE}`,
      );
      endpoint.searchParams.set('doc', context.docId);
      endpoint.searchParams.set('src', trimmed);
      return endpoint.toString();
    },

    async onUpload(file: File): Promise<string> {
      if (!context.assetServerBaseUrl || !context.docId) {
        const message = '请先打开文档后再插入本地图片';
        postBridgeEvent({ type: 'error', message });
        throw new Error(message);
      }

      const endpoint = new URL(
        `${context.assetServerBaseUrl}/${LOCAL_ASSET_ROUTE}/${UPLOAD_ROUTE}`,
      );
      endpoint.searchParams.set('doc', context.docId);
      endpoint.searchParams.set('ext', resolveImageExtension(file));

      const response = await fetch(endpoint.toString(), {
        method: 'POST',
        headers: {
          'Content-Type': file.type || 'application/octet-stream',
        },
        body: file,
      });

      if (!response.ok) {
        const message = `图片保存失败 (HTTP ${response.status})`;
        postBridgeEvent({ type: 'error', message });
        throw new Error(message);
      }

      const data = (await response.json()) as { relativePath?: string };
      if (!data.relativePath) {
        const message = '回环服务未返回图片相对路径';
        postBridgeEvent({ type: 'error', message });
        throw new Error(message);
      }

      return data.relativePath;
    },
  };
}
