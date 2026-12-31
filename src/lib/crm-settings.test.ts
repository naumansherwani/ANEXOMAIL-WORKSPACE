// CEN-1 to CEN-6 (1 Jan 2027): only what a person changed is sent; a hidden amount is never drawn as nothing; a deal is not lost without its reason.
import { readFileSync } from "node:fs";
import { expect, test } from "bun:test";

import { AMOUNT_HIDDEN, money, moneyTotal } from "@/lib/crm";
import { changed, formOf, rateFrom, reasonKey, reasonsOf } from "@/lib/crm-settings";

const d = { zone: "Asia/Karachi", work_days: [1, 2, 3, 4, 5], stage_days: 14, quiet_days: 7, wait_hours: 24, big_deal: 50000, holidays: [{ day: "2027-01-01", name: "New Year" }], limits: [], reasons: [{ key: "price", words: "Price", on: true, own: false }] };
test("nothing is sent when nothing changed, and only the changed part when one did", () => {
  const f = formOf(d);
  expect(changed(f, f)).toBeNull();
  expect(changed(f, { ...f, work_days: [5, 4, 3, 2, 1] })).toBeNull();
  expect(changed(f, { ...f, quiet_days: "9" })).toEqual({ quiet_days: 9 });
  expect(changed(f, { ...f, limits: [{ pipeline: "p", stage: "new", days: "3" }] })).toEqual({ limits: [{ pipeline: "p", stage: "new", days: 3 }] });
});
test("a new reason gets a key the database takes, never one that is taken", () => {
  for (const w of ["Too far away", "قیمت", "!!", "a".repeat(60), "9 months"]) expect(reasonKey(w, [])).toMatch(/^[a-z][a-z0-9_]{1,29}$/);
  expect(reasonKey("Too far", ["r_too_far"])).toBe("r_too_far_2");
  expect(reasonsOf(d)[0].on).toBe(true);
});
test("a hidden amount says so; it is never shown as zero", () => {
  expect(money(undefined, "GBP")).toBe(AMOUNT_HIDDEN);
  expect(moneyTotal([{ value: 5, currency: "GBP" }, { currency: "GBP" }])).toBe(AMOUNT_HIDDEN);
  expect(money(0, "GBP")).toBe("£0");
  expect(rateFrom({ from: "bank", day: "2026-12-31" })).toContain("2026-12-31");
});
test("both boards ask for the reason and move only after it; the settings page names no technology", () => {
  for (const f of ["src/components/app/crm/PipelineBoard.tsx", "src/routes/app.crm.pipeline.tsx"]) { const s = readFileSync(f, "utf8"); expect(s).toContain("<LostReason"); expect(s).toContain("asksReason(e)"); }
  expect(readFileSync("src/routes/app.crm.settings.tsx", "utf8")).not.toMatch(/Rust|PostgreSQL|WebTransport|SQL E\d|\bECB\b/);
});
