import { describe, expect, it } from "bun:test";
import { readFileSync } from "node:fs";
import { DIRECT_PROCS } from "./rpc";

describe("goli speed: opening a checkout never waits for the kernel", () => {
  it("the two checkout doors go straight to the engine", () => {
    expect(DIRECT_PROCS.has("billing.intent")).toBe(true);
    expect(DIRECT_PROCS.has("billing.guestIntent")).toBe(true);
    expect(DIRECT_PROCS.has("dashboard.summary")).toBe(false);
  });
  it("rpc skips the kernel only for those doors", () => {
    const src = readFileSync(new URL("./rpc.ts", import.meta.url), "utf8");
    expect(src).toContain("DIRECT_PROCS.has(procedure) ? null : await kernelRpc");
  });
});
