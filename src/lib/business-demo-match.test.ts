/* His 29 Dec 2026 07:19 and 07:39 PKT words: every company package demo is matched with its package card word by word before a commit. */
import { describe, expect, it } from "bun:test";
import { readFileSync } from "node:fs";
import { ALL_PLAN_CARDS, type PlanCard } from "./plans";

const read = (f: string) => readFileSync(new URL(`../../docs/claude/awam-demo/${f}`, import.meta.url), "utf8");
const BUSINESS = read("AWAM-BUSINESS-PRO-LIVING-PAGES-DEMO-V2-29DEC.html");
const PREMIUM = read("AWAM-BUSINESS-PREMIUM-LIVING-PAGES-DEMO-V1-29DEC.html");
type List = [string, [string, string][]][];
const listOf = (demo: string) => JSON.parse(/^const LIST=(\[.*\]);$/m.exec(demo)![1]!) as List;
const card = (id: string): string[] =>
  (ALL_PLAN_CARDS as readonly PlanCard[])
    .find((c) => c.id === id)!
    .features.filter((f) => !f.startsWith("#"))
    .map((f) => f.replace(/^~ /, ""));
/** screen "area/part" -> packages that open it ("bp" both, "p" Business Pro only) */
const screensOf = (demo: string) => {
  const out = new Map<string, string>();
  const own = demo.indexOf("NAV.splice(0,NAV.length,"); // Premium has its own areas
  const nav = own > 0 ? demo.slice(own, demo.indexOf(";", own)) : demo.slice(demo.indexOf("const NAV="), demo.indexOf("let pk="));
  for (const area of nav.split(/\n?\['(?=[a-z]+','[^']+',(?:'#|TI))/).slice(1)) {
    const key = /^([a-z]+)/.exec(area)![1]!;
    for (const m of area.matchAll(/\['([a-z]+)','[^']+','(bp|p)'\]/g)) out.set(`${key}/${m[1]}`, m[2]!);
  }
  return out;
};
const list = listOf(BUSINESS);
const screens = screensOf(BUSINESS);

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
      expect([w, BUSINESS.includes(w)]).toEqual([w, true]);
  });
});

describe("Business Premium demo equals the package card", () => {
  const prem = listOf(PREMIUM);
  const open = screensOf(PREMIUM);
  it("every card line is in the demo, word for word, in the same order", () => {
    expect(prem.length).toBe(5);
    expect(prem[0]![1].map((x) => x[0])).toEqual(card("business_premium"));
    for (const [end, id] of [["Business Pro", "business_pro"], ["Business", "business"], ["Pro card", "pro"], ["Basic card", "basic"]] as const)
      expect(prem.find((x) => x[0].endsWith(`: ${end}`))![1].map((x) => x[0])).toEqual(card(id));
  });
  it("every line of Premium and of the packages inside it has a screen", () => {
    for (const [, lines] of prem)
      for (const [line, at] of lines) if (at) expect([line, open.has(at)]).toEqual([line, true]);
  });
  it("shows the card limits", () => {
    for (const w of ["7,000", "70,'TB'", "350,'TB'", "100MB"]) expect([w, PREMIUM.includes(w)]).toEqual([w, true]);
  });
});

describe("his mailbox and Compose words hold in all three packages", () => {
  it.each([
    ["Business", BUSINESS],
    ["Business Premium", PREMIUM],
  ])("%s: four mailbox layouts, no lock sign, Compose only inside the mailbox", (_n, demo) => {
    for (const w of ["is:unread, has:file", 'data-lay="1"', 'data-lay="2"', 'data-lay="3"', 'data-lay="4"', "Undo"])
      expect([w, demo.includes(w)]).toEqual([w, true]);
    expect(/🔒|🔐|\bLocked\b|padlock/i.test(demo)).toBe(false);
    expect(demo.includes('class="new" data-a="new"')).toBe(false);
    expect(/bt\('new','New mail'/.test(demo)).toBe(false);
    const box = demo.indexOf("the mailbox: folders, statement rows");
    for (const m of demo.matchAll(/data-a="new"/g)) expect(m.index!).toBeGreaterThan(box);
  });
});
