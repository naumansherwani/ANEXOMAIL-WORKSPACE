import { test, expect } from "bun:test";
import { readFileSync } from "fs";
import { dotOf, DOT_COLOURS } from "./desk_case_detail_pure";
// HIS LAW 8 Dec 2026: the coloured timeline dots stay, always, Hub colours, no green, never tied to Animations.
test("dots: blue person, grey system, amber waiting, no green", () => {
  expect(dotOf({ kind: "in_review", at: "2026-12-08T01:00:00Z", by: "Ayesha K." })).toBe("ok");
  expect(dotOf({ kind: "created", at: "2026-12-08T01:00:00Z", by: "System" })).toBe("sys");
  expect(dotOf({ kind: "queued", at: "2026-12-08T01:00:00Z", by: "System" })).toBe("warn");
  expect(dotOf({ kind: "returned", at: "2026-12-08T01:00:00Z", by: "Executive Command" })).toBe("warn");
  expect(Object.values(DOT_COLOURS)).toEqual(["#6FA6F2", "#8A93A6", "#e6c36a"]);
});
test("case page draws the dot on every event and never hides it", () => {
  const src = readFileSync(new URL("./DeskCaseDetail.tsx", import.meta.url), "utf8");
  expect(src).toContain('className="dcd-dot"');
  expect(src).toContain("DOT_COLOURS[dotOf(e)]");
  expect(src).not.toContain("prefers-reduced-motion");
});
