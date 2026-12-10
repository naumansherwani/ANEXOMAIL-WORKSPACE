/**
 * Clicking the ANEXOMAIL Workspace mark in the top bar refreshes the workspace (his 10 Dec 2026 word,
 * every awam package). A plain left click reloads /app; a click with a modifier key or a non-primary
 * button keeps the browser's own behaviour (open in a new tab or window), so nothing is taken away.
 */
export type BrandClick = {
  button: number;
  metaKey: boolean;
  ctrlKey: boolean;
  shiftKey: boolean;
  altKey: boolean;
  defaultPrevented: boolean;
};

export function isPlainBrandClick(e: BrandClick): boolean {
  return !e.defaultPrevented && e.button === 0 && !e.metaKey && !e.ctrlKey && !e.shiftKey && !e.altKey;
}
