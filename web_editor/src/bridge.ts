import type { EditorBridgeEvent, MeloaEditorGlobalApi } from './types';

const HANDLER_NAME = 'meloaEditor';
const EXTERNAL_LINK_RE = /^(https?:|mailto:)/i;

export function postBridgeEvent(event: EditorBridgeEvent): void {
  void window.flutter_inappwebview?.callHandler(HANDLER_NAME, event);
}

export function registerEditorBridge(api: MeloaEditorGlobalApi): void {
  window.__meloaEditor = api;
}

export function bindEditorDomGuards(): void {
  window.addEventListener('keydown', (event) => {
    const isSaveShortcut =
      (event.ctrlKey || event.metaKey) &&
      !event.altKey &&
      event.key.toLowerCase() === 's';
    if (!isSaveShortcut) {
      return;
    }
    event.preventDefault();
    postBridgeEvent({ type: 'shortcut', action: 'save' });
  });

  document.addEventListener('click', (event) => {
    if (!(event.target instanceof Element)) {
      return;
    }
    const anchor = event.target.closest('a[href]');
    if (!(anchor instanceof HTMLAnchorElement)) {
      return;
    }
    const href = anchor.getAttribute('href')?.trim() ?? '';
    if (!EXTERNAL_LINK_RE.test(href)) {
      return;
    }
    event.preventDefault();
    postBridgeEvent({ type: 'openExternalLink', url: href });
  });
}
