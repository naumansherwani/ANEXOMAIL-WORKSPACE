/**
 * CARD TILT (his 30 Dec 2026 12:54 word: "I LIKE IT", the cards of every public page move under the cursor, but seven degrees was too much).
 * His 21:06 word of the same day: every card leans the same, 2.4 degrees at its edge, the tall Business card too. ("BUSINESS KE CARD KO BHI 2.4 DEGREE BANO. SAB EK JAISA RAKHO")
 * A tall card is looked at from further away (tiltView), so its far edge does not blow up the way it did when it swung like a hanger.
 */
export const TILT_MAX_DEG = 2.4;

/** The largest angle of a card: the same for every size. */
export function tiltLimit(sizePx: number, strength = 1): number {
  return sizePx > 0 ? TILT_MAX_DEG * strength : 0;
}

/** The viewing distance in pixels: at least 1100, for a large card more than its own size, so no edge grows by more than a few percent. */
export const tiltView = (w: number, h: number) => Math.max(1100, Math.round(Math.max(w, h) * 1.6));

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
/** A card with a form or a live scene inside stays still. The picture on a price card does not move by itself, so that card leans. */
export const TILT_STILL = "input, textarea, select, canvas:not([data-still-scene]), iframe";
