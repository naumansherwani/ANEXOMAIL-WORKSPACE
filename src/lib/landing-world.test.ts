import { LIVE_WORDS, cleanLive } from "../components/site/sky/live-weather";
import { WX } from "../components/site/sky/dial";
import { REST_MS, sheetSize, startSnow } from "../components/site/sky/snow";
import { PLACES } from "./places";
import { AUTO_VIEW, VIEW_ROWS, cleanView } from "../components/site/sky/view-choice";
import { clockWords } from "../components/site/sky/SkyClock";
/** The approved landing look on the real site (his 31 Dec 2026 03:25 word): his words, the price cards with only live lines, the New Year, the signed line. */
import { FRAME, PLACE_JS, placeAt, stillScript } from "../components/site/world/place";
import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

import { isNewYearDay, yearIsNear, yearOnEarth } from "../components/site/world/new-year";
import * as earthTable from "../components/site/world/new-year-earth";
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
      ["components/site/sky/sky-clock.css", /^\.sk/],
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
  test("every country is found by itself, from the first to the last (his 31 Dec 2026 20:58 and 21:08 words)", () => {
    const at = (t: string) => yearOnEarth(Date.parse(t), earthTable);
    const { list, total } = earthTable.roundTheEarth(2027);
    expect(total).toBeGreaterThan(235);
    expect(list.length).toBeGreaterThan(35);
    expect(list.at(-1)!.reached).toBe(total);
    expect((list.at(-1)!.at - list[0]!.at) / 36e5).toBeGreaterThan(24);
    expect(at("2026-12-31T09:59:59Z")).toBeNull();
    expect(at("2026-12-31T10:00:00Z")).toMatchObject({ year: 2027, names: "Kiribati" });
    expect(at("2026-12-31T11:00:10Z")!.names).toContain("New Zealand");
    expect(at("2026-12-31T13:00:10Z")!.names).toContain("Australia (Sydney)");
    expect(at("2026-12-31T16:00:10Z")!.names).toContain("China");
    expect(at("2026-12-31T16:59:20Z")!.next).toMatch(/^Next: Indonesia, Thailand and \d+ more in 40 seconds\.$/);
    expect(at("2026-12-31T19:00:05Z")!.names).toMatch(/^Pakistan, /);
    expect(at("2027-01-01T00:00:05Z")!.names).toContain("United Kingdom");
    expect(at("2027-01-01T05:00:05Z")!.names).toContain("United States (New York)");
    expect(at("2027-01-01T11:30:00Z")).toMatchObject({ next: "" });
    expect(at("2027-01-01T13:00:00Z")).toBeNull();
    expect(at("2027-06-01T00:00:00Z")).toBeNull();
    // the visitor's own 2 January: gone
    const d = new Date(2027, 0, 2, 0, 0, 1).getTime();
    expect(yearOnEarth(d, earthTable)).toBeNull();
    expect(isNewYearDay(new Date(d))).toBe(false);
    expect(yearIsNear(Date.parse("2027-12-31T10:00:00Z"))).toBe(true);
    expect(at("2027-12-31T10:00:01Z")!.year).toBe(2028);
    expect(earthTable.countryOf("Asia/Karachi")).toBe("Pakistan");
    const w = read("components/site/world/AlpineWorld.tsx");
    expect(w).toContain("setPlaying(true), [turn]");
    expect(w).toContain("REST_MS");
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
    expect(e).toContain(": weatherAmount(T - T0)");
    expect(e).toContain("U.F, RM ? 0 : wf");
    expect(e).toContain("N = RM ? 0 : wx === \"auto\" ? Math.max(nIn, sw) : 1;");
    expect(e).toContain("smoothstep(.24,.60,e.x)");
  });
});

describe("mountains in view, the first picture, the train (his 31 Dec 2026 05:00 to 05:16 words)", () => {
  test("the text of the early script gives the very same place as the engine, at every size", () => {
    const js = new Function(`return (${PLACE_JS})`)() as (k: string, m: unknown, w: number, h: number, b: number) => number[];
    for (const k of ["W", "C", "M", "H"] as const)
      for (const [w, h] of [[390, 844], [820, 1180], [1024, 768], [1440, 900], [1536, 674], [1920, 1080], [2560, 1080]] as const)
        js(k, FRAME[k], w, h, 118).forEach((v, i) => expect(v).toBeCloseTo(placeAt(k, w, h, 118)[i]!, 6));
  });
  test("the wide picture always covers the screen and keeps its top, where the peaks are, in view on a laptop", () => {
    for (const [w, h] of [[1440, 900], [1536, 674], [1920, 1080]] as const) {
      const [x, y, pw, ph] = placeAt("W", w, h, 118);
      expect(x).toBeLessThanOrEqual(0);
      expect(x + pw).toBeGreaterThanOrEqual(w);
      expect(y + ph).toBeGreaterThanOrEqual(h);
      expect(y).toBeGreaterThan(-h * 0.02);
    }
  });
  test("the early script is quiet when something is missing, and fireworks end by themselves", () => {
    expect(stillScript("W", "own")).toContain("catch(x){}");
    expect(read("components/site/world/AlpineWorld.tsx")).toContain("playing ? SHOW_MS : REST_MS");
  });
});

