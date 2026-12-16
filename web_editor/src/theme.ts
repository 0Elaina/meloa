import type { EditorThemePayload } from './types';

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
