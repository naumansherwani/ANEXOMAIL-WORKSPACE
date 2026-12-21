import { describe, expect, test } from "bun:test";
import { MODULES } from "./registry";
describe("desk module registry", () => {
  test("keys are unique and every module names its phase and technology", () => {
    expect(new Set(MODULES.map((m) => m.key)).size).toBe(MODULES.length);
    for (const m of MODULES) { expect(m.phase.length).toBeGreaterThan(1); expect(m.tech.length).toBeGreaterThan(3); expect(m.what.length).toBeGreaterThan(10); }
  });
  test("cases sit under Anexomail Workspace; Managed Move-In under Customer Operations", () => {
    expect(MODULES.find((m) => m.key === "cases")?.group).toBe("Anexomail Workspace");
    expect(MODULES.find((m) => m.key === "movein")?.label).toBe("Managed Move-In");
  });
  test("his 2 Dec word: CRM sits under Anexomail Workspace; the old Company group is named Anexomail Command OS", () => {
    expect(MODULES.find((m) => m.key === "crm")?.group).toBe("Anexomail Workspace");
    expect(MODULES.find((m) => m.key === "bridge")?.group).toBe("Anexomail Command OS");
    expect(MODULES.some((m) => (m.group as string) === "Company")).toBe(false);
  });
  test("only wired modules are live: today Escalations, Alerts, SLA clocks (D5c), Bridge (BL-29CC1-D5) , Systems (D7) and Managed Move-In (M5, 21 Dec 2026)", () => { expect(MODULES.filter((m) => m.status === "live").map((m) => m.key).sort()).toEqual(["alerts", "bridge", "escalations", "movein", "plans", "settings", "sla", "systems", "team"]); });
  test("Finance and Polar are not Desk modules", () => { expect(MODULES.some((m) => /finance|polar/i.test(m.key))).toBe(false); });
});
