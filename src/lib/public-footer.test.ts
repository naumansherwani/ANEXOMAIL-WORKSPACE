import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

// His 22 Dec 2026 word: the footer with the technology stack is on every public page.
const PAGES = ["auth", "claim", "join", "onboarding", "rsvp", "trial-ended", "book.$handle", "book.manage", "f.$slug", "index", "plans", "about", "security", "privacy", "billing-policy", "ownership", "enterprise", "partners"];
const read = (p: string) => readFileSync(`src/${p}`, "utf8");

describe("the technology stack is on every public page", () => {
  test("each page renders the site footer (or the Coming soon gate that carries it)", () => {
    for (const p of PAGES) expect([p, /<SiteFooter \/>|<ComingSoonGate/.test(read(`routes/${p}.tsx`))]).toEqual([p, true]);
  });
  test("the founder sign-in never carries the awam footer", () => {
    expect(read("routes/auth.tsx")).toContain("{founderLogin ? null : <SiteFooter />}");
  });
  test("his stack lines are all in the footer", () => {
    const f = read("components/site/SiteFooter.tsx");
    for (const w of ["TLS 1.3 with AES-256-GCM", "X25519MLKEM768", "Ed25519 + ML-DSA", "OpenPGP PQC (RFC 9980)", "MTA-STS · DANE · DMARC (RFC 9989)", "Passkeys · DBSC", "PostgreSQL 16 row-level security", "Merkle logs (RFC 9162)", "Rust + Tokio + Axum", "Media over QUIC", "RFC 9421", "IETF WIMSE", "Key transparency log, checked on your own device"]) expect(f).toContain(w);
  });
});
