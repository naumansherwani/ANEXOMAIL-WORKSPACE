import { describe, expect, test } from "bun:test";
import { WORKSPACE_PLANS } from "./plans";

/**
 * His word (14 Dec 2026 00:31): the package plan shows the people what they get, in plain words;
 * backend things are not shown on a plan card (landing page and Billing page read the same list).
 */
const BACKEND_WORDS = [
  "QUIC", "AV1", "VP9", "VP8", "H.264", "Opus", "FEC", "DTX", "P2P", "simulcast", "telemetry",
  "p50", "p95", "p99", "Rust", "engine", "relay", "codec", "deterministic", "append-only", "provenance",
  "hash", "ms UTC", "WebTransport", "per user / month",
];

describe("plan cards speak plain words", () => {
  test("no backend word on any workspace plan card", () => {
    for (const card of WORKSPACE_PLANS) {
      for (const line of card.features) {
        for (const w of BACKEND_WORDS) {
          expect({ card: card.id, line, hit: new RegExp(`(^|[^a-z0-9])${w.replace(/[.*+?^${}()|[\]\\/]/g, "\\$&")}($|[^a-z0-9])`, "i").test(line) }).toEqual({ card: card.id, line, hit: false });
        }
      }
    }
  });
  test("ANEXOChat is named plainly on Business and Business Pro", () => {
    for (const id of ["business", "business_pro"]) {
      const card = WORKSPACE_PLANS.find((p) => p.id === id)!;
      expect(card.features.some((f) => f.startsWith("ANEXOChat included"))).toBe(true);
    }
  });
});

describe("Business Premium and Business Max cards follow his table", () => {
  test("price, users, yearly free months and the contract button", async () => {
    const { CONTRACT_PLANS, ALL_PLAN_CARDS, ANNUAL_NOTE } = await import("./plans");
    const prem = CONTRACT_PLANS.find((p) => p.id === "business_premium")!;
    const max = CONTRACT_PLANS.find((p) => p.id === "business_max")!;
    expect([prem.monthly, prem.yearly, max.monthly, max.yearly]).toEqual([21000, 210000, 125000, 1125000]);
    expect(prem.features).toContain("Up to 7,000 users — no per-user fees");
    expect(prem.features).toContain("Email attachments up to 100MB");
    expect(max.features).toContain("Unlimited users — no per-user fees");
    expect(ANNUAL_NOTE[max.annual]).toBe("Get 3 months free");
    expect(prem.contract && max.contract).toBe(true);
    expect(ALL_PLAN_CARDS.map((p) => p.id)).toEqual(["basic", "pro", "business", "business_pro", "business_premium", "business_max"]);
  });
  test("starred numbers of his table are not public on the cards, and 125,000 is never on a card", async () => {
    const { CONTRACT_PLANS } = await import("./plans");
    const text = CONTRACT_PLANS.flatMap((p) => [...p.features, p.userCap ?? "", p.tagline]).join(" ");
    for (const starred of ["70TB", "70 TB", "350TB", "250TB", "500TB", "250MB", "10GB", "125,000 users", "125000"]) {
      expect(text).not.toContain(starred);
    }
  });
  test("both pages render the six cards and send contract plans to Speak to us, never to checkout", async () => {
    const { readFileSync } = await import("node:fs");
    for (const f of ["src/routes/index.tsx", "src/routes/plans.tsx"]) {
      const src = readFileSync(f, "utf8");
      expect(src).toContain("ALL_PLAN_CARDS.map(");
      expect(src).toContain("p.contract ?");
      expect(src).toContain("Speak to us — sold by contract");
    }
  });
});
