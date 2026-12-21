import { describe, expect, test } from "bun:test";
import { LATE_BODY, LATE_HEADING, LATE_MAILTO, LATE_MINUTES, POLL_MAX_MS, SUPPORT_ADDRESS, isLate, pollStep } from "./checkout-late";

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

describe("G11 audit: the re-check has limits", () => {
  test("asks only while visible, stops after two hours or on a refusal", () => {
    expect(pollStep({ hidden: false, elapsedMs: 0 })).toBe("ask");
    expect(pollStep({ hidden: true, elapsedMs: 0 })).toBe("skip");
    expect(pollStep({ hidden: false, elapsedMs: POLL_MAX_MS })).toBe("stop");
    expect(pollStep({ hidden: true, elapsedMs: POLL_MAX_MS + 1 })).toBe("stop");
    for (const s of [401, 403, 404]) expect(pollStep({ hidden: false, elapsedMs: 1, lastStatus: s })).toBe("stop");
    expect(pollStep({ hidden: false, elapsedMs: 1, lastStatus: 500 })).toBe("ask"); // a passing fault keeps trying
  });
});
