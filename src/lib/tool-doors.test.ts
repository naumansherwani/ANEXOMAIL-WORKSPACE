import { describe, expect, test } from "bun:test";
import { cash, list, monthWords, num, plain, str } from "./tool-doors";

// src/lib/tool-doors.ts: one way of writing money, months and database words on every tool page
describe("tool-doors.ts", () => {
  test("money: pounds with commas, pence only when there are pence, a missing amount says so", () => {
    expect(cash(210000, "GBP")).toBe("£210,000");
    expect(cash(12.5, "GBP")).toBe("£12.50");
    expect(cash(null, "GBP")).toBe("Not available");
    expect(cash("", "GBP")).toBe("Not available");
  });
  test("months as a person says them", () => {
    const now = new Date(2026, 11, 29);
    expect(monthWords("2026-12", now)).toBe("This month");
    expect(monthWords("2027-01", now)).toBe("Next month");
    expect(monthWords("2026-03", now)).toBe("March");
    expect(monthWords("2027-03", now)).toBe("March 2027");
    expect(monthWords("bad", now)).toBe("");
  });
  test("database words become plain words and odd values never reach the screen", () => {
    expect(plain("no_answer")).toBe("No answer");
    expect(plain(null)).toBe("");
    expect(str({ a: 1 })).toBe("");
    expect(num("x")).toBeNull();
    expect(list([{ a: 1 }, null, 3])).toEqual([{ a: 1 }]);
  });
});
