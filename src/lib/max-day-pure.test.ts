import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

import { VERIFIED_PREFIXES } from "./answer-verify";
import { crestSize, crestTitle, daySentence, domainWords, dots, hourLabels, joinedScript, LINE_RULES, linePos, localHour, meetingBars, type MaxDay } from "./max-day-pure";

const read = (p: string) => readFileSync(p, "utf8");
const day = { tz: "Asia/Karachi", date: "2026-12-24", from: "2026-12-23T19:00:00Z", to: "2026-12-24T19:00:00Z", refresh_seconds: 60, ...LINE_RULES };
const empty: MaxDay = {
  ok: true,
  as_of: day.from,
  company: { title: "Acme Corp", source: "name", domain: "acme.com", domain_state: "verified" },
  day,
  meetings: { total: 0, items: [], unreadable: 0 },
  mail: { total: 0, today: 0, older: 0, items: [] },
  work: { total: 0, today: 0, late: 0, items: [] },
};

describe("the company's own name (demo v2)", () => {
  test("whatever the company wrote stands there, ANEXOMAIL never does", () => {
    expect(crestTitle("Acme Corp", "acme.com")).toBe("Acme Corp");
    expect(crestTitle("  Sherwani   Holdings International ", null)).toBe("Sherwani Holdings International");
    expect(crestTitle("ANEXOMAIL Workspace", "zenith.io")).toBe("zenith");
    expect(crestTitle("", "www.zenith.co.uk")).toBe("zenith");
    expect(crestTitle(null, "anexomail.com")).toBe("Your company");
    expect(crestTitle(undefined, undefined)).toBe("Your company");
  });
  test("long names get smaller letters and are never cut", () => {
    expect([crestSize("Zenith"), crestSize("Acme Corp"), crestSize("Business Max Test"), crestSize("Sherwani Holdings International"), crestSize("a".repeat(60))]).toEqual(["s", "s", "m", "l", "x"]);
  });
  test("joined scripts keep their letters together", () => {
    expect(joinedScript("شرکت")).toBe(true);
    expect(joinedScript("Café Zürich")).toBe(false);
  });
  test("the domain line", () => {
    expect(domainWords(empty.company, null)).toBe("acme.com");
    expect(domainWords(null, "typed.com")).toBe("typed.com");
    expect(domainWords({ ...empty.company, domain: null }, "typed.com")).toBe("Domain not connected yet");
    expect(domainWords(null, "x.anexomail.com")).toBe("Domain not connected yet");
  });
});

describe("the line of the day", () => {
  test("hours stand where the demo put them", () => {
    expect(linePos(6)).toBe(0);
    expect(linePos(15)).toBe(50);
    expect(linePos(24)).toBe(100);
    expect(linePos(2)).toBe(0);
    expect(hourLabels(LINE_RULES, true).map((l) => l.text)).toEqual(["6 AM", "9 AM", "12 PM", "3 PM", "6 PM", "9 PM", "12 AM"]);
    expect(hourLabels(LINE_RULES, false).at(-1)?.text).toBe("00:00");
    expect(hourLabels(LINE_RULES, true).filter((l) => l.edge).length).toBe(2);
  });
  test("the hour is the person's own hour", () => {
    expect(localHour(new Date("2026-12-24T10:30:00Z"), "Asia/Karachi")).toBe(15.5);
    expect(localHour(new Date("2026-07-01T10:30:00Z"), "Europe/London")).toBe(11.5);
    expect(Number.isFinite(localHour(new Date(), "Mars/Olympus"))).toBe(true);
  });
  test("a meeting is a bar as long as the meeting", () => {
    const [b] = meetingBars([{ id: "a", title: "x", from: "2026-12-24T07:00:00Z", to: "2026-12-24T10:00:00Z" }], day); // 12 to 15 in Karachi
    expect(b?.left).toBeCloseTo(33.33, 1);
    expect(b?.width).toBeCloseTo(16.67, 1);
    const over = meetingBars([{ id: "n", title: "night", from: "2026-12-24T18:00:00Z", to: "2026-12-24T21:00:00Z" }], day)[0]!;
    expect(over.left + over.width).toBeCloseTo(100, 5);
    expect(meetingBars([{ id: "d", title: "all", all_day: true, from: day.from, to: day.to }], day)[0]?.width).toBe(100);
    expect(meetingBars([{ id: "t", title: "tomorrow", from: day.to, to: "2026-12-24T20:00:00Z" }, { id: "b", title: "bad" }], day)).toEqual([]);
    const late = meetingBars([{ id: "l", title: "short", from: "2026-12-24T18:59:00Z", to: "2026-12-24T19:00:00Z" }], day)[0]!;
    expect(late.left + late.width).toBeLessThanOrEqual(100);
  });
  test("moments close together become one dot that says how many", () => {
    const at = (m: number) => new Date(Date.parse("2026-12-24T07:00:00Z") + m * 60_000).toISOString();
    const d = dots([{ id: "b", title: "B", at: at(5) }, { id: "a", title: "A", at: at(0) }, { id: "c", title: "C", at: at(240) }, { id: "x", title: "no time" }], day);
    expect(d.map((x) => x.titles)).toEqual([["A", "B"], ["C"]]);
  });
  test("the sentence is honest and natural", () => {
    expect(daySentence(empty)).toContain("Nothing on your line today");
    expect(daySentence({ ...empty, mail: { total: 1, today: 1, older: 0, items: [] } })).toBe("");
    expect(daySentence({ ...empty, mail: { total: 3, today: 1, older: 2, items: [] }, work: { total: 1, today: 0, late: 1, items: [] } })).toBe(
      "2 mails from earlier days are still waiting for your reply. 1 task is past its date.",
    );
  });
});

