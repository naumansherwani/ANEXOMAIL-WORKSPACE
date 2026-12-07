// P2 T2 (his 7 Dec 2026 word: code kero): the round trip number beside the Live verified chip. PURE (no browser, no network).
// Input = the state and rttMs of the live link (desk_stream.ts: a QUIC DATAGRAM ping and pong, RFC 9221, measured every 5 s inside the WebTransport session).
// Rule 52: the number is shown ONLY while the link is live, and "live" is decided by the signed frames the WASM kernel verified (Ed25519 AND ML-DSA-65), so a stale or offline link hides it.
// Never a fake 0: no reading = no number. Two levels like the best products (amber, red); the limits are our decision.
import type { StreamState } from "./desk_stream_pure";
export const SLOW_MS = 400, BAD_MS = 1000;
export type SpeedLevel = "ok" | "slow" | "bad";
export type SpeedView = { show: false } | { show: true; ms: number; level: SpeedLevel; text: string; tip: string; say: string };
export const speedLevel = (ms: number): SpeedLevel => (ms >= BAD_MS ? "bad" : ms >= SLOW_MS ? "slow" : "ok");
const SAY: Record<SpeedLevel, string> = { ok: "Connection speed normal", slow: "Connection slower than usual", bad: "Connection very slow" };
export function speedView(state: StreamState, rttMs: number | undefined): SpeedView {
  if (state !== "live" || rttMs === undefined || !Number.isFinite(rttMs) || rttMs < 0) return { show: false };
  const ms = Math.round(rttMs), level = speedLevel(ms);
  const tip = level === "ok" ? `Round trip to the Command Center OS: ${ms} ms. Measured every 5 seconds.` : level === "slow" ? `The connection is slower than usual: ${ms} ms.` : `The connection is very slow: ${ms} ms. Try again in a moment.`;
  return { show: true, ms, level, text: `${ms} ms`, tip, say: SAY[level] };
}
/** The chip tooltip always carries the number, even when the number is hidden by the switch. */
export const chipTip = (base: string, v: SpeedView): string => (v.show ? `${base} ${v.tip}` : base);
// Own switch (own-settings law: apart from Animations and every other setting), per device, default OFF (his 7 Dec word: the number is not shown unless he turns it on).
const KEY = "hub.speed.number.on";
const get = (): string | null => { try { return window.localStorage.getItem(KEY); } catch { return null; } };
export const readShowSpeed = (): boolean => get() === "1";
export const applySpeed = (): void => { try { document.documentElement.setAttribute("data-hub-speed", readShowSpeed() ? "on" : "off"); } catch { /* no document */ } };
export const setShowSpeed = (on: boolean): void => { try { if (on) window.localStorage.setItem(KEY, "1"); else window.localStorage.removeItem(KEY); } catch { /* private window: applies now, does not persist */ } applySpeed(); try { window.dispatchEvent(new Event("hub-account-change")); } catch { /* ignore */ } };
applySpeed();
export const SPEED_CSS = `
.dsk-chip .dsk-spd{font-style:normal;font-weight:500;color:var(--mute);font-variant-numeric:tabular-nums;padding-left:8px;border-left:1px solid var(--line)}
.dsk-chip .dsk-spd[data-q="slow"]{color:#f0b35a}.dsk-chip .dsk-spd[data-q="bad"]{color:#ff8a8a}
html[data-hub-speed="off"] .dsk-chip .dsk-spd{display:none}
.dsk-sr{position:absolute;width:1px;height:1px;overflow:hidden;clip:rect(0 0 0 0);white-space:nowrap}
`;
