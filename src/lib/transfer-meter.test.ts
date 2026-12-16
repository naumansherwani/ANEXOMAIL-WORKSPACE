import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { transferLineText, transferWarn, type TransferMeter } from "./transfer-meter";
import { VERIFIED_PREFIXES } from "./answer-verify";

const base: TransferMeter = {
  month: "2026-12-01", resets_on: "2027-01-01", used_bytes: 1_000_000_000, mail_out_bytes: 1, download_bytes: 0,
  pool_bytes: 250_000_000_000, pool_gb: 250, percent: 0.4, level: "ok", plan: "basic", slowed: false, billed: false,
  words: "1.0 GB of 250 GB monthly transfer used",
};

describe("monthly transfer meter (E245, O-59)", () => {
  test("the line uses the server's plain words, and falls back when the meter is not answering", () => {
    expect(transferLineText(base)).toBe("1.0 GB of 250 GB monthly transfer used");
    expect(transferLineText(null)).toBeNull();
    expect(transferLineText({ ...base, level: "unknown" })).toBeNull();
  });
  test("70, 85 and 100 percent are shown as a warning; ok is not", () => {
    expect(transferWarn(base)).toBe(false);
    for (const l of ["70", "85", "100"] as const) expect(transferWarn({ ...base, level: l })).toBe(true);
  });
  test("the door travels the signed dashboard area (kernel-verified answer)", () => {
    expect(VERIFIED_PREFIXES.some((p) => "dashboard.transfer".startsWith(p))).toBe(true);
  });
  test("the billing line is wired to the meter", () => {
    const src = readFileSync("src/routes/app.billing.tsx", "utf8");
    expect(src).toContain("<TransferLine pool={PLAN_TRANSFER_POOL[s.plan]}");
    expect(src).toContain('rpc<TransferMeter>("dashboard.transfer"'.length > 0 ? "useTransferMeter()" : "");
  });
});
