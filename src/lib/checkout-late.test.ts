import { describe, expect, test } from "bun:test";
import { LATE_BODY, LATE_HEADING, LATE_MAILTO, LATE_MINUTES, SUPPORT_ADDRESS, isLate } from "./checkout-late";

describe("G11 customer line", () => {
  test("late only from 15 minutes, only when the engine says late and the minutes agree", () => {
    expect(LATE_MINUTES).toBe(15);
    expect(isLate({ settled: false, late: true, waiting_minutes: 15 })).toBe(true);
    expect(isLate({ settled: false, late: true, waiting_minutes: 240 })).toBe(true);
    expect(isLate({ settled: false, late: true, waiting_minutes: 14 })).toBe(false);
    expect(isLate({ settled: false, late: false, waiting_minutes: 90 })).toBe(false);
  });
  test("a bad or missing field is never late", () => {
    expect(isLate(null)).toBe(false);
    expect(isLate(undefined)).toBe(false);
    expect(isLate({})).toBe(false);
    expect(isLate({ late: true })).toBe(false);
    expect(isLate({ late: true, waiting_minutes: "20" })).toBe(false);
    expect(isLate({ late: true, waiting_minutes: 20.5 })).toBe(false);
    expect(isLate({ late: true, waiting_minutes: -3 })).toBe(false);
    expect(isLate({ late: true, waiting_minutes: null })).toBe(false);
    expect(isLate({ late: "true", waiting_minutes: 20 })).toBe(false);
  });
  test("a settled payment is never late", () => {
    expect(isLate({ settled: true, late: true, waiting_minutes: 60 })).toBe(false);
  });
  test("the words are plain and carry the support address once, no technology word", () => {
    expect(SUPPORT_ADDRESS).toBe("resolved@anexomail.com");
    expect(LATE_BODY.split(SUPPORT_ADDRESS).length).toBe(2);
    expect(LATE_MAILTO.startsWith("mailto:resolved@anexomail.com?subject=")).toBe(true);
    for (const w of [LATE_HEADING, LATE_BODY]) {
      expect(/polar|rust|wasm|ed25519|ml-dsa|sha-|kernel|intent/i.test(w)).toBe(false);
    }
  });
});