describe("wiring", () => {
  test("Business Max only, one signed question, the approved clock untouched", () => {
    const g = read("src/components/app/dashboard/Greeting.tsx");
    expect(g.indexOf("<MaxDashTop")).toBeGreaterThan(g.indexOf("if (maxLine) {"));
    expect(g).toContain("clock={<MaxDashClock />}");
    expect(g).toContain("const maxLine = isMaxSkin(billed) && showMaxDashClock(billed);");
    expect(read("src/lib/max-day.ts")).toContain('rpc<MaxDay>("dashboard.max.day", { tz })');
    expect(VERIFIED_PREFIXES.some((p) => "dashboard.max.day".startsWith(p))).toBe(true);
    const p = read("src/components/app/dashboard/Panels.tsx");
    expect(p).toContain("useMaxDay(enabled && isMax)");
    for (const w of ['t("Waiting")', 't("Sent today")']) expect(p).toContain(w); // every other package keeps its cards
    expect(read("src/lib/live-core.ts")).toContain('calendar: [["calendar"], ["dashboard"]]');
  });
  test("the engine and the installer carry the door", () => {
    expect(read("server/rust/maxday_core.rs")).toContain('["dashboard.max.day"]');
    const i = read("docs/cursor-work/server/rust-engine-install.sh");
    expect(i).toMatch(/ALL_MODULES="[^"]*\bmaxday\b/);
    expect(i).toContain('"maxday": {"public": False');
  });
  test("no backend word and no made-up number on the screen", () => {
    const s = read("src/components/app/dashboard/MaxDashTop.tsx").replace(/\/\*[\s\S]*?\*\//g, "");
    expect(s).not.toMatch(/WebTransport|kernel|signed|database|ANEXOMAIL/);
    expect(s).toContain("value === null ? null");
  });
});

test("the NOW line ends above the hour labels with a soft light, its place across the track unchanged (his 24 Dec 2026 06:36 word)", () => {
  const f = readFileSync("src/components/app/dashboard/MaxDashTop.tsx", "utf8");
  expect(f).toContain('className="absolute top-0 bottom-[22px] w-0.5"');
  expect(f).toContain("left: `calc(${at}% - 1px)`");
  expect(f).toContain('data-mark="now-glow"');
  expect(f).not.toContain('className="absolute inset-y-0 w-0.5"');
});

test("every hour word sits exactly under its hour point, inside an inner margin (his 24 Dec 2026 06:43 word)", () => {
  const f = readFileSync("src/components/app/dashboard/MaxDashTop.tsx", "utf8");
  expect(f).toContain('className="absolute inset-y-0 left-[26px] right-[26px]"');
  expect(f).toContain("style={{ left: `${l.pos}%` }}");
  expect(f).not.toContain("Math.min(97, Math.max(3, l.pos))");
  expect(f).toContain('data-mark="now-glow"');
});

