import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

import {
  BASIC_CALENDAR_HEADING,
  BASIC_CALENDAR_LINES,
  CAL_PRO_KEYS,
  CAL_PRO_PREVIEW,
  isPlanHeading,
  planHeading,
  planHeadingText,
} from "./calendar-plan-pure";
import { dashClockParts, dashClockTime, gmtOffsetWords } from "./dash-clock-pure";
import { bookingLinkCap, showCalendarRooms, showDashClock, showProCalendar, trustedDeviceLimit } from "./plan-surface";
import { WORKSPACE_PLANS } from "./plans";
import { trustedDeviceLine } from "./trusted-devices-pure";

const read = (p: string) => readFileSync(p, "utf8");
const TECH = /\b(rust|sql|rpc|webtransport|endpoint|server refuses|kernel|trigger)\b/i;

describe("calendar split (his 16 Dec 2026 07:29 word)", () => {
  test("the four Pro tools each have ONE crisp line, plain words", () => {
    expect([...CAL_PRO_KEYS]).toEqual(["availability", "load", "files", "aim"]);
    for (const k of CAL_PRO_KEYS) {
      const p = CAL_PRO_PREVIEW[k];
      expect(p.line.length).toBeGreaterThan(40);
      expect(p.line.length).toBeLessThan(120);
      expect(p.line.split(". ").length).toBe(1); // one sentence
      expect(TECH.test(p.line + p.title)).toBe(false);
      expect(/upgrade/i.test(p.line)).toBe(false); // never the boring upgrade words
    }
  });
  test("Basic sees the four locked; Pro and above use them", () => {
    expect(showProCalendar("basic", null, "business")).toBe(false);
    for (const p of ["pro", "business", "business_pro", "business_max"]) expect(showProCalendar(p, null, "business")).toBe(true);
  });
  test("rooms: not Basic, not Pro; Business and above", () => {
    expect(showCalendarRooms("basic", null, "business")).toBe(false);
    expect(showCalendarRooms("pro", null, "business")).toBe(false);
    for (const p of ["business", "business_pro", "business_max"]) expect(showCalendarRooms(p, null, "business")).toBe(true);
  });
  test("booking links: Basic 1, Pro 2, Business 20, above no cap", () => {
    expect(bookingLinkCap("basic")).toBe(1);
    expect(bookingLinkCap("pro")).toBe(2);
    expect(bookingLinkCap("business")).toBe(20);
    expect(bookingLinkCap("business_pro")).toBe(50);
    expect(bookingLinkCap("business_premium")).toBeNull();
    expect(bookingLinkCap("business_max")).toBeNull();
  });
  test("the screens are wired (his 17 Dec 2026 word, strict tier isolation): Avail., Load, files and aim are NOT shown on Basic; rooms behind the plan", () => {
    const cal = read("src/routes/app.calendar.tsx");
    expect(cal).not.toContain("<ProLockButton");
    expect(cal).toContain("!proCal ? null : (");
    expect(cal).toContain("const proCal = useProCalendar()");
    const classic = read("src/components/app/calendar/CalendarClassic.tsx");
    expect((classic.match(/<ProLockButton/g) || []).length).toBe(0);
    expect((classic.match(/!proCal \? null : \(/g) || []).length).toBe(2);
    const det = read("src/components/app/calendar/EventDetail.tsx");
    expect(det).not.toContain("<ProLockSection");
    expect(det).toContain("{proCal ? <EventFiles eventId={event.id} /> : null}");
    expect(read("src/components/app/calendar/EventRoom.tsx")).toContain("useCalendarRooms()");
    expect(read("src/components/app/calendar/RoomsSettings.tsx")).toContain("useCalendarRooms()");
    // the calendar clock is untouched
    expect(cal).toContain("<LiveClock />");
  });
});

describe("Basic plan card: Calendar heading and bullets", () => {
  const basic = WORKSPACE_PLANS.find((p) => p.id === "basic")!;
  const pro = WORKSPACE_PLANS.find((p) => p.id === "pro")!;
  test("heading then every calendar line, in order", () => {
    const i = basic.features.indexOf(planHeading(BASIC_CALENDAR_HEADING));
    expect(i).toBeGreaterThan(0);
    expect(basic.features.slice(i + 1, i + 1 + BASIC_CALENDAR_LINES.length)).toEqual([...BASIC_CALENDAR_LINES]);
    expect(isPlanHeading(basic.features[i])).toBe(true);
    expect(planHeadingText(basic.features[i])).toBe("Calendar");
  });
  test("no room, no Pro tool on the Basic card; one booking link", () => {
    const text = BASIC_CALENDAR_LINES.join(" | ");
    expect(/room/i.test(text)).toBe(false);
    expect(/availability|load|files on|aim|overlap|meeting cost|focus/i.test(text)).toBe(false);
    expect(BASIC_CALENDAR_LINES).toContain("1 public booking link");
    expect(TECH.test(text)).toBe(false);
  });
  test("Pro card says 2 public booking links, never 3", () => {
    expect(pro.features).toContain("2 public booking links");
    expect(pro.features.join("|")).not.toContain("3 public booking links");
    expect(read("src/routes/plans.tsx")).toMatch(/label: "Public booking links",\s*basic: "1",\s*pro: "2",/);
  });
  test("the list renders a heading as a heading, not a tick", () => {
    const src = read("src/components/site/PlanFeatureList.tsx");
    expect(src).toContain("isPlanHeading(f)");
    expect(src).toContain("data-plan-heading");
  });
});

describe("dashboard clock (demo v3)", () => {
  test("hour and minute only, AM or PM; never seconds", () => {
    expect(dashClockTime(7, 6, true)).toEqual({ time: "7:06", period: "AM" });
    expect(dashClockTime(0, 5, true)).toEqual({ time: "12:05", period: "AM" });
    expect(dashClockTime(19, 30, true)).toEqual({ time: "7:30", period: "PM" });
    expect(dashClockTime(7, 6, false)).toEqual({ time: "07:06", period: "" });
    const p = dashClockParts(new Date(2026, 11, 16, 7, 6, 41), true, "Karachi");
    expect(p.time).toBe("7:06");
    expect(p.time.split(":").length).toBe(2);
    expect(p.zone.startsWith("Karachi · GMT")).toBe(true);
  });
  test("offset words", () => {
    expect(gmtOffsetWords(300)).toBe("GMT+5");
    expect(gmtOffsetWords(-210)).toBe("GMT-3:30");
    expect(gmtOffsetWords(0)).toBe("GMT");
  });
  test("only the Basic look gets it; it stands where New email was; no seconds and no tick line in the component", () => {
    expect(showDashClock("basic")).toBe(true);
    for (const p of ["pro", "business", "business_pro", "business_max", null]) expect(showDashClock(p)).toBe(false);
    const g = read("src/components/app/dashboard/Greeting.tsx");
    expect(g).toContain("wearsBasicProSkin(billed, copyName) && showDashClock(billed) ? (");
    expect(g).toContain("<DashClock />");
    const c = read("src/components/app/dashboard/DashClock.tsx");
    expect(/getSeconds|seconds: true|ticks/.test(c)).toBe(false);
    expect(c).toContain("bg-red-500");
  });
});

describe("trusted devices line (O-68)", () => {
  test("limits come from the plan card", () => {
    expect(trustedDeviceLimit("basic")).toBe(2);
    expect(trustedDeviceLimit("pro")).toBe(4);
    expect(trustedDeviceLimit("business")).toBe(10);
    expect(trustedDeviceLimit("business_pro")).toBe(50);
    expect(trustedDeviceLimit("business_max")).toBeNull();
    expect(trustedDeviceLimit("business_premium")).toBeNull();
  });
  test("words", () => {
    expect(trustedDeviceLine(1, 2, "Basic")).toEqual({ count: "1 of 2 trusted devices", note: "Your Basic plan keeps up to 2 trusted devices.", over: false, ratio: 0.5 });
    expect(trustedDeviceLine(2, 2, "Basic")!.note).toContain("To add another, revoke one first.");
    const over = trustedDeviceLine(3, 2, "Basic")!;
    expect(over.over).toBe(true);
    expect(over.ratio).toBe(1);
    expect(over.note).toContain("Revoke a device you no longer use.");
    expect(trustedDeviceLine(1, null, "Business Max")).toBeNull();
    expect(trustedDeviceLine(Number.NaN, 2, "Basic")).toBeNull();
  });
  test("mounted in the Devices section", () => {
    expect(read("src/routes/app.account.tsx")).toContain("<TrustedDevicesLine devices={visibleSessions.length}");
  });
});
