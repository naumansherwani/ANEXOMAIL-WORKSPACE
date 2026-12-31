/**
 * How fast the site is for THIS visitor, measured now (his 31 Dec 2026 22:05 word: live, from the server and the database, every minute, no mock data).
 * Nothing here is remembered from another visitor and nothing is typed by hand: without an answer there is no number.
 */
import { askSignedLine, type SignedLine } from "./signed-line";

export type Part = { name: string; ms: number | null; state: string };
/** what the server keeps in reserve, in per cent; null when it did not say */
export type Power = { processor: number | null; memory: number | null };
/** both fingerprints of the answer, worked out on the visitor's device and joined to the answer before it */
export type Proof = { sha256: string; sha512: string; ms: number };
/** half of the database answers of the last hour were faster than p50, 95 of 100 faster than p95; null while there are too few */
export type Shares = { p50: number | null; p95: number | null };
export type Measure = {
  /** from the question to the checked answer, over the visitor's own network */
  roadMs: number;
  /** one check of both signatures in the visitor's own browser */
  checkMs: number;
  checksPerSecond: number;
  parts: Part[];
  power: Power;
  proof: Proof;
  database: Shares;
  /** when the server took its own readings (its clock, UTC) */
  serverAt: string | null;
  /** the road this very answer took, as the browser names it; null when it does not say */
  road: string | null;
  at: Date;
};

/** The middle one of several tries, so one slow moment does not tell the story. */
export function middle(list: number[]): number {
  const s = [...list].sort((a, b) => a - b);
  return s.length ? s[Math.floor(s.length / 2)]! : 0;
}

/** The answer without its envelope; anything that is not an answer is empty. */
function inside(body: string): Record<string, unknown> {
  let v: unknown;
  try {
    v = JSON.parse(body);
  } catch {
    return {};
  }
  for (const k of ["result", "data"]) {
    const o = v as Record<string, unknown> | null;
    if (o && typeof o === "object" && o[k] && typeof o[k] === "object") v = o[k];
  }
  return v && typeof v === "object" ? (v as Record<string, unknown>) : {};
}

export function powerOf(body: string): Power {
  const p = inside(body)["power"] as Record<string, unknown> | undefined;
  const n = (k: string) => (typeof p?.[k] === "number" && p[k] >= 0 && p[k] <= 100 ? (p[k] as number) : null);
  return { processor: n("processor_free"), memory: n("memory_free") };
}

export function sharesOf(body: string): Shares {
  const d = inside(body)["database"] as Record<string, unknown> | undefined;
  const n = (k: string) => (typeof d?.[k] === "number" ? (d[k] as number) : null);
  return { p50: n("p50_ms"), p95: n("p95_ms") };
}

export function serverTime(body: string): string | null {
  const t = inside(body)["updated_at"];
  return typeof t === "string" && !Number.isNaN(Date.parse(t)) ? t : null;
}

/** The server takes new readings every half minute. The same reading again after more than 45 seconds is an old one, and is called so. */
export const isStale = (seenAt: string | null, seenForMs: number): boolean => seenAt === null || seenForMs > 45_000;

/** Where the needle stands: 0 = slow, 1 = fast. A dial of times is not even, or a fast answer could not be told from a very fast one. */
export function needle(ms: number, slow: number, fast: number): number {
  if (!(ms > 0)) return 1;
  return Math.min(1, Math.max(0, Math.log(slow / ms) / Math.log(slow / fast)));
}

/** What a person feels at this time: under 100 ms at once, up to a second a steady flow, above it he waits (web.dev, RAIL). */
export const feels = (ms: number): "At once" | "Steady flow" | "Slow" => (ms <= 100 ? "At once" : ms <= 1000 ? "Steady flow" : "Slow");

/** The parts of the service from the signed answer; a part without a time stays without one. */
export function partsOf(body: string): Part[] {
  const list = inside(body)["components"];
  return (Array.isArray(list) ? (list as unknown[]) : []).flatMap((x) => {
    const c = x as Record<string, unknown>;
    return typeof c["name"] === "string" ? [{ name: c["name"], state: String(c["state"] ?? ""), ms: typeof c["ms"] === "number" ? c["ms"] : null }] : [];
  });
}

const hex = (b: ArrayBuffer) => [...new Uint8Array(b)].map((x) => x.toString(16).padStart(2, "0")).join("");

/** SHA-256 and SHA-512 of this answer together with the one before: a number that somebody swaps later no longer fits the next one. */
export async function proofOf(body: string, before: string, clock: () => number = () => performance.now()): Promise<Proof> {
  const t = clock(),
    bytes = new TextEncoder().encode(`${before}\n${body}`);
  const [a, b] = await Promise.all([crypto.subtle.digest("SHA-256", bytes), crypto.subtle.digest("SHA-512", bytes)]);
  return { sha256: hex(a), sha512: hex(b), ms: clock() - t };
}

/** The name a person knows for the road the browser reports. */
export function roadName(proto: string | undefined): string | null {
  return proto === "h3" ? "HTTP/3 over QUIC" : proto === "h2" ? "HTTP/2, because this network blocks QUIC" : null;
}

function roadNow(): string | null {
  if (typeof performance === "undefined" || !performance.getEntriesByType) return null;
  const seen = performance.getEntriesByType("resource").filter((e) => e.name.includes("/rpc/status.public")) as (PerformanceEntry & { nextHopProtocol?: string })[];
  return roadName(seen[seen.length - 1]?.nextHopProtocol);
}

export async function measure(before = "", ask: () => Promise<SignedLine> = askSignedLine, clock: () => number = () => performance.now()): Promise<Measure> {
  const a = clock(),
    line = await ask(),
    roadMs = clock() - a,
    one: number[] = [];
  for (let i = 0; i < 15; i++) {
    const t = clock();
    if (!line.check(line.text)) throw new Error("answer_not_genuine");
    one.push(clock() - t);
  }
  const total = one.reduce((x, y) => x + y, 0);
  return { roadMs, checkMs: middle(one), checksPerSecond: total > 0 ? Math.floor((one.length * 1000) / total) : 0, parts: partsOf(line.body), power: powerOf(line.body), database: sharesOf(line.body), serverAt: serverTime(line.body), proof: await proofOf(line.body, before, clock), road: roadNow(), at: new Date() };
}

/** When the first words of this visit stood on the screen; null when the browser does not say. */
export function firstWordsMs(): number | null {
  if (typeof performance === "undefined" || !performance.getEntriesByName) return null;
  const e = performance.getEntriesByName("first-contentful-paint")[0];
  if (!e) return null;
  // a page opened in a tab that stood in the back has no honest number (web.dev, First Contentful Paint)
  if (performance.getEntriesByType("visibility-state").some((v) => v.name === "hidden" && v.startTime < e.startTime)) return null;
  const from = (performance.getEntriesByType("navigation")[0] as (PerformanceEntry & { activationStart?: number }) | undefined)?.activationStart ?? 0;
  return Math.max(0, e.startTime - from);
}

export const plainMs = (n: number): string => (n >= 1000 ? `${(n / 1000).toFixed(1)} s` : n >= 10 ? `${Math.round(n)} ms` : n >= 0.1 ? `${n.toFixed(1)} ms` : "under 0.1 ms");
