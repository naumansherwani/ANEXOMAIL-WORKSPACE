import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { OPENING_MS, LOADER_MS, SETUP_BODY, SETUP_HEADING, SETUP_STEPS, polarPaid, setupSteps, setupView } from "./plan-setup";

describe("G4: Setting up your plan (every package)", () => {
  test("his Option C words, word for word", () => {
    expect(SETUP_HEADING).toBe("Setting up your plan");
    expect(SETUP_BODY).toBe("We have your payment and are activating your account now.");
    expect([...SETUP_STEPS]).toEqual(["Payment received", "Activating your account", "Opening your workspace"]);
  });
  test("no percentage, no countdown, no time promise, no refund and no technology word", () => {
    const all = [SETUP_HEADING, SETUP_BODY, ...SETUP_STEPS].join(" ").toLowerCase();
    for (const w of ["%", "second", "minute", "refund", "polar", "rust", "kernel", "webtransport", "server"]) expect(all.includes(w)).toBe(false);
  });
  test("the scene follows the money and the switch-on", () => {
    expect(setupView({ status: "loading", paid: false, settled: true, handoff: false })).toBe("checking");
    expect(setupView({ status: "loading", paid: true, settled: true, handoff: false })).toBe("activating");
    expect(setupView({ status: "success", paid: true, settled: false, handoff: false })).toBe("activating");
    expect(setupView({ status: "success", paid: true, settled: true, handoff: false })).toBe("opening");
    expect(setupView({ status: "success", paid: true, settled: true, handoff: true })).toBe("loader");
    expect(setupView({ status: "failed", paid: true, settled: false, handoff: false })).toBe("failed");
    expect(setupView({ status: "missing", paid: false, settled: true, handoff: false })).toBe("missing");
  });
  test("the steps never claim more than is true", () => {
    expect(setupSteps("activating")).toEqual(["ok", "now", "idle"]);
    expect(setupSteps("opening")).toEqual(["ok", "ok", "now"]);
    expect(setupSteps("checking")).toEqual(["idle", "idle", "idle"]);
  });
  test("only Polar's own paid words count", () => {
    expect(polarPaid("confirmed")).toBe(true);
    expect(polarPaid("succeeded")).toBe(true);
    for (const w of ["open", "expired", "failed", "", undefined, null]) expect(polarPaid(w)).toBe(false);
  });
  test("short hand-over: third step, then the original loader", () => {
    expect(OPENING_MS).toBeGreaterThan(500);
    expect(OPENING_MS + LOADER_MS).toBeLessThan(4000);
  });
  test("wiring: the checkout page uses the scene, the ORIGINAL WorkspaceLoader and keeps the G11 line", () => {
    const page = readFileSync(new URL("../routes/checkout.done.tsx", import.meta.url), "utf8");
    expect(page.includes('import { WorkspaceLoader } from "@/components/app/WorkspaceLoader";')).toBe(true);
    expect(page.includes('if (view === "loader") return <WorkspaceLoader')).toBe(true);
    expect(page.includes("<PlanSetup steps={setupSteps(view)}>")).toBe(true);
    expect(page.includes('data-testid="checkout-late-line"')).toBe(true);
    expect(page.includes("A receipt and next steps have been sent to your email.")).toBe(false);
  });
});
