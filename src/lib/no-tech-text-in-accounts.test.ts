import { describe, expect, test } from "bun:test";
import { readdirSync, readFileSync } from "node:fs";

// BASE-14 (13 Dec 2026, his word in capitals: the technology text stays in the backend, the customer never reads it inside an account).
// These are the sentences that were removed from the screens of an account; none may come back. Founder screens and the public site (footer promises) are not scanned.
const FORBIDDEN = [
  "read from the server",
  "nothing is estimated",
  "as the server last measured",
  "Full evidence pack lives on",
  "tamper-evident",
  "hash-chained",
  "append-only and",
  "Rust WT live",
  "Rust RPC",
  "WebTransport live",
  "QUIC live",
  "HTTP/3 polling",
  "Rust SFU",
  "QUIC signal",
  "QUIC · Rust primary",
  "Supabase Realtime fallback",
  "its Rust service answers",
  "server truth",
  "the server enforces",
  "Hash recorded",
  "Body hash sealed",
  "Tokens revoked on the server",
];

function accountFiles(): string[] {
  const out: string[] = [];
  const routes = readdirSync("src/routes").filter((f) => /^app\.(org|security|crm|mail|chat|admin|integrations|safety)/.test(f) && f.endsWith(".tsx") && !f.includes("founder"));
  for (const f of routes) out.push(`src/routes/${f}`);
  for (const dir of ["src/components/app/org", "src/components/app/chat", "src/components/app/dashboard", "src/components/app/security"]) {
    for (const f of readdirSync(dir)) if (f.endsWith(".tsx")) out.push(`${dir}/${f}`);
  }
  return out;
}

describe("no technology text on the screens of an account (BASE-14)", () => {
  test("none of the removed sentences is back", () => {
    const hits: string[] = [];
    for (const f of accountFiles()) {
      const text = readFileSync(f, "utf8");
      for (const line of text.split("\n")) {
        const t = line.trim();
        if (t.startsWith("//") || t.startsWith("*") || t.startsWith("/*")) continue;
        for (const w of FORBIDDEN) if (line.includes(w)) hits.push(`${f}: ${w}`);
      }
    }
    expect(hits).toEqual([]);
  });
  test("the Organisation overview shows only real numbers with no technology sentence", () => {
    const src = readFileSync("src/routes/app.org.index.tsx", "utf8");
    expect(src).not.toContain("estimated");
    expect(src).not.toContain("last measured");
    expect(src).toContain('label="Active members" value={o ? String(o.members_active) : "—"}');
  });
});
