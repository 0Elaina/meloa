import type {
  EditorBridgeEvent,
  MeloaEditorGlobalApi,
  ShortcutAction,
} from './types';

const HANDLER_NAME = 'meloaEditor';
const EXTERNAL_LINK_RE = /^(https?:|mailto:)/i;

function resolveShortcutAction(event: KeyboardEvent): ShortcutAction | null {
  if (!(event.ctrlKey || event.metaKey) || event.altKey) {
    return null;
  }
  if (event.code === 'Backslash') {
    return event.shiftKey ? 'toggleRightSidebar' : 'toggleLeftSidebar';
  }
  const key = event.key.toLowerCase();
  if (key === '+' || (key === '=' && !event.shiftKey)) {
    return 'zoomIn';
  }
  if (event.shiftKey) {
    return null;
  }
  switch (key) {
    case 's':
      return 'save';
    case 'n':
      return 'newFile';
    case 'o':
      return 'openFile';
    case 'w':
      return 'closeDocument';
    case ',':
      return 'openSettings';
    case '-':
      return 'zoomOut';
    case '0':
      return 'zoomReset';
    default:
      return null;
  }
}

export function postBridgeEvent(event: EditorBridgeEvent): void {
  void window.flutter_inappwebview?.callHandler(HANDLER_NAME, event);
}

export function registerEditorBridge(api: MeloaEditorGlobalApi): void {
  window.__meloaEditor = api;
}

export function bindEditorDomGuards(): void {
  window.addEventListener('keydown', (event) => {
    if (event.defaultPrevented) {
      return;
    }
    const action = resolveShortcutAction(event);
    if (!action) {
      return;
    }
    event.preventDefault();
    postBridgeEvent({ type: 'shortcut', action });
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
