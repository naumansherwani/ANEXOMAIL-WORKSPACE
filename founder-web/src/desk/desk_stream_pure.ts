// ADMIN DESK Phase C2 (22 Nov 2026): pure parts of the live Bridge stream (no browser, no network): line splitting, reconnect backoff, the one state the page shows.
// Rule 52 itself (signature, track, clock, seq) lives in the Rust WASM kernel (verify_frame); this file only decides WHAT TO SHOW and WHEN TO RECONNECT.
import { CONNECTING_CHIP } from "./desk_plain_pure";
export type StreamState = "connecting" | "live" | "stale" | "offline";
export const TRACKS = ["summary", "services", "alerts", "plans"] as const;
export type Track = (typeof TRACKS)[number];
export const STALE_MS = 12_000; // the kernel's frame_is_stale rule (server heartbeat every 8 s)
export const MAX_LINE = 256 * 1024;

/** Split a growing text buffer into complete lines (LF) and the unfinished rest. A rest longer than MAX_LINE is a protocol error (null). */
export function splitLines(buf: string): { lines: string[]; rest: string } | null {
  const parts = buf.split("\n"); const rest = parts.pop() ?? "";
  if (rest.length > MAX_LINE || parts.some((l) => l.length > MAX_LINE)) return null;
  return { lines: parts.filter((l) => l.length > 0), rest };
}
/** Reconnect delay in ms: 1 s, 2 s, 4 s ... capped at 30 s, plus up to 20 % jitter (jitter in [0,1) comes from the caller so this stays pure). */
export function backoffMs(attempt: number, jitter: number): number { const base = Math.min(30_000, 1000 * 2 ** Math.max(0, Math.min(attempt, 10))); return Math.round(base * (1 + 0.2 * Math.min(0.999, Math.max(0, jitter)))); }
/** The single state the page shows: every track must have a verified frame younger than STALE_MS. */
export function overall(connected: boolean, everConnected: boolean, last: Partial<Record<Track, number>>, nowMs: number, isStale: (ts: number) => boolean = (a) => nowMs - a > STALE_MS): StreamState {
  if (!connected) return everConnected ? "offline" : "connecting";
  const ages = TRACKS.map((t) => last[t]);
  if (ages.some((a) => a === undefined)) return "connecting";
  return ages.some((a) => isStale(a as number)) ? "stale" : "live";
}
/** Plain words for the chip (no technology words on screen). */
export function chipText(s: StreamState): string { return s === "live" ? "Live · verified" : s === "connecting" ? CONNECTING_CHIP : s === "stale" ? "Stale · reconnecting" : "Offline · retrying"; }
/** Refusals that must NOT be retried (retrying cannot fix them): a signed-out session. */
export function fatal(errLine: string): boolean { return /^ERR 401/.test(errLine); }

// ---- BL-R3A0-DGRAM (his 5 Dec word): the live PULSE over QUIC DATAGRAM (RFC 9221) inside the WebTransport session ------------------------------
// A datagram may be lost and is never sent again, so it never carries data for the screen. It only says: "frame <seq> of <track> was just written, its SHA-256
// starts with these 16 bytes". The frame itself is verified by the kernel (Ed25519 AND ML-DSA-65). The book below compares the two paths:
// same digest = fine; another digest = the stream is closed (nothing shown); a pulse whose frame does not arrive in PULSE_WAIT_MS = stale early.
export const PULSE_LEN = 29;
export const PULSE_WAIT_MS = 3000;
export const PING_EVERY_MS = 5000;
export type PulseHint = { track: Track; seq: number; digest: string };
const hexOf = (b: Uint8Array) => Array.from(b, (x) => x.toString(16).padStart(2, "0")).join("");
/** `AXP1` | track index | seq (8, big endian) | 16 digest bytes. Any other shape is not a pulse (null). */
export function parsePulse(d: Uint8Array): PulseHint | null {
  if (d.length !== PULSE_LEN || d[0] !== 0x41 || d[1] !== 0x58 || d[2] !== 0x50 || d[3] !== 0x31) return null;
  const track = TRACKS[d[4]]; if (!track) return null;
  let seq = 0; for (let i = 5; i < 13; i++) seq = seq * 256 + d[i];
  if (!Number.isSafeInteger(seq) || seq < 1) return null;
  return { track, seq, digest: hexOf(d.subarray(13)) };
}
/** A ping: `AXQ1` + 8 nonce bytes. */
export function pingBytes(nonce: Uint8Array): Uint8Array { const o = new Uint8Array(12); o.set([0x41, 0x58, 0x51, 0x31]); o.set(nonce.subarray(0, 8), 4); return o; }
/** A pong: `AXR1` + the same nonce + server ms. Returns the nonce in hex, or null when it is not a pong. */
export function parsePong(d: Uint8Array): string | null { return d.length === 20 && d[0] === 0x41 && d[1] === 0x58 && d[2] === 0x52 && d[3] === 0x31 ? hexOf(d.subarray(4, 12)) : null; }
/** The two-path book. `frame` = a kernel-verified frame (digest = first 32 hex of its SHA-256); `pulse` = a datagram hint. */
export class PulseBook {
  private frames = new Map<string, string>();
  private pulses = new Map<string, { digest: string; at: number }>();
  private k(t: Track, seq: number) { return `${t}:${seq}`; }
  private trim(m: Map<string, unknown>) { while (m.size > 64) m.delete(m.keys().next().value as string); }
  frame(t: Track, seq: number, digest: string): "ok" | "mismatch" {
    const k = this.k(t, seq), p = this.pulses.get(k);
    this.frames.set(k, digest); this.trim(this.frames);
    if (!p) return "ok";
    this.pulses.delete(k); return p.digest === digest ? "ok" : "mismatch";
  }
  pulse(h: PulseHint, nowMs: number): "ok" | "mismatch" | "wait" {
    const k = this.k(h.track, h.seq), f = this.frames.get(k);
    if (f !== undefined) return f === h.digest ? "ok" : "mismatch";
    this.pulses.set(k, { digest: h.digest, at: nowMs }); this.trim(this.pulses); return "wait";
  }
  /** True when a pulse has waited longer than PULSE_WAIT_MS for its signed frame: the reliable stream is stuck. */
  overdue(nowMs: number): boolean { for (const p of this.pulses.values()) if (nowMs - p.at > PULSE_WAIT_MS) return true; return false; }
  clear() { this.frames.clear(); this.pulses.clear(); }
}
