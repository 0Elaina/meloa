export type ShortcutAction = 'save';

export interface EditorLoadPayload {
  docId: string;
  markdown: string;
  assetServerBaseUrl: string;
}

export interface EditorThemePayload {
  isDark: boolean;
  cssVariables: Record<string, string>;
  fontSize: number;
  editorMaxWidth: number;
}

export interface EditorMarkdownSnapshot {
  docId: string;
  revision: number;
  markdown: string;
}

export type EditorBridgeEvent =
  | { type: 'ready' }
  | { type: 'docChanged'; docId: string; revision: number }
  | { type: 'shortcut'; action: ShortcutAction }
  | { type: 'openExternalLink'; url: string }
  | { type: 'error'; message: string };

export interface MeloaEditorGlobalApi {
  loadDocument: (payload: EditorLoadPayload) => Promise<boolean>;
  getMarkdown: () => EditorMarkdownSnapshot;
  applyTheme: (payload: EditorThemePayload) => void;
  setReadonly: (readonly: boolean) => void;
  focus: () => void;
}

declare global {
  interface Window {
    __meloaEditor?: MeloaEditorGlobalApi;
    flutter_inappwebview?: {
      callHandler: (handlerName: string, ...args: unknown[]) => Promise<unknown>;
    };
  }
}
