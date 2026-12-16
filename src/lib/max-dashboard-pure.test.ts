import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

import {
  APPS,
  GLYPHS,
  groupApps,
  launcherApps,
  orgSeatsStat,
  liveChip,
  readiness,
  readinessWords,
  storageUsedWords,
  storageWords,
  USERS_UNLIMITED_WORDS,
  usersCount,
} from "./max-dashboard-pure";
import { FALLBACKABLE_STATUSES, MAX_NOT_AVAILABLE_YET, isMaxMode, mayFallBack, setMaxMode } from "./max-mode";
import { hasBusinessPlan, isMaxPlan, isTopPlan, normalizeWorkspacePlan, packageCopyName, railItemVisible, showSafety } from "./plan-surface";

describe("business_max plan id", () => {
  test("is understood and named", () => {
    expect(normalizeWorkspacePlan("business_max")).toBe("business_max");
    expect(normalizeWorkspacePlan("Business Max")).toBe("business_max");
    expect(packageCopyName("business_max")).toBe("Business Max");
  });
  test("is a business plan and top plan, the old plans do not change", () => {
    expect(hasBusinessPlan("business_max")).toBe(true);
    expect(isTopPlan("business_max")).toBe(true);
    expect(isTopPlan("business_pro")).toBe(true);
    expect(isTopPlan("business")).toBe(false);
    expect(isMaxPlan("business_max")).toBe(true);
    expect(isMaxPlan("business_pro")).toBe(false);
    expect(normalizeWorkspacePlan("business_pro")).toBe("business_pro");
    expect(normalizeWorkspacePlan("garbage")).toBe("basic");
  });
  test("Max = the Business Pro set on the rail (same pattern, own parts on top)", () => {
    const o = (plan: "business_pro" | "business_max") => ({ plan, kind: "business" as const, founder: false, founderHost: false, aiHost: false, publicMailHost: false });
    for (const to of ["/app", "/app/mail/inbox", "/app/people", "/app/calendar", "/app/work", "/app/crm", "/app/org", "/app/analytics", "/app/domains", "/app/safety", "/app/chat"]) {
      expect(railItemVisible(to, o("business_max"))).toBe(railItemVisible(to, o("business_pro")));
    }
    expect(showSafety("business_max", null, "business")).toBe(true);
    expect(showSafety("business", null, "business")).toBe(false);
  });
  test("AI, Speed, Admin and Founder are never on a Max company", () => {
    const o = { plan: "business_max" as const, kind: "business" as const, founder: false, founderHost: false, aiHost: false, publicMailHost: false };
    for (const to of ["/app/ai-center", "/app/perf", "/app/admin", "/app/founder"]) expect(railItemVisible(to, o)).toBe(false);
  });
});

