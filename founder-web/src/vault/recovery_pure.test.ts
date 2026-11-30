import { describe, expect, test } from "bun:test";
import { headline, parseRec, sayRec } from "./recovery_pure";
describe("recovery card pure part", () => {
  test("only the exact server shape is a state", () => {
    expect(parseRec({ why: "ok", state: "open", hours_left: 71, can_complete: false, alerts_sent: 1 })).toEqual({ state: "open", hours_left: 71, can_complete: false, alerts_sent: 1 });
    expect(parseRec({ why: "refused" })).toBeNull(); expect(parseRec({ why: "ok", state: "bogus" })).toBeNull(); expect(parseRec(null)).toBeNull(); expect(parseRec("x")).toBeNull();
    expect(parseRec({ why: "ok", state: "none" })?.hours_left).toBe(0); expect(parseRec({ why: "ok", state: "open", hours_left: -3 })?.hours_left).toBe(0);
  });
  test("headlines say the truth in plain words", () => {
    expect(headline(null)).toContain("not available");
    expect(headline({ state: "open", hours_left: 1, can_complete: false, alerts_sent: 0 })).toBe("A recovery is running: 1 hour left. Your phone is alerted every hour.");
    expect(headline({ state: "open", hours_left: 0, can_complete: true, alerts_sent: 72 })).toContain("finish the recovery or cancel");
    expect(headline({ state: "cancelled", hours_left: 0, can_complete: false, alerts_sent: 5 })).toContain("unchanged");
    expect(headline({ state: "completed", hours_left: 0, can_complete: false, alerts_sent: 72 })).toContain("new key");
  });
  test("unknown words become the closed refusal text", () => { expect(sayRec("drop table")).toBe("The server refused this."); expect(sayRec("not_ready")).toContain("not over"); });
});