describe("the clock and the view a visitor chooses (approved by his 31 Dec 2026 05:33 word)", () => {
  test("a damaged or strange stored value is the automatic one, never an error", () => {
    for (const v of [null, 7, "x", [], { light: "<b>", train: 9, snow: "yes", look: "constructor" }]) expect(cleanView(v)).toEqual(AUTO_VIEW);
    expect(AUTO_VIEW.fall).toBe("auto");
    expect(cleanView({ flakes: true }).fall).toBe("on");
    expect(cleanView({ fall: "off", weather: "snow" }).fall).toBe("off");
    expect(read("components/site/world/world-engine.ts")).toContain("sky.fall === \"off\"");
    expect(cleanView({ light: "night", train: "blue", snow: false, other: 1 })).toEqual({ ...AUTO_VIEW, light: "night", train: "blue", snow: false });
  });
  test("every option he named is there", () => {
    const all = VIEW_ROWS.flatMap((r) => [r.name, ...r.options.map((o) => o[1])]);
    for (const w of ["Six rings", "Day line", "A of light", "Light", "Now", "Morning", "Noon", "Evening", "Night", "Train", "Red", "Anexomail blue", "None", "Simple"]) expect(all).toContain(w);
  });
  test("12 and 24 hours at midnight, noon and evening", () => {
    const at = (h: number, t: "12" | "24") => { const w = clockWords(new Date(2026, 11, 31, h, 5), "Asia/Karachi", t); return `${w.text}${w.period}`; };
    expect([at(0, "12"), at(12, "12"), at(19, "12"), at(0, "24"), at(19, "24")]).toEqual(["12:05AM", "12:05PM", "7:05PM", "00:05", "19:05"]);
  });
  test("it wakes once a second, sleeps in a hidden tab and keeps snow off the digits", () => {
    const c = read("components/site/sky/SkyClock.tsx");
    expect(c).not.toContain("requestAnimationFrame");
    expect(c).toContain("if (!document.hidden) tick()");
    expect(read("components/site/sky/snow.ts")).toContain('clip("evenodd")');
    expect(read("components/site/world/world-engine.ts")).toContain("FADE_S = 0.9");
  });
});

