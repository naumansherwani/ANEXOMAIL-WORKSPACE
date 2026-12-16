/** Calendar counts by package (his 17 Dec 2026 01:33 word, table APPROVED): booking links Business 20, Business Pro 50; rooms Business 10,
 *  Business Pro 50; unlimited ONLY on Business Premium and Business Max. SQL E248 enforces; these tests keep the screen and the card equal to it. */
import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { bookingLinkCap, roomCap } from "./plan-surface";
import { CALENDAR_COUNT_LINES, WORKSPACE_PLANS } from "./plans";
import { roomCountLine, roomError, roomLimit } from "./rooms";

describe("E248 calendar counts", () => {
  test("booking links: Business 20, Business Pro 50, unlimited only Premium and Max", () => {
    expect(bookingLinkCap("business")).toBe(20);
    expect(bookingLinkCap("business_pro")).toBe(50);
    expect(bookingLinkCap("business_premium")).toBeNull();
    expect(bookingLinkCap("business_max")).toBeNull();
    expect(bookingLinkCap("basic")).toBe(1);
  });
  test("rooms: Business 10, Business Pro 50, unlimited only Premium and Max, Basic and Pro none", () => {
    expect(roomCap("business")).toBe(10);
    expect(roomCap("business_pro")).toBe(50);
    expect(roomCap("business_premium")).toBeNull();
    expect(roomCap("business_max")).toBeNull();
    expect(roomCap("basic")).toBe(0);
    expect(roomCap("pro")).toBe(0);
  });
  test("the screen follows the server number; no number = no line and no limit", () => {
    expect(roomLimit(10)).toBe(10);
    expect(roomLimit(null)).toBeNull();
    expect(roomCountLine(3, 10)).toBe("3 of 10 meeting rooms");
    expect(roomCountLine(3, null)).toBeNull();
    expect(roomError({ code: "too_many" }, 10)).toBe("Your plan holds up to 10 meeting rooms. Archive a room to add a new one.");
  });
  test("the cards say the same numbers, and never name another package on a working screen", () => {
    const card = (id: string) => (WORKSPACE_PLANS.find((p) => p.id === id)?.features ?? []).join("\n");
    expect(CALENDAR_COUNT_LINES.business).toContain("20 public booking links");
    expect(CALENDAR_COUNT_LINES.business).toContain("10 meeting rooms");
    expect(CALENDAR_COUNT_LINES.business_pro).toContain("50 public booking links");
    expect(CALENDAR_COUNT_LINES.business_pro).toContain("50 meeting rooms");
    expect(card("business")).toContain(CALENDAR_COUNT_LINES.business);
    expect(card("business_pro")).toContain(CALENDAR_COUNT_LINES.business_pro);
    expect(CALENDAR_COUNT_LINES.business_premium).toContain("Unlimited");
    const rs = readFileSync("src/components/app/calendar/RoomsSettings.tsx", "utf8");
    expect(rs).toContain("roomLimit(list.data?.cap)");
    expect(rs).not.toMatch(/Business Pro|Premium|upgrade/i);
  });
  test("the engine sends the company's own room number from E248", () => {
    const g = readFileSync("server/rust/rooms_glue.rs", "utf8");
    expect(g).toContain('crate::sb_rpc("calendar_room_cap248", json!({ "p_org": org }))');
  });
});
