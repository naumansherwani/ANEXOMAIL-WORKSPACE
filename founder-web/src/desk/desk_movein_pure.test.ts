import { describe, expect, test } from "bun:test";
import { COUNT_WORDS, headline, LOOK_KEYS, LOOK_WORDS, monthWords, MUST_BE_ZERO, parseBoard, share, STEP_TITLES, waitsOn } from "./desk_movein_pure";
const good = () => ({
  movein: {
    generated_at: "2026-12-21T05:00:00Z", open_moves: 5, stuck_ours_24h: 2, waiting_customer: 1, due_this_month: 1, slots_left_month: 0, waitlist: 4, handed_over: 3,
    steps: Array.from({ length: 12 }, (_, g) => { const [count, ours, theirs] = g === 0 ? [1, 1, 0] : g === 2 ? [2, 1, 1] : g === 6 ? [2, 2, 0] : g === 11 ? [3, 0, 0] : [0, 0, 0]; return { step: g, count, ours, theirs }; }),
    slots: ["2026-12", "2027-01", "2027-02", "2027-03", "2027-04", "2027-05"].map((month, i) => ({ month, booked: i === 0 ? 2 : 0, total: 2 })),
    look: { open_problems: 7, dns_failing: 1, copy_failed: 2, step_without_receipt: 0, paid_without_move: 0 },
  } as Record<string, any>,
  series: { spark: Array.from({ length: 24 }, (_, i) => (i === 23 ? 5 : null)), trend: "unknown" } as Record<string, any>,
});
describe("managed move-in board (M5)", () => {
  test("a good answer parses; zero is data", () => {
    const b = parseBoard(good()); expect(b?.d.open_moves).toBe(5); expect(b?.d.steps[2]).toEqual({ step: 2, count: 2, ours: 1, theirs: 1 }); expect(b?.d.slots[0].month).toBe("2026-12");
    const z = good(); const c = z.movein; for (const k of ["open_moves", "stuck_ours_24h", "waiting_customer", "due_this_month", "waitlist", "handed_over"]) c[k] = 0;
    c.steps = c.steps.map((s: any) => ({ step: s.step, count: 0, ours: 0, theirs: 0 })); c.slots[0].booked = 0; c.slots_left_month = 2; for (const k of LOOK_KEYS) c.look[k] = 0;
    expect(parseBoard(z)?.d.open_moves).toBe(0);
  });
  test("wrong shapes and sums are refused (fail closed)", () => {
    const bad = (f: (g: ReturnType<typeof good>) => void) => { const g = good(); f(g); expect(parseBoard(g)).toBeNull(); };
    bad((g) => (g.movein.open_moves = 6)); bad((g) => (g.movein.waiting_customer = 2)); bad((g) => (g.movein.stuck_ours_24h = 5)); bad((g) => (g.movein.handed_over = 4));
    bad((g) => (g.movein.slots_left_month = 1)); bad((g) => (g.movein.due_this_month = 3)); bad((g) => (g.movein.look.dns_failing = 6)); bad((g) => (g.movein.look.copy_failed = 9));
    bad((g) => (g.movein.waitlist = -1)); bad((g) => (g.movein.waitlist = "4")); bad((g) => (g.movein.waitlist = 1.5)); bad((g) => (g.movein.steps[2].ours = 2)); bad((g) => (g.movein.steps[3].step = 4));
    bad((g) => (g.movein.steps[3].title = "x")); bad((g) => g.movein.steps.pop()); bad((g) => g.movein.slots.pop()); bad((g) => (g.movein.slots[0].month = "December")); bad((g) => (g.movein.slots[1].company = "Acme"));
    bad((g) => (g.movein.look.name = "x")); bad((g) => (g.movein.company = "Acme")); bad((g) => delete g.movein.look); bad((g) => (g.series.spark = [1])); bad((g) => (g.series.trend = "wild"));
    expect(parseBoard(null)).toBeNull(); expect(parseBoard({})).toBeNull();
  });
  test("words: 11 steps and step 0, six counts, five look lines, two that must be zero", () => {
    expect(STEP_TITLES.length).toBe(12); expect(STEP_TITLES[1]).toBe("Move-In booked"); expect(STEP_TITLES[11]).toBe("Handed over");
    expect(COUNT_WORDS.map((c) => c.key)).toEqual(["open_moves", "stuck_ours_24h", "waiting_customer", "due_this_month", "slots_left_month", "waitlist"]);
    expect(Object.keys(LOOK_WORDS)).toEqual([...LOOK_KEYS]); expect(MUST_BE_ZERO).toEqual(["step_without_receipt", "paid_without_move"]);
    const all = [...STEP_TITLES, ...COUNT_WORDS.flatMap((c) => [c.label, c.hint]), ...Object.values(LOOK_WORDS)].join(" ");
    expect(/refund|Ed25519|ML-DSA|SHA-|kernel|Rust|PostgreSQL|JSON/i.test(all)).toBe(false);
  });
  test("helpers", () => {
    const b = parseBoard(good())!;
    expect(headline(b.d)).toBe("5 moves are open."); expect(headline({ ...b.d, open_moves: 1 })).toBe("1 move is open."); expect(headline({ ...b.d, open_moves: 0 })).toBe("No move is open now."); expect(headline({ ...b.d, open_moves: 0, handed_over: 0 })).toBe("No move has been booked yet.");
    expect(waitsOn(b.d.steps[2])).toBe("both"); expect(waitsOn(b.d.steps[6])).toBe("us"); expect(waitsOn(b.d.steps[1])).toBe(""); expect(waitsOn({ step: 3, count: 1, ours: 0, theirs: 1 })).toBe("customer");
    expect(monthWords("2026-12")).toBe("Dec 2026"); expect(monthWords("2027-01")).toBe("Jan 2027"); expect(share(2, 2)).toBe(100); expect(share(3, 2)).toBe(100); expect(share(1, 0)).toBe(0);
  });
});

import { readFileSync } from "node:fs";
import { SIDEBAR_ONLY } from "./desk_cards";
describe("Managed Move-In lives only in the sidebar (his 21 Dec 2026 19:51 word)", () => {
  test("is not a dashboard tile, but its sidebar page is wired", () => {
    expect(SIDEBAR_ONLY).toContain("movein");
    const src = readFileSync(new URL("./DeskCards.tsx", import.meta.url), "utf8");
    expect(src).toContain("!SIDEBAR_ONLY.includes(c.id)");
    expect(src).toContain('card.id === "movein"');
  });
});
