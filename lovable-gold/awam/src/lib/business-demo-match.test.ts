/* His 29 Dec 2026 07:19 PKT word: the Business and Business Pro demo is matched with the package cards word by word. */
import { describe, expect, it } from "bun:test";
import { readFileSync } from "node:fs";
import { ALL_PLAN_CARDS, type PlanCard } from "./plans";

const DEMO = readFileSync(
  new URL("../../docs/claude/anexomail-command-center/admin-desk/demo/AWAM-BUSINESS-PRO-LIVING-PAGES-DEMO-V1-29DEC.html", import.meta.url),
  "utf8",
);
const list = JSON.parse(/^const LIST=(\[.*\]);$/m.exec(DEMO)![1]!) as [string, [string, string][]][];
const card = (id: string): string[] =>
  (ALL_PLAN_CARDS as readonly PlanCard[])
    .find((c) => c.id === id)!
    .features.filter((f) => !f.startsWith("#"))
    .map((f) => f.replace(/^~ /, ""));
/** screen "area/part" -> packages that open it ("bp" both, "p" Business Pro only) */
const screens = new Map<string, string>();
for (const area of DEMO.slice(DEMO.indexOf("const NAV="), DEMO.indexOf("let pk=")).split(/\n?\['(?=[a-z]+','[^']+','#)/).slice(1)) {
  const key = /^([a-z]+)/.exec(area)![1]!;
  for (const m of area.matchAll(/\['([a-z]+)','[^']+','(bp|p)'\]/g)) screens.set(`${key}/${m[1]}`, m[2]!);
}

describe("Business and Business Pro demo equals the package cards", () => {
  it.each([
    ["business", 0],
    ["business_pro", 1],
    ["basic", 2],
    ["pro", 3],
  ] as const)("%s: every card line is in the demo, word for word, in the same order", (id, i) => {
    expect(list[i]![1].map((x) => x[0])).toEqual(card(id));
  });
  it("every line has its own screen, and a Business line never needs a Business Pro screen", () => {
    expect(screens.size).toBeGreaterThan(40);
    for (const [name, lines] of list)
      for (const [line, at] of lines) {
        if (!at) continue; // ANEXOChat lines say Coming soon in the demo
        expect([line, screens.has(at)]).toEqual([line, true]);
        if (name !== "Business Pro") expect([line, screens.get(at)]).toEqual([line, "bp"]);
      }
  });
  it("the limits are the card limits and there is no lock sign", () => {
    for (const w of ["seat:[42,60]", "[0.9,1.5,'TB']", "[1.1,3,'TB']", "file:'45MB'", "stage:5,form:3,task:200", "seat:[318,570]", "[4.6,10,'TB']", "[12.4,28.5,'TB']", "file:'60MB'", "pipe:3", "task:5000"])
      expect([w, DEMO.includes(w)]).toEqual([w, true]);
    expect(/🔒|🔐|\bLocked\b|padlock/i.test(DEMO)).toBe(false);
  });
});
