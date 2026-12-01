// FH-1 FOUNDER HEARTBEAT, pure parsing of the one signed door /founder/v1/heartbeat (server probes.rs, SQL E208). Fail closed: anything that is not exactly the agreed shape is null. Words and numbers only.
// Same dot words and the same 12 second stale rule as the Desk pipeline card; nothing is shared with the Desk (DESK ISOLATION LAW). A service the server does not measure stays "no signal", never green.
export type HbState = "operational" | "degraded" | "outage" | "unknown";
export type HbRow = { service: string; label: string; critical: boolean; state: HbState; ageS: number | null; latencyMs: number | null };
export type Heartbeat = { rows: HbRow[]; everyS: number; staleS: number };
export const STALE_S = 12;
const STATES = ["operational", "degraded", "outage", "unknown"];
const nat = (x: unknown): x is number => typeof x === "number" && Number.isInteger(x) && x >= 0;
export function parseHeartbeat(j: unknown): Heartbeat | null {
  const o = j as Record<string, unknown> | null;
  if (!o || o.why !== "ok" || !Array.isArray(o.services) || o.services.length === 0 || o.services.length > 20 || !nat(o.every_s) || !nat(o.stale_s)) return null;
  const rows: HbRow[] = [];
  for (const s of o.services as Record<string, unknown>[]) {
    if (!s || typeof s.service !== "string" || !/^[a-z0-9_]{2,24}$/.test(s.service) || typeof s.label !== "string" || s.label.length < 1 || s.label.length > 80 || !STATES.includes(s.state as string)) return null;
    if (!(s.age_s === null || nat(s.age_s)) || !(s.latency_ms === null || nat(s.latency_ms))) return null;
    rows.push({ service: s.service, label: s.label, critical: s.critical === true, state: s.state as HbState, ageS: s.age_s as number | null, latencyMs: s.latency_ms as number | null });
  }
  return { rows, everyS: o.every_s, staleS: o.stale_s };
}
/** The answer itself is older than 12 seconds: show it as stale, never as live. */
export function isStale(lastOkMs: number | null, nowMs: number): boolean { return lastOkMs === null || nowMs - lastOkMs > STALE_S * 1000; }
export const STATE_WORDS: Record<HbState, string> = { operational: "Working", degraded: "Slow", outage: "Down", unknown: "No signal in the last 12 seconds" };
export type Dot = "ok" | "warn" | "fail" | "unknown";
/** One dot for the top bar: only MEASURED services count; a down service = fail, a slow one or a stale answer = warn, nothing measured = unknown. */
export function overallDot(h: Heartbeat | null, stale: boolean): Dot {
  if (!h) return "unknown";
  const m = h.rows.filter((r) => r.state !== "unknown");
  if (m.length === 0) return "unknown";
  if (m.some((r) => r.state === "outage")) return "fail";
  if (stale || m.some((r) => r.state === "degraded")) return "warn";
  return "ok";
}
export function dotWords(d: Dot): string { return d === "ok" ? "Heartbeat: every measured service is working" : d === "fail" ? "Heartbeat: a service is down" : d === "warn" ? "Heartbeat: slow or the answer is old" : "Heartbeat: no signal yet"; }
export function rowDot(r: HbRow, stale: boolean): Dot { return stale ? "unknown" : r.state === "operational" ? "ok" : r.state === "degraded" ? "warn" : r.state === "outage" ? "fail" : "unknown"; }
