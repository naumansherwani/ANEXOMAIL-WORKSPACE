import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

import { countLine, filterColleagues, initialsOf, readColleagues } from "./colleague-list-pure";

const U = "11111111-2222-3333-4444-555555555555";
describe("colleague list (his 24 Dec 2026 07:39 word, the last task)", () => {
  test("reads the door answer strictly", () => {
    const l = readColleagues({ ok: true, people: [{ user_id: U, name: " Ali Khan ", designation: "Head of Sales", version: 3, photo: true }, { user_id: "x", name: "bad" }, null] });
    expect(l).toEqual([{ user_id: U, name: "Ali Khan", designation: "Head of Sales", version: 3, photo: true }]);
    expect(readColleagues({ why: "bad_input" })).toEqual([]);
    expect(readColleagues(null)).toEqual([]);
    expect(readColleagues({ people: [{ user_id: U, name: "", designation: "  ", version: -1, photo: "yes" }] })[0]).toEqual({ user_id: U, name: null, designation: null, version: 0, photo: false });
  });
  test("initials, search and the count line never invent anything", () => {
    expect(initialsOf("Ali Raza Khan")).toBe("AK");
    expect(initialsOf("Sara")).toBe("S");
    expect(initialsOf(null)).toBe("M");
    const l = readColleagues({ people: [{ user_id: U, name: "Ali", designation: "Sales", version: 1, photo: false }] });
    expect(filterColleagues(l, "sal").length).toBe(1);
    expect(filterColleagues(l, "zzz").length).toBe(0);
    expect(countLine(0, 0)).toBe("No colleagues yet.");
    expect(countLine(1, 1)).toBe("1 person");
    expect(countLine(2, 5)).toBe("2 of 5 people");
  });
  test("wired: the door, the kernel-checked picture and the Members page", () => {
    const c = readFileSync("src/components/app/org/ColleagueList.tsx", "utf8");
    expect(c).toContain('rpc("me.photo.team"');
    expect(c).toContain('loadPicture("small", c.user_id)');
    expect(c).not.toMatch(/mock|sample|lorem|fake/i);
    expect(readFileSync("src/routes/app.org.members.tsx", "utf8")).toContain("<ColleagueListSection />");
  });
});
