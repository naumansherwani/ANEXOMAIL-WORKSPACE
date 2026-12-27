// K11.2 strict CSP (his 28 Dec 2026 02:54 word "3b.2 E284 Rust writer aur CSP ... ONE GO MAIN"). SIDE: AWAM, every page of the site.
// CSP-1: the strict policy text lives in ONE place. CSP-2: src/server.ts sends it on every HTML answer as Content-Security-Policy-Report-Only, so nothing
// can break while the reports show what still runs inline. CSP-3: the report reader below keeps only the directive and the blocked origin (no path,
// no query, no person). CSP-4 (enforce with the TanStack nonce on every script) follows the counted live reports; it is written in the K11.2 checklist.
// web.dev strict CSP: script-src without 'unsafe-inline', object-src 'none', base-uri limited; report-only first, then enforce.

export const CSP_REPORT_PATH = "/csp-report";

/** The strict policy. 'wasm-unsafe-eval' is needed by the browser Rust WASM kernel (WebAssembly.instantiate), never 'unsafe-eval'. */
export function strictPolicy(): string {
  return [
    "script-src 'self' 'wasm-unsafe-eval'",
    "object-src 'none'",
    "base-uri 'self'",
    "frame-ancestors 'self'",
    "form-action 'self' https://polar.sh",
    `report-uri ${CSP_REPORT_PATH}`,
    "report-to csp",
  ].join("; ");
}

export function reportingEndpoints(): string {
  return `csp="${CSP_REPORT_PATH}"`;
}

export function isHtml(contentType: string | null): boolean {
  return !!contentType && contentType.toLowerCase().startsWith("text/html");
}

// a CSP directive name: script-src, script-src-elem, script-src-attr, object-src, base-uri, frame-ancestors, form-action, ... (never free text)
const DIRECTIVE = /^[a-z]+(-[a-z]+)*-(src|elem|attr|uri|ancestors|action)$/;

/** The origin of a blocked address, or the CSP keyword (inline, eval, wasm-eval, data, blob). Never a path or a query. */
export function blockedOrigin(v: unknown): string {
  if (typeof v !== "string" || v.length === 0) return "unknown";
  const s = v.trim().toLowerCase();
  if (["inline", "eval", "wasm-eval", "trusted-types-policy", "trusted-types-sink"].includes(s)) return s;
  if (s.startsWith("data:")) return "data";
  if (s.startsWith("blob:")) return "blob";
  try {
    const u = new URL(v);
    if (u.protocol === "https:" || u.protocol === "http:") return u.origin;
    return u.protocol.replace(/:$/, "") || "unknown";
  } catch {
    return "unknown";
  }
}

export type CspKind = { directive: string; origin: string };

/** Reads one report body: the old form {"csp-report": {...}} or the Reporting API array [{type:"csp-violation", body:{...}}]. At most 20 kinds. */
export function readReports(text: string): CspKind[] {
  if (text.length === 0 || text.length > 16384) return [];
  let j: unknown;
  try {
    j = JSON.parse(text);
  } catch {
    return [];
  }
  const out: CspKind[] = [];
  const one = (r: Record<string, unknown> | undefined) => {
    if (!r || typeof r !== "object") return;
    const d = String(r["effective-directive"] ?? r["effectiveDirective"] ?? r["violated-directive"] ?? "").split(" ")[0].toLowerCase();
    if (!DIRECTIVE.test(d)) return;
    out.push({ directive: d, origin: blockedOrigin(r["blocked-uri"] ?? r["blockedURL"]) });
  };
  if (Array.isArray(j)) {
    for (const x of j.slice(0, 20)) {
      if (x && typeof x === "object" && (x as Record<string, unknown>).type === "csp-violation") one((x as Record<string, unknown>).body as Record<string, unknown>);
    }
  } else if (j && typeof j === "object") {
    one((j as Record<string, unknown>)["csp-report"] as Record<string, unknown>);
  }
  return out;
}

/** Counts kinds and decides when a line may be logged: the first time, then at most once an hour per kind. At most 2000 kinds kept. */
export class CspCounter {
  private seen = new Map<string, { n: number; at: number }>();
  note(k: CspKind, now: number): { log: boolean; n: number } {
    const key = `${k.directive} ${k.origin}`;
    const cur = this.seen.get(key);
    if (!cur) {
      if (this.seen.size >= 2000) return { log: false, n: 0 };
      this.seen.set(key, { n: 1, at: now });
      return { log: true, n: 1 };
    }
    cur.n += 1;
    if (now - cur.at >= 3_600_000) {
      cur.at = now;
      return { log: true, n: cur.n };
    }
    return { log: false, n: cur.n };
  }
}