describe("no Bun fallback for Business Max", () => {
  test("old plans keep the fallback, Max does not", () => {
    setMaxMode(false);
    for (const s of FALLBACKABLE_STATUSES) expect(mayFallBack(s)).toBe(true);
    expect(mayFallBack(401)).toBe(false);
    setMaxMode(true);
    expect(isMaxMode()).toBe(true);
    for (const s of FALLBACKABLE_STATUSES) expect(mayFallBack(s)).toBe(false);
    setMaxMode(false);
    expect(isMaxMode()).toBe(false);
  });
  test("the plain words say what happens, no Bun named", () => {
    expect(MAX_NOT_AVAILABLE_YET.toLowerCase()).toContain("not available yet");
    expect(MAX_NOT_AVAILABLE_YET.toLowerCase()).not.toContain("bun");
  });
  test("rpc.ts stops at the fallback in Max mode and imports the Max module", () => {
    const src = readFileSync(new URL("./rpc.ts", import.meta.url), "utf8");
    expect(src).toContain('from "./max-mode"');
    expect(src).toContain("isMaxMode() && FALLBACKABLE_STATUSES.includes(err.status)");
    expect(src).toContain("MAX_NO_FALLBACK_CODE");
  });
  test("the Max module has no network, storage, WebSocket, Bun or Node", () => {
    const src = readFileSync(new URL("./max-mode.ts", import.meta.url), "utf8").replace(/\/\*[\s\S]*?\*\//g, "");
    for (const bad of ["fetch(", "WebSocket", "localStorage", "process.", "require(", "node:", "Bun."]) expect(src).not.toContain(bad);
  });
});

describe("users: unlimited on the page, the cap only in the backend", () => {
  test("the page says Unlimited users and names no limit", () => {
    expect(USERS_UNLIMITED_WORDS).toBe("Unlimited users");
    const comp = readFileSync(new URL("../components/app/dashboard/MaxLauncher.tsx", import.meta.url), "utf8");
    const pure = readFileSync(new URL("./max-dashboard-pure.ts", import.meta.url), "utf8").replace(/\/\*[\s\S]*?\*\//g, "");
    for (const src of [comp.replace(/\/\*[\s\S]*?\*\//g, "").replace(/\/\/.*$/gm, ""), pure]) {
      expect(src).not.toContain("125000");
      expect(src).not.toContain("125,000");
      expect(src).not.toContain("MAX_SEAT_CAP");
      expect(src).not.toContain("capState");
      expect(src).not.toContain("90 percent");
    }
    expect(comp).toContain("USERS_UNLIMITED_WORDS");
  });
  test("the count is shown only when it is a real whole number; zero is real", () => {
    expect(usersCount(0)).toBe(0);
    expect(usersCount(42)).toBe(42);
    expect(usersCount(-1)).toBeNull();
    expect(usersCount(1.5)).toBeNull();
    expect(usersCount(NaN)).toBeNull();
    expect(usersCount("3")).toBeNull();
    expect(usersCount(undefined)).toBeNull();
  });
  test("storage words: nothing without real numbers, the account's own figures with them, no star", () => {
    expect(storageWords(undefined, 5)).toBeNull();
    expect(storageWords(-1, 5)).toBeNull();
    expect(storageWords(3_200_000, 300e9)).toBe("3.2 MB of 300.0 GB");
  });
  test("storage used words: only the used amount, never a limit, zero is real, junk is nothing", () => {
    expect(storageUsedWords(0)).toBe("0 KB used");
    expect(storageUsedWords(3_200_000)).toBe("3.2 MB used");
    expect(storageUsedWords(2.5e12)).toBe("2.5 TB used");
    expect(storageUsedWords(-1)).toBeNull();
    expect(storageUsedWords(NaN)).toBeNull();
    expect(storageUsedWords("3")).toBeNull();
    expect(storageUsedWords(undefined)).toBeNull();
    expect(storageUsedWords(3_200_000)).not.toContain(" of ");
  });
  test("the Max launcher calls the used-only words and never reads the limit", () => {
    const comp = readFileSync(new URL("../components/app/dashboard/MaxLauncher.tsx", import.meta.url), "utf8");
    expect(comp).toContain("storageUsedWords(summary.data.storage_used_bytes)");
    expect(comp).not.toContain("storage_limit_bytes");
  });
});

describe("launcher", () => {
  const max = { plan: "business_max" as const, kind: "business" as const };
  test("every app has a glyph, two colours and a route", () => {
    for (const a of APPS) {
      expect(GLYPHS[a.icon]).toBeTruthy();
      expect(a.colors).toHaveLength(2);
      expect(a.to.startsWith("/app/")).toBe(true);
    }
  });
  test("Max sees the Business Pro rail apps and the pages outside the rail", () => {
    const ids = launcherApps(max).map((a) => a.id);
    for (const id of ["mail", "people", "calendar", "chat", "work", "crm", "analytics", "domains", "org", "safety", "movein", "storage", "billing", "settings", "account"]) expect(ids).toContain(id);
  });
  test("Basic never gets Org, ANEXOChat or Safety in the list, AI/Speed/Admin are not apps at all", () => {
    const ids = launcherApps({ plan: "basic", kind: "business" }).map((a) => a.id);
    for (const id of ["org", "chat", "safety", "crm", "work"]) expect(ids).not.toContain(id);
    for (const a of APPS) expect(["ai", "speed", "admin", "founder"]).not.toContain(a.id);
  });
  test("groups come in the approved order Talk, Work, Company", () => {
    expect(groupApps(launcherApps(max)).map((g) => g.group)).toEqual(["Talk", "Work", "Company"]);
  });
  test("readiness is read from the real endpoint counts and never says green", () => {
    const by = (id: string) => APPS.find((a) => a.id === id)!;
    expect(readiness(by("people"))).toBe("ready");
    expect(readiness(by("calendar"))).toBe("ready");
    expect(readiness(by("mail"))).toBe("partial");
    expect(readiness(by("chat"))).toBe("none");
    expect(readiness(by("work"))).toBe("unknown");
    expect(readinessWords("none")).toBe("Not available yet");
    // build status is internal: a customer never sees these words on a tile
    for (const r of ["ready", "partial", "unknown"] as const) {
      expect(readinessWords(r)).toBe("");
      expect(readinessWords(r)).not.toMatch(/rust|progress/i);
    }
    for (const r of ["ready", "partial", "none", "unknown"] as const) expect(readinessWords(r).toLowerCase()).not.toContain("green");
  });
  test("the endpoint counts add up to the re-count in the records (379 / 161) for the apps listed", () => {
    // Listed apps are part of the 379 behind the real apps; this keeps the table from drifting silently.
    const total = APPS.reduce((n, a) => n + (a.endpoints?.total ?? 0), 0);
    const rust = APPS.reduce((n, a) => n + (a.endpoints?.rust ?? 0), 0);
    expect(rust).toBeLessThanOrEqual(total);
    expect(total).toBeLessThanOrEqual(379);
    expect(rust).toBeLessThanOrEqual(161);
  });
});

describe("honest live chip", () => {
  test("never says live unless WebTransport is up", () => {
    expect(liveChip("webtransport").live).toBe(true);
    expect(liveChip("poll").live).toBe(false);
    expect(liveChip("poll").text.toLowerCase()).not.toContain("live");
    expect(liveChip(null).live).toBe(false);
  });
});

describe("pure module hygiene", () => {
  test("no network, storage, WebSocket, Bun, Node, mock or invented number words", () => {
    const src = readFileSync(new URL("./max-dashboard-pure.ts", import.meta.url), "utf8").replace(/\/\*[\s\S]*?\*\//g, "");
    for (const bad of ["fetch(", "WebSocket", "localStorage", "Math.random", "process.", "require(", "node:", "Bun.", "sample", "mock", "lorem"]) expect(src).not.toContain(bad);
  });
});


describe("Organisation overview seats on Max (ORG-156, O-02)", () => {
  test("a Max company shows the real number with Unlimited users and never a limit", () => {
    const s = orgSeatsStat(1, 1, true, "business_max");
    expect(s).toEqual({ value: "1", hint: "Unlimited users" });
    expect(`${s.value} ${s.hint}`).not.toMatch(/\/|125|\blimit\b|\bcap\b/i);
    expect(orgSeatsStat(0, 5, true, "x")).toEqual({ value: "0", hint: "Unlimited users" });
  });
  test("every other package keeps used/total and its plan name as before", () => {
    expect(orgSeatsStat(3, 20, false, "pro")).toEqual({ value: "3/20", hint: "Pro" });
    expect(orgSeatsStat(1, null, false, null)).toEqual({ value: "1/\u2014", hint: undefined });
  });
  test("no data yet is a dash, and Max still never invents a limit", () => {
    expect(orgSeatsStat(undefined, undefined, false, "pro")).toEqual({ value: "\u2014", hint: "Pro" });
    expect(orgSeatsStat(null, 9, true, null)).toEqual({ value: "\u2014", hint: "Unlimited users" });
    expect(orgSeatsStat(-1, 9, true, null).value).toBe("\u2014");
  });
});

describe("PM-LOOK-2: no raw plan id on a screen", () => {
  test("org seats hint names the package, never business_premium", () => {
    expect(orgSeatsStat(1, 7000, false, "business_premium")).toEqual({ value: "1/7000", hint: "Business Premium" });
    expect(orgSeatsStat(1, 5, false, "some_new_code").hint).toBeUndefined();
  });
});
