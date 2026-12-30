/**
 * CARD TILT (his 30 Dec 2026 12:54 word: "I LIKE IT", the cards of every public page move under the cursor, but seven degrees was too much).
 * One rule for every card: the edge of a card comes forward by the same small distance, whatever its size. The old rule used the same angle for
 * every card, so a price card of 2,000 pixels swung like a hanger while a small one hardly moved.
 */
export const TILT_MAX_DEG = 2.4;
export const TILT_DEPTH_PX = 9;

/** The largest angle for one side of a card: 2.4 degrees for a small card, less for a wide or tall one. */
export function tiltLimit(sizePx: number, strength = 1): number {
  if (!(sizePx > 0)) return 0;
  const deg = (Math.asin(Math.min(1, TILT_DEPTH_PX / (sizePx / 2))) * 180) / Math.PI;
  return Math.min(TILT_MAX_DEG, deg) * strength;
}

/** Where the card should lean for a cursor at x, y inside a card of w by h. */
export function tiltFor(x: number, y: number, w: number, h: number, strength = 1): { rx: number; ry: number } {
  const c = (v: number) => Math.max(-1, Math.min(1, v));
  if (!(w > 0) || !(h > 0)) return { rx: 0, ry: 0 };
  return { rx: -c((y / h) * 2 - 1) * tiltLimit(h, strength), ry: c((x / w) * 2 - 1) * tiltLimit(w, strength) };
}

/** Public pages only. The workspace, sign-in, booking and client pages never move: people type and drag there. */
const PUBLIC = new Set(["/", "/about", "/ai", "/ai/automation", "/ai/studio", "/ai/knowledge", "/ai/credits", "/anexochat", "/anexovideocall", "/docs", "/enterprise", "/get-started", "/migration", "/move-in", "/ownership", "/partners", "/plans", "/privacy", "/billing-policy", "/security", "/status"]);
export const tiltsOn = (path: string) => PUBLIC.has(path.replace(/\/+$/, "") || "/");

/** A card, or a joined group of small tiles, which leans as one piece. */
export const TILT_CARD = "main article, main .ax-plane:not(.rounded-none), main .rounded-2xl.border:is(.p-5, .p-6), main .grid.gap-px.border";
/** A card with a form or a live scene inside stays still. */
export const TILT_STILL = "input, textarea, select, canvas, iframe";
