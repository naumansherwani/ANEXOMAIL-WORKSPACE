import { describe, expect, test } from "bun:test";
import { soonText } from "./coming-soon-pure"; // ANEXOChat lines are Coming soon lines now (his 21 Dec 2026 22:42 word), words unchanged
import { WORKSPACE_PLANS, CONTRACT_PLANS } from "./plans";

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
      expect(card.features.some((f) => soonText(f).startsWith("ANEXOChat included"))).toBe(true);
    }
  });
});

describe("Business Premium and Business Max cards follow his table", () => {
  test("price, users, every number of his table, yearly free months", async () => {
    const { CONTRACT_PLANS, ALL_PLAN_CARDS, ANNUAL_NOTE } = await import("./plans");
    const prem = CONTRACT_PLANS.find((p) => p.id === "business_premium")!;
    const max = CONTRACT_PLANS.find((p) => p.id === "business_max")!;
    expect([prem.monthly, prem.yearly, max.monthly, max.yearly]).toEqual([21000, 210000, 125000, 1125000]);
    for (const l of ["Up to 7,000 users — no per-user fees", "70TB shared storage for the whole company", "Email attachments up to 100MB", "350TB monthly transfer for the whole company", "ANEXOChat included — send files and videos up to 4GB in chat"]) expect(prem.features.map(soonText)).toContain(l);
    for (const l of ["Unlimited users — no per-user fees", "250TB shared storage for the whole company", "Email attachments up to 250MB", "500TB monthly transfer for the whole company", "ANEXOChat included — send files and videos up to 10GB in chat"]) expect(max.features.map(soonText)).toContain(l);
    expect(ANNUAL_NOTE[max.annual]).toBe("Get 3 months free");
    expect(ALL_PLAN_CARDS.map((p) => p.id)).toEqual(["basic", "pro", "business", "business_pro", "business_premium", "business_max"]);
  });
  test("no contract wording, no slow-down rule and never 125,000 on a card", async () => {
    const { CONTRACT_PLANS } = await import("./plans");
    const text = CONTRACT_PLANS.flatMap((p) => [...p.features, p.userCap ?? "", p.tagline]).join(" ");
    for (const w of ["agreed in your contract", "Speak to us", "sold by contract", "slowed", "throttle", "125,000 users", "125000"]) expect(text).not.toContain(w);
  });
  test("both pages render the six cards with the same checkout button for every card", async () => {
    const { readFileSync } = await import("node:fs");
    for (const f of ["src/routes/index.tsx", "src/routes/plans.tsx"]) {
      const src = readFileSync(f, "utf8");
      expect(src).toContain("ALL_PLAN_CARDS.map(");
      expect(src).not.toContain("p.contract");
      expect(src).not.toContain("Speak to us");
      expect(src).toContain("<PlanCheckoutButton");
    }
  });
});

test("BASE-29: Business Premium and Business Max say they include every other package", () => {
  const prem = CONTRACT_PLANS.find((p) => p.id === "business_premium")!;
  const max = CONTRACT_PLANS.find((p) => p.id === "business_max")!;
  expect(prem.features[0]).toBe("Everything in Basic + Pro + Business + Business Pro");
  expect(max.features[0]).toBe("Everything in Basic + Pro + Business + Business Pro + Business Premium");
});
