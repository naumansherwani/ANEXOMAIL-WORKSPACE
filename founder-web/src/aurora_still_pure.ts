// BL-29CC1-SMOOTH (SIDE: FOUNDER, his word 4 Dec 2026: jhatka solve kero, existing look untouched).
// The two large background lights were blurred LIVE by the browser (filter: blur(90px) on a 62vmax disc). This module works out, once, the picture that blur produces and hands it to the page as a plain
// radial gradient, so the browser only has to move a ready picture. Same colours, same size, same place, same drift; only the live blur is gone.
// Maths: the light is a disc whose strength falls in a straight line from 1 at the centre to 0 at 66% of the farthest-corner radius (CSS radial-gradient default). A Gaussian blur of sigma px
// of that disc is again round, so one profile along the radius describes it fully. The profile is integrated numerically (2D Gaussian, +-3.5 sigma).
export const AURORA_SIGMA = 90;            // px, the blur(90px) of cinema.css
export const AURORA_VMAX = 62;             // the 62vmax box of cinema.css
export const AURORA_EDGE = 0.66;           // "transparent 66%" of cinema.css
export const AURORA_COLOURS = ["#2c4f93", "#4a3a9a"] as const; // light 1, light 2 of cinema.css
export const AURORA_STOPS = 40;
/** Strength of the unblurred light at distance r from its centre (box side S). */
export const rawAlpha = (r: number, S: number): number => { const R0 = AURORA_EDGE * S * Math.SQRT1_2; return r >= R0 ? 0 : 1 - r / R0; };
/** Strength of the blurred light at distance r from its centre. */
export function blurredAlpha(r: number, S: number, sigma: number): number {
  const N = 56, span = 3.5 * sigma, du = (2 * span) / N; let sum = 0, wsum = 0;
  for (let i = 0; i < N; i++) { const u = -span + (i + 0.5) * du, gu = Math.exp(-(u * u) / (2 * sigma * sigma));
    for (let j = 0; j < N; j++) { const v = -span + (j + 0.5) * du, w = gu * Math.exp(-(v * v) / (2 * sigma * sigma)); sum += w * rawAlpha(Math.hypot(r + u, v), S); wsum += w; } }
  return sum / wsum;
}
/** How far the blurred light reaches outside its box (px). */
export const auroraMargin = (sigma = AURORA_SIGMA): number => Math.ceil(3 * sigma);
const rgb = (hex: string): string => { const n = parseInt(hex.slice(1), 16); return `${(n >> 16) & 255},${(n >> 8) & 255},${n & 255}`; };
/** The ready picture of one light as a CSS radial gradient, for a box of side S px. */
export function auroraGradient(hex: string, S: number, sigma = AURORA_SIGMA): string {
  const R = S / 2 + auroraMargin(sigma), c = rgb(hex), parts: string[] = [];
  for (let k = 0; k <= AURORA_STOPS; k++) { const f = k / AURORA_STOPS, a = k === AURORA_STOPS ? 0 : blurredAlpha(f * R, S, sigma); parts.push(`rgba(${c},${a.toFixed(4)}) ${(f * 100).toFixed(2)}%`); }
  return `radial-gradient(circle ${R.toFixed(1)}px at 50% 50%,${parts.join(",")})`;
}
/** Box side in px for a window (62vmax). */
export const auroraSide = (w: number, h: number): number => (AURORA_VMAX / 100) * Math.max(w, h);
/** Hands the two pictures for a light of side S px to the page. Any failure leaves the old live blur in place (nothing breaks). */
export function applyAuroraStill(S: number): void {
  try {
    if (!(S > 0)) return; const r = document.documentElement;
    r.style.setProperty("--au-m", `${auroraMargin()}px`); r.style.setProperty("--au-g1", auroraGradient(AURORA_COLOURS[0], S)); r.style.setProperty("--au-g2", auroraGradient(AURORA_COLOURS[1], S));
    r.setAttribute("data-aurora", "still");
  } catch { /* no document or no style: the page keeps the live blur */ }
}
/** Ref of the lights' holder: measures the light itself (never the screen: one code for every device) and works the picture out again when its size changes. */
export function bindAurora(el: HTMLElement | null): (() => void) | undefined {
  try {
    const light = el?.querySelector("i"); if (!light || typeof ResizeObserver === "undefined") return undefined;
    let t: ReturnType<typeof setTimeout> | undefined, last = 0;
    const ro = new ResizeObserver((es) => { const S = es[0]?.contentRect.width ?? 0; if (Math.abs(S - last) < 1) return; const first = last === 0; last = S; if (t) clearTimeout(t); if (first) applyAuroraStill(S); else t = setTimeout(() => applyAuroraStill(S), 200); });
    ro.observe(light); return () => { ro.disconnect(); if (t) clearTimeout(t); };
  } catch { return undefined; }
}
