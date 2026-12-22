import { describe, expect, test } from "bun:test";
import { schedulePresets, toLocalInput } from "./schedule-presets";

describe("send-later presets of the Business Max compose", () => {
  test("night: later today, tomorrow and Monday, like the founder compose", () => {
    const now = new Date(2026, 11, 23, 1, 37); // Wed 23 Dec 01:37
    const p = schedulePresets(now);
    expect(p.map((x) => x.key)).toEqual(["later", "tonight", "tomorrow", "monday"]);
    expect(p[0].when).toBe("Today 04:40");
    expect(toLocalInput(p[2].at)).toBe("2026-12-24T09:00");
    expect(p[3].when).toBe("Mon 28 Dec, 09:00");
  });
  test("late evening: no later-today past midnight, no tonight once it is past", () => {
    const p = schedulePresets(new Date(2026, 11, 23, 22, 10));
    expect(p.map((x) => x.key)).toEqual(["tomorrow", "monday"]);
  });
  test("Sunday: Monday is tomorrow, shown once", () => {
    const p = schedulePresets(new Date(2026, 11, 27, 10, 0));
    expect(p.filter((x) => x.key === "monday").length).toBe(0);
    expect(p.some((x) => x.key === "tomorrow")).toBe(true);
  });
});

import { zoneLabel } from "./schedule-presets";
test("time zone label names the zone and its offset", () => {
  expect(zoneLabel(new Date("2026-12-23T00:00:00Z"), "Asia/Karachi")).toBe("Asia/Karachi (GMT+5)");
  expect(zoneLabel(new Date("2026-12-23T00:00:00Z"), "UTC")).toContain("UTC");
});
