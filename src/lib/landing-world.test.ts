/** The approved landing look on the real site (his 31 Dec 2026 03:25 word): his words, the price cards with only live lines, the New Year, the signed line. */
import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

import { isNewYearDay, whereTheYearIs } from "../components/site/world/new-year";
import { SCENES } from "../components/site/world/scenes";
import { lightOfHour, startWorld } from "../components/site/world/world-engine";
import { ROUND, weatherAmount, weatherOfWeek } from "../components/site/world/weather";
import { TILT_STILL } from "./card-tilt";
import { moatGroups, PLAN_MOAT, rowIsLive } from "./plan-moat";
import { ALL_PLAN_CARDS } from "./plans";
import { changeOne, readablePart } from "./signed-line";

const read = (p: string) => readFileSync(new URL(`../${p}`, import.meta.url), "utf8");
const flat = (s: string) => s.replace(/<[^>]+>|\{" "\}/g, " ").replace(/\s+/g, " ");
const home = flat(read("routes/index.tsx"));
const plans = read("routes/plans.tsx");

describe("landing page", () => {
  test("carries his words word for word", () => {
    for (const w of [
      "Communication",
      "Without Blind Trust.",
      "A workspace built on cryptographic certainty.",
      "Private business email, people, calendar and collaboration — unified in one powerful, browser-native environment.",
      "Post-Quantum Ready",
      "Device-Verified",
      "Cryptographically Verified",
      "YOUR BUSINESS. YOUR IDENTITY. YOUR CONTROL.",
    ])
      expect(home).toContain(w);
  });
  test("the look never reaches the workspace: every rule begins with its own name", () => {
    for (const [f, own] of [
      ["components/site/world/world.css", /^\.aw/],
      ["components/site/price/price-cards.css", /^\.ax-(pc|pcs|cap|price-head)/],
    ] as const) {
      const css = read(f).replace(/\/\*[\s\S]*?\*\//g, "").replace(/@media[^{]*\{/g, "");
      for (const m of css.matchAll(/(?:^|[}\n])\s*([.#a-z:][^{};]*)\{/g)) {
        for (const s of m[1]!.split(/,(?![^(]*\))/)) expect(s.trim()).toMatch(own);
      }
    }
  });
  test("a browser without graphics keeps the page: the scene gives up quietly", () => {
    const none = { getContext: () => null } as unknown as HTMLCanvasElement;
    expect(startWorld({ root: {} as HTMLElement, gl: none, fx: none, stops: SCENES.home, still: false, quality: 1, year: false, onReady: () => {} } as never)).toBeNull();
  });
  test("the picture never goes black when a slow computer gets a lighter one", () => {
    expect(read("components/site/world/world-engine.ts")).toMatch(/Q \* 0\.78\);[^}]*size\(\);\s*draw\(/);
  });
  test("the light follows the visitor's own hour", () => {
    expect([3, 7, 12, 18, 22].map(lightOfHour)).toEqual(["night", "morn", "noon", "eve", "night"]);
  });
});

describe("New Year", () => {
  test("only the whole of 1 January", () => {
    expect(isNewYearDay(new Date(2026, 11, 31, 23, 59, 59))).toBe(false);
    expect(isNewYearDay(new Date(2027, 0, 1, 0, 0, 0))).toBe(true);
    expect(isNewYearDay(new Date(2027, 0, 1, 23, 59, 59))).toBe(true);
    expect(isNewYearDay(new Date(2027, 0, 2, 0, 0, 0))).toBe(false);
  });
  test("names the country the year has reached", () => {
    expect(whereTheYearIs(2027, Date.parse("2027-01-01T00:05:00+05:00"))).toContain("Pakistan");
  });
});

describe("price cards", () => {
  test("a line that waits for its live look is never drawn, and no card is crowded", () => {
    for (const p of ALL_PLAN_CARDS) {
      const drawn = moatGroups(p.id).flatMap((g) => g.lines);
      expect(drawn.length).toBeGreaterThan(0);
      expect(drawn.length).toBeLessThanOrEqual(10);
      for (const l of PLAN_MOAT[p.id]!.filter((x) => x.waits)) expect(drawn).not.toContain(l.text);
      expect(drawn.join(" ")).not.toMatch(/anexochat|coming soon|single sign/i);
    }
  });
  test("a matrix row that only waits is not shown; a mixed row keeps its true words", () => {
    expect(rowIsLive(["—", "Coming soon", "Coming soon"])).toBe(false);
    expect(rowIsLive(["—", "Included", "Coming soon"])).toBe(true);
  });
  test("checkout, billing period and policy link are the same parts as before, on both pages", () => {
    for (const s of [read("routes/index.tsx"), plans])
      for (const w of ["<PlanCheckoutButton planId={p.id}", "<MaxRhythmCheckout", "<MaxRhythmSelect", "<PolicyGuidanceLink", "ALL_PLAN_CARDS.map("]) expect(s).toContain(w);
  });
  test("the price page opens with his three lines", () => {
    for (const w of ["RUN YOUR ENTIRE COMPANY INSIDE.", "NEVER PAY PER SEAT.", "zero-hostage data exit."]) expect(plans).toContain(w);
  });
  test("a price card leans; a card with a form or a live scene stays still", () => {
    expect(TILT_STILL).toContain("canvas:not([data-still-scene])");
    expect(TILT_STILL).toContain("input");
  });
});

describe("the signed line", () => {
  test("one changed letter is always another letter", () => {
    for (const t of ['"updated_at":"2026-12-31T00:07:17Z"', "7", "abc", "3"]) {
      expect(changeOne(t)).not.toBe(t);
      expect(changeOne(t).length).toBe(t.length);
    }
  });
  test("the readable part is a true piece of the answer", () => {
    const b = '{"a":1,"updated_at":"2026-12-31T00:00:00Z","z":2}';
    const [x, y] = readablePart(b);
    expect(b.slice(x, y)).toBe('"updated_at":"2026-12-31T00:00:00Z"');
  });
});

describe("the weather of the valley (his 31 Dec 2026 04:15 and 04:23 words)", () => {
  test("a round is seventy seconds: clear, comes, stays, goes, without a jump", () => {
    expect(ROUND.clear + ROUND.come + ROUND.stay + ROUND.go).toBe(70);
    expect([0, 29.9, 70, 95].map(weatherAmount)).toEqual([0, 0, 0, 0]);
    expect(weatherAmount(45)).toBe(1);
    for (let s = 0; s < 140; s += 0.1) expect(Math.abs(weatherAmount(s + 0.1) - weatherAmount(s))).toBeLessThan(0.02);
  });
  test("one weather for each week from Monday to Sunday, in turn", () => {
    expect(weatherOfWeek(new Date(2026, 11, 28))).toBe("mist");
    expect(weatherOfWeek(new Date(2027, 0, 3, 23, 59))).toBe("mist");
    expect(weatherOfWeek(new Date(2027, 0, 4))).toBe("cloud");
    expect(weatherOfWeek(new Date(2027, 0, 11))).toBe("beams");
    expect(weatherOfWeek(new Date(2027, 0, 18))).toBe("mist");
  });
  test("snow only at night and on New Year's Day, nothing on the words, nothing for a still picture", () => {
    const e = read("components/site/world/world-engine.ts");
    expect(e).toContain("max(step(.9,nt),N)");
    expect(e).toContain("RM ? 0 : weatherAmount(T - T0)");
    expect(e).toContain("smoothstep(.24,.60,e.x)");
  });
});
