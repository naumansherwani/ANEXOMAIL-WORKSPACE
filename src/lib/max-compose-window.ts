// Business Max compose window (his 23 Dec 2026 01:57 word): founder-inspired window that can be minimised, maximised,
// dragged by its title bar and made smaller or bigger by dragging its edge. Pure geometry, no DOM: tested in bun.

export type Box = { x: number; y: number; w: number; h: number };
export type View = { w: number; h: number };
export const MIN_W = 420;
export const MIN_H = 360;
export const EDGE = 12; // a window never leaves the screen: at least this much stays inside on every side
export const SIZE_KEY = "ax.max.compose.size";

/** The first box: centred, founder size (about 760 by 640), never bigger than the screen. */
export function initialBox(v: View, saved?: { w: number; h: number } | null): Box {
  const w = clampNum(saved?.w ?? 760, MIN_W, Math.max(MIN_W, v.w - EDGE * 2));
  const h = clampNum(saved?.h ?? Math.min(680, v.h - 80), MIN_H, Math.max(MIN_H, v.h - EDGE * 2));
  return { x: Math.round((v.w - w) / 2), y: Math.round(Math.max(EDGE, (v.h - h) / 2)), w, h };
}

export function clampNum(n: number, lo: number, hi: number): number {
  return Math.min(hi, Math.max(lo, n));
}

/** The browser got smaller: the window shrinks and moves so its bottom (the Send button) stays on the screen. */
export function fitBox(b: Box, v: View): Box {
  const w = Math.min(b.w, Math.max(MIN_W, v.w - EDGE * 2));
  const h = Math.min(b.h, Math.max(MIN_H, v.h - EDGE * 2));
  const x = clampNum(b.x, EDGE, Math.max(EDGE, v.w - w - EDGE));
  const y = clampNum(b.y, EDGE, Math.max(EDGE, v.h - h - EDGE));
  return { x, y, w, h };
}

/** Move by a pointer delta; the title bar always stays reachable. */
export function moveBox(b: Box, dx: number, dy: number, v: View): Box {
  const x = clampNum(b.x + dx, EDGE - b.w + 120, v.w - 120);
  const y = clampNum(b.y + dy, EDGE, v.h - 56);
  return { ...b, x, y };
}

export type Edge = "e" | "s" | "se" | "w" | "sw";
/** Resize from one edge or corner, within the minimum size and the screen. */
export function resizeBox(b: Box, edge: Edge, dx: number, dy: number, v: View): Box {
  let { x, y, w, h } = b;
  if (edge.includes("e")) w = clampNum(w + dx, MIN_W, v.w - x - EDGE);
  if (edge.includes("s")) h = clampNum(h + dy, MIN_H, v.h - y - EDGE);
  if (edge.includes("w")) {
    const nw = clampNum(w - dx, MIN_W, x + w - EDGE);
    x = x + (w - nw);
    w = nw;
  }
  return { x, y, w, h };
}

/** A saved size read from the device; anything odd is ignored. */
export function readSize(raw: string | null): { w: number; h: number } | null {
  if (!raw) return null;
  try {
    const v = JSON.parse(raw) as { w?: unknown; h?: unknown };
    if (typeof v.w === "number" && typeof v.h === "number" && v.w >= MIN_W && v.h >= MIN_H && v.w < 10000 && v.h < 10000) return { w: v.w, h: v.h };
  } catch {
    /* ignore */
  }
  return null;
}
