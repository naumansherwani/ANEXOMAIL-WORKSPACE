import { expect, test } from "bun:test";

import { addLine, firstBroken, meetingHours, STEPS, type Line } from "./explore-story";

test("the record of the tour is a real chain: one changed letter, a missing line or a changed order shows itself", async () => {
  let c: Line[] = [];
  for (const s of STEPS) c = await addLine(c, s.line, "22:10:00");
  expect(await firstBroken(c)).toBe(-1);
  expect(await firstBroken(c.map((l, i) => (i === 2 ? { ...l, text: l.text.replace("Sara", "Sora") } : l)))).toBe(2);
  expect(await firstBroken(c.filter((_, i) => i !== 1))).toBe(1);
  expect(await firstBroken([c[1]!, c[0]!])).toBe(0);
  expect(await firstBroken([])).toBe(-1);
});

test("the meeting is one moment, each person reads it in his own hour, and it is always a Monday to come", () => {
  for (const d of ["2026-12-31T17:00:00Z", "2027-01-04T23:00:00Z", "2027-01-10T01:00:00Z"]) {
    const m = meetingHours(new Date(d), "Asia/Karachi");
    expect(m.theirs).toContain("Monday");
    expect(m.theirs).toContain("15:00");
    expect(m.yours).toContain("16:00");
    expect(m.when.getTime()).toBeGreaterThan(new Date(d).getTime());
  }
});
