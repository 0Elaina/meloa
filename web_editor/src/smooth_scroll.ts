import Lenis from 'lenis';
import 'lenis/dist/lenis.css';

const NESTED_POPOVER_SELECTOR =
  '.milkdown-slash-menu, .language-picker, .milkdown-toolbar';

let activeLenis: Lenis | null = null;

/** 初始化基于 Lenis 的桌面端平滑惯性滚轮滚动, 自动豁免内嵌弹窗与代码块滚动区 */
export function initSmoothScroll(): void {
  if (activeLenis) {
    return;
  }
  activeLenis = new Lenis({
    autoRaf: true,
    smoothWheel: true,
    lerp: 0.14,
    wheelMultiplier: 1.8,
    allowNestedScroll: true,
    prevent: (node) => Boolean(node.closest(NESTED_POPOVER_SELECTOR)),
  });
}

/** 切换文档时同步重置 Lenis 与原生窗口滚动位置到顶部 */
export function resetEditorScroll(): void {
  if (activeLenis) {
    activeLenis.scrollTo(0, { immediate: true });
    return;
  }
  window.scrollTo({ top: 0 });
}
