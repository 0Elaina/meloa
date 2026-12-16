import '@milkdown/crepe/theme/common/style.css';
import '@milkdown/crepe/theme/frame.css';
import './style.css';
import './typography.css';

import {
  bindEditorDomGuards,
  postBridgeEvent,
  registerEditorBridge,
} from './bridge';
import { mountEditor } from './editor';
import { initSmoothScroll } from './smooth_scroll';

async function bootstrap(): Promise<void> {
  const root = document.querySelector<HTMLElement>('#app');
  if (!root) {
    postBridgeEvent({ type: 'error', message: '未找到编辑器挂载节点 #app' });
    return;
  }

  bindEditorDomGuards();
  initSmoothScroll();

  try {
    const api = await mountEditor(root);
    registerEditorBridge(api);
    postBridgeEvent({ type: 'ready' });
  } catch (err) {
    const message = err instanceof Error ? err.message : String(err);
    postBridgeEvent({ type: 'error', message });
  }
}

void bootstrap();
