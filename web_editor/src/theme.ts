import type { Extension } from '@codemirror/state';
import { EditorView } from '@codemirror/view';
import type { EditorThemePayload } from './types';

/** 浅色模式 CodeMirror 外观扩展, 配合 basicSetup 内置浅色语法高亮确保高对比度 */
export const lightCodeMirrorTheme: Extension = EditorView.theme(
  {
    '&': {
      backgroundColor: 'transparent',
      color: 'var(--meloa-text-primary)',
    },
    '.cm-gutters': {
      backgroundColor: 'transparent',
      color: 'var(--meloa-text-muted)',
      border: 'none',
    },
    '.cm-activeLineGutter': {
      backgroundColor: 'transparent',
    },
    '.cm-content': {
      caretColor: 'var(--meloa-accent)',
    },
    '&.cm-focused .cm-cursor': {
      borderLeftColor: 'var(--meloa-accent)',
    },
  },
  { dark: false },
);

export function applyEditorTheme(payload: EditorThemePayload): void {
  const root = document.documentElement;
  const style = root.style;

  root.dataset.theme = payload.isDark ? 'dark' : 'light';
  style.colorScheme = payload.isDark ? 'dark' : 'light';

  for (const [key, value] of Object.entries(payload.cssVariables)) {
    style.setProperty(key, value);
  }

  style.setProperty('--meloa-font-size', `${payload.fontSize}px`);
  style.setProperty('--meloa-editor-max-width', `${payload.editorMaxWidth}px`);
}
