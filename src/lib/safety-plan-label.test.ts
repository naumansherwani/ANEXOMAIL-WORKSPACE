// 12 Dec 2026: the Safety centre label above its heading names the account's own package, not a fixed "Business Pro" (a Max account was told Business Pro).
import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { surfaceFromSession } from "./plan-surface";

describe("Safety centre label", () => {
  const src = readFileSync(new URL("../routes/app.safety.tsx", import.meta.url), "utf8");
  test("the label comes from the account's package, never a fixed word", () => {
    expect(src).toContain("surfaceFromSession(session?.user, organisation?.slug)");
    expect(src).toContain("{t(copyName)}");
    expect(src).not.toMatch(/ShieldCheck className="size-3\.5 text-cyan-accent" \/>\s*\{t\("Business Pro"\)\}/);
  });
  test("the names the label can show", () => {
    expect(surfaceFromSession({ workspace_plan: "business_max" }, null).copyName).toBe("Business Max");
    expect(surfaceFromSession({ workspace_plan: "business_pro" }, null).copyName).toBe("Business Pro");
  });
});