describe("live weather and the melting snow (his 31 Dec 2026 05:45 word)", () => {
  test("only a whole, fresh and possible answer becomes weather", () => {
    const now = 1_800_000_000;
    const ok = { kind: "rain", degrees: 14, at: now - 60 };
    expect(cleanLive(ok, "Asia/Karachi", "Karachi", now)).toEqual({ ...ok, zone: "Asia/Karachi", city: "Karachi" } as never);
    for (const v of [null, 5, "rain", { ...ok, kind: null }, { ...ok, kind: "constructor" }, { ...ok, kind: "<b>" }, { ...ok, degrees: "14" }, { ...ok, degrees: 900 }, { ...ok, degrees: 1.5 }, { ...ok, at: now - 5 * 3600 }, { ...ok, at: now + 9999 }, { ...ok, at: NaN }])
      expect(cleanLive(v, "Asia/Karachi", "Karachi", now)).toBeNull();
    expect(Object.keys(LIVE_WORDS).sort()).toEqual(VIEW_ROWS.find((r) => r.key === "weather")!.options.map((o) => o[0]).filter((o) => o !== "auto").sort());
  });
  test("the engine knows exactly the places of the site, one for each time zone", () => {
    const seen = new Set<string>();
    const want = PLACES.filter((p) => !seen.has(p.iana) && seen.add(p.iana)).map((p) => [p.iana, p.lat, p.lon]);
    const rust = read("../server/rust/skyx_core.rs").matchAll(/^ {4}\("([^"]+)", (-?[\d.]+), (-?[\d.]+)\),$/gm);
    expect([...rust].map((m) => [m[1], Number(m[2]), Number(m[3])])).toEqual(want as never);
  });
  test("the browser never asks the weather service itself and sends only its time zone", () => {
    const c = read("components/site/sky/live-weather.ts");
    expect(c).toContain('rpc("sky.weather", { zone: place.iana })');
    expect(c).not.toMatch(/fetch\(|geolocation|https?:/);
    // his 31 Dec 06:01 word: the screen names no source of the weather, only "Anexomail Clock"
    expect(read("components/site/sky/SkyClock.tsx")).toContain("Anexomail Clock");
    expect(read("components/site/sky/SkyClock.tsx")).not.toMatch(/MET Norway|CC BY|api\.met/);
  });
  test("on a phone with its address bar the snow keeps its place and the digits are cut out of it (his 31 Dec 2026 19:45 photo)", () => {
    expect(sheetSize({ clientWidth: 360, clientHeight: 716 }, 360, 660)).toEqual({ W: 360, H: 716 });
    expect(sheetSize({ clientWidth: 0, clientHeight: 0 }, 800, 600)).toEqual({ W: 800, H: 600 });
    const c = read("components/site/sky/snow.ts");
    expect(c).toContain('querySelector?.(".sk-time")');
    expect(c).toContain("new ResizeObserver(onScroll)");
    expect(c.match(/clip\("evenodd"\)/g)!.length).toBe(2);
  });
  test("the snow stays on the clock, a touch on the time opens nothing, and the clock lives with every weather (his 31 Dec 2026 20:58 and 21:15 words)", () => {
    const c = read("components/site/sky/SkyClock.tsx");
    expect(c).toContain("list.unshift([face.current, 6.5])");
    // his 21:27 word: the logo, ANEXOMAIL and WORKSPACE carry snow, the logo itself is untouched; big and small flakes fall together
    expect(c).toContain('max === 2.7 ? "word" : ""');
    expect(read("components/site/BrandMark.tsx")).not.toContain("snow");
    expect(read("components/site/world/world-engine.ts")).not.toContain("big soft flakes");
    expect(c).toContain("<div ref={face}");
    expect(c.match(/setOpen\(\(v\) => !v\)/g)!.length).toBe(1);
    const css = read("components/site/sky/sky-clock.css");
    for (const k of Object.keys(LIVE_WORDS)) {
      expect(WX(k, false)).toContain("<path");
      expect(css).toContain(`[data-wx="${k}"]`);
    }
    expect(css).toContain("animation: none !important");
  });
  test("the snow waits fifteen seconds after the last touch, then comes back, and the page sleeps in between", () => {
    const g = globalThis as Record<string, unknown>;
    const keep = Object.fromEntries(["addEventListener", "removeEventListener", "requestAnimationFrame", "cancelAnimationFrame", "innerWidth", "innerHeight", "window", "devicePixelRatio"].map((k) => [k, g[k]]));
    const realNow = performance.now.bind(performance);
    let clock = 0;
    let frame: ((t: number) => void) | null = null;
    let timer: [() => void, number] | null = null;
    const on: Record<string, (e: unknown) => void> = {};
    const low: number[] = [];
    let path: number[] = [];
    const pen = new Proxy({}, { get: (_, k) => (k === "lineTo" ? (_x: number, y: number) => path.push(y) : k === "beginPath" ? () => (path = []) : k === "fill" ? () => { if (path.length === 192) low.push(100 - Math.min(...path.slice(44, 52))); } : () => ({ addColorStop() {} })), set: () => true });
    Object.assign(g, {
      innerWidth: 800, innerHeight: 600, devicePixelRatio: 1,
      window: { setTimeout: (f: () => void, ms: number) => ((timer = [f, ms]), 1) },
      addEventListener: (n: string, f: (e: unknown) => void) => (on[n] = f), removeEventListener() {},
      requestAnimationFrame: (f: (t: number) => void) => ((frame = f), 1), cancelAnimationFrame() {},
    });
    performance.now = () => clock;
    try {
      const el = { getBoundingClientRect: () => ({ left: 100, top: 100, width: 300, height: 44 }) } as unknown as Element;
      const s = startSnow({ getContext: () => pen } as unknown as HTMLCanvasElement, [[el, 7]]);
      const run = (ms: number) => { const end = clock + ms; while (frame && clock < end) { const f = frame; frame = null; clock += 16; f(clock); } };
      const before = low.at(-1)!;
      for (let x = 230; x <= 270; x += 5) on.pointermove!({ clientX: x, clientY: 98 });
      run(1500);
      const bare = low.at(-1)!;
      expect(bare).toBeLessThan(before * 0.5);
      run(12000);
      expect(low.at(-1)!).toBeLessThan(before * 0.6);
      run(9000);
      if (timer) { clock = Math.max(clock, REST_MS + 60); (timer as [() => void, number])[0](); }
      run(20000);
      expect(low.at(-1)!).toBeGreaterThan(before * 0.9);
      run(20000);
      expect(frame).toBeNull();
      s.stop();
    } finally {
      performance.now = realNow;
      Object.assign(g, keep);
    }
  });
});
