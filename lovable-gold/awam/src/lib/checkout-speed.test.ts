import { describe, expect, it } from "bun:test";
import { readFileSync } from "node:fs";
import { DIRECT_PROCS } from "./rpc";

describe("his 20 Dec 22:47 word: checkout over WebTransport", () => {
  it("the checkout doors do not skip the kernel road", () => {
    expect(DIRECT_PROCS.has("billing.intent")).toBe(false);
    expect(DIRECT_PROCS.has("billing.guestIntent")).toBe(false);
  });
  it("the plan button uses the Rust doors and wakes the kernel early", () => {
    const src = readFileSync(new URL("../components/site/PlanCheckoutButton.tsx", import.meta.url), "utf8");
    expect(src).toContain("export const CHECKOUT_VIA_RUST = true;");
    expect(src).toContain("if (CHECKOUT_VIA_RUST) warmKernel();");
  });
});
