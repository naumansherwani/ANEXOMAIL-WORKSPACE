/* His 29 Dec 2026 07:19 and 07:39 PKT words: every company package demo is matched with its package card word by word before a commit. */
import { describe, expect, it } from "bun:test";
import { readFileSync } from "node:fs";
import { BEFORE, changes, written } from "../../docs/cursor-work/server/card-changes";

const read = (f: string) => readFileSync(new URL(`../../docs/claude/awam-demo/${f}`, import.meta.url), "utf8");
const BUSINESS = read("AWAM-BUSINESS-PRO-LIVING-PAGES-DEMO-V2-29DEC.html");
const PREMIUM = read("AWAM-BUSINESS-PREMIUM-LIVING-PAGES-DEMO-V1-29DEC.html");
const MAX = read("AWAM-BUSINESS-MAX-GROUP-DEMO-V5-29DEC.html");
type List = [string, [string, string][]][];
const listOf = (demo: string) => JSON.parse(/^const LIST=(\[.*\]);$/m.exec(demo)![1]!) as List;
/** The demos stay as he approved them: they equal the cards of 29 Dec word for word. */
const card = (id: string): string[] => BEFORE.cards[id]!.filter((f) => !f.startsWith("#")).map((f) => f.replace(/^~ /, ""));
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

describe("the cards of today are the approved demo cards plus his 30 Dec 2026 words, and nothing else", () => {
  it("every line that left or came is written in CARD-CHANGES-30DEC.json", () => {
    const { cards, price } = written();
    expect(changes()).toEqual({ cards, price });
  });
});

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

describe("Business Max demo V5 keeps the original dashboard and carries the card", () => {
  const from = MAX.indexOf("const dash=()=>{");
  const dash = MAX.slice(from, MAX.indexOf("PAGE.dash=", from));
  it("every card line is in the demo, word for word, in the same order, and opens a screen", () => {
    const list = JSON.parse(/const MAXCARD=(\[\[.*?\]\]);/s.exec(MAX)![1]!) as [string, string][];
    expect(list.map((x) => x[0])).toEqual(card("business_max"));
    expect(list.filter((x) => x[1] === "soon").length).toBe(1); // ANEXOChat
  });
  it("the original front comes first, in the order of the live page, and the world after it", () => {
    const order = ["Your day", "Meetings, mail waiting for you and work due, on one line", "NOW", "Unread", "Assigned to me", "Meetings today", 'id="world"', "Unlimited users", "Email analytics", "Recent activity", "Quick actions", "Upcoming"].map((w) => dash.indexOf(w));
    expect(order.every((x) => x > 0)).toBe(true);
    expect([...order].sort((a, b) => a - b)).toEqual(order);
  });
  it("no New mail on the dashboard and no lock sign", () => {
    expect(/New e?mail/i.test(dash)).toBe(false);
    expect(/🔒|🔐|padlock/i.test(dash)).toBe(false);
  });
  it("the lights are the original ones of the live site, rule by rule", () => {
    const skin = readFileSync(new URL("./max-skin-pure.ts", import.meta.url), "utf8");
    for (const w of ["@keyframes axmx-run{from{background-position:-56% 0,0 0}to{background-position:156% 0,0 0}}", "animation:axmx-run 5s linear infinite", "animation:axmx-run 9s linear infinite", "animation:axmx-rail 4s ease-in-out infinite alternate", "@keyframes axmx-pulse{0%{box-shadow:0 0 0 0 rgba(95,168,255,.4)}", "linear-gradient(90deg,transparent,#9CCBFF 50%,transparent) 0 0/36% 100% no-repeat", "linear-gradient(90deg,transparent,#FFE2B5 50%,transparent) 0 0/22% 100% no-repeat"]) {
      expect([w, skin.includes(w)]).toEqual([w, true]);
      expect([w, MAX.includes(w)]).toEqual([w, true]);
    }
  });
  it("his lines V5-1 to V5-13 stand in the law", () => {
    const law = readFileSync(new URL("../../docs/claude/AWAM-BUSINESS-PRO-DEMO-LAW-29DEC.md", import.meta.url), "utf8");
    for (let i = 1; i <= 13; i++) expect(law).toContain(`- V5-${i} `);
    for (const w of ["scope:", "yes5:", "look5:", "Only you"]) expect([w, MAX.includes(w)]).toEqual([w, true]);
  });
});
